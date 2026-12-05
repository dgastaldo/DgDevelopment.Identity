#!/bin/sh
# HTTPS for idp.*/identity-admin.* on the NUC: nginx running directly on the host (NOT in Docker -
# identity-server/identity-platform stay in Docker, e.g. managed by Portainer, reached via their
# published ports), with certificates from your own step-ca (ACME, http-01) - same pattern as
# DgDevelopment.PrintServer's deploy/service/https-setup, generalized to two hostnames/upstreams
# instead of one.
#
#   https-setup.sh setup --ca-url <https://ca:9000> --fingerprint <sha256> [--provisioner <name>] [--duration 2160h]
#   https-setup.sh renew      renews whichever certificate is close to expiring (run every six hours by a timer)
#   https-setup.sh status
#   https-setup.sh remove [--purge]
#
# Linux with systemd only - this repo's "personal" environment is NUC-only, unlike PrintServer's
# portable packaging. Run as root. Does not issue a new certificate for a host whose current one is
# still good.
set -eu

ROOT="${IDENTITY_HTTPS_ROOT:-}"
SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
CONF_DIR="${ROOT}/etc/identity-https"
SETTINGS="${CONF_DIR}/https.env"
export STEPPATH="${CONF_DIR}/step"
# Same layout .env.example's TLS_CERTS_DIR already documents (<dir>/<domain>/{fullchain.pem,privkey.pem}) -
# so the same certificates keep working if you ever switch to the containerized nginx instead.
TLS_DIR="${CONF_DIR}/tls"
WEBROOT="${ROOT}/var/lib/identity-acme"
TIMER="identity-https-renew.timer"
EXPIRES_IN="33%"
DEFAULT_DURATION="2160h"

# host:upstream pairs. Fixed (unlike PrintServer's single, user-chosen hostname) because this
# repo's "personal" environment always exposes exactly these two apps - see docker-compose.yml's
# published ports (8081/8082) and deploy/personal/README.md.
SITES="idp.homenet.dgdevelopment.it:http://127.0.0.1:8081 identity-admin.homenet.dgdevelopment.it:http://127.0.0.1:8082"

# Where nginx reads its sites from: sites-available/sites-enabled on Debian/Ubuntu, conf.d elsewhere.
NGINX_LINK=""
if [ -d "${ROOT}/etc/nginx/sites-available" ]; then
  NGINX_SITE="${ROOT}/etc/nginx/sites-available/identity"
  NGINX_LINK="${ROOT}/etc/nginx/sites-enabled/identity"
else
  NGINX_SITE="${ROOT}/etc/nginx/conf.d/identity.conf"
fi

say() { printf '%s\n' "$*"; }
fail() { printf 'identity https: %s\n' "$*" >&2; exit "${2:-1}"; }
need() {
  need_command="$1"
  need_hint="$2"
  command -v "${need_command}" >/dev/null 2>&1 || fail "'${need_command}' is not installed. ${need_hint}" 3
}
systemd_running() { [ -d /run/systemd/system ] || [ -n "${IDENTITY_HTTPS_ROOT:-}" ]; }

usage() {
  cat >&2 <<'USAGE'
Usage: https-setup.sh setup --ca-url <https://ca:9000> --fingerprint <sha256> [--provisioner <name>] [--duration 2160h]
       https-setup.sh renew | status | remove [--purge]
USAGE
  exit 2
}

reload_nginx() {
  nginx -t >/dev/null 2>&1 || return 1
  if systemd_running; then systemctl reload-or-restart nginx; else nginx -s reload 2>/dev/null || nginx; fi
}

selinux_prepare() {
  command -v getenforce >/dev/null 2>&1 || return 0
  [ "$(getenforce 2>/dev/null)" = "Enforcing" ] || return 0
  if command -v setsebool >/dev/null 2>&1; then
    setsebool -P httpd_can_network_connect 1 || say "Could not allow nginx to connect to the apps: run  setsebool -P httpd_can_network_connect 1"
  fi
  command -v chcon >/dev/null 2>&1 && chcon -R -t httpd_sys_content_t "${WEBROOT}" 2>/dev/null || true
}

load_settings() {
  [ -r "${SETTINGS}" ] || fail "HTTPS is not set up (no ${SETTINGS}). Run: https-setup.sh setup ..." 1
  DURATION="${DEFAULT_DURATION}"
  # shellcheck disable=SC1090
  . "${SETTINGS}"
}

save_settings() {
  mkdir -p "${CONF_DIR}"
  {
    printf "CA_URL='%s'\n" "${CA_URL}"
    printf "FINGERPRINT='%s'\n" "${FINGERPRINT}"
    printf "PROVISIONER='%s'\n" "${PROVISIONER}"
    printf "DURATION='%s'\n" "${DURATION}"
  } > "${SETTINGS}"
  chmod 0644 "${SETTINGS}"
}

# The names of the ACME provisioners of the CA, one per line.
acme_provisioners() {
  step ca provisioners 2>/dev/null | tr -d '\n\r\t ' | tr '{' '\n' | grep -E '"type":"ACME"' | sed -n 's/.*"name":"\([A-Za-z0-9._-]*\)".*/\1/p' || true
}

choose_provisioner() {
  found="$(acme_provisioners)"
  count="$(printf '%s\n' "${found}" | grep -c . || true)"
  case "${count}" in
    1) PROVISIONER="${found}"; say "ACME provisioner of the CA: ${PROVISIONER}" ;;
    0) PROVISIONER="acme"; say "The CA did not list an ACME provisioner: trying the name ${PROVISIONER}. If it fails, add one (step ca provisioner add <name> --type ACME) or pass --provisioner <name>." ;;
    *) fail "the CA has more than one ACME provisioner ($(printf '%s' "${found}" | tr '\n' ' ')): choose one with --provisioner <name>." 2 ;;
  esac
}

crt_of() { printf '%s/%s/fullchain.pem' "${TLS_DIR}" "$1"; }
key_of() { printf '%s/%s/privkey.pem' "${TLS_DIR}" "$1"; }

certificate_is_good() {
  host="$1"
  crt="$(crt_of "${host}")"
  [ -s "${crt}" ] && [ -s "$(key_of "${host}")" ] && ! step certificate needs-renewal "${crt}" --expires-in "${EXPIRES_IN}" >/dev/null 2>&1
}

# Asks for a certificate that lives DURATION; a CA that does not allow so (step-ca's ACME certificates
# default to 24h unless its provisioner says otherwise) is asked again without it and gives what it gives.
request_certificate() {
  host="$1"
  crt="$(crt_of "${host}")"
  key="$(key_of "${host}")"
  if [ -n "${DURATION}" ] && step ca certificate "${host}" "${crt}.new" "${key}.new" \
      --provisioner "${PROVISIONER}" --webroot "${WEBROOT}" --not-after "${DURATION}" --force; then
    return 0
  fi
  [ -z "${DURATION}" ] || say "The CA did not give a certificate of ${DURATION} for ${host}: asking for the duration it chooses."
  step ca certificate "${host}" "${crt}.new" "${key}.new" --provisioner "${PROVISIONER}" --webroot "${WEBROOT}" --force
}

issue_certificate() {
  host="$1"
  mkdir -p "${TLS_DIR}/${host}"
  chmod 0755 "${TLS_DIR}/${host}"
  request_certificate "${host}"
  crt="$(crt_of "${host}")"
  key="$(key_of "${host}")"
  chmod 0644 "${crt}.new"
  chmod 0600 "${key}.new"
  mv "${crt}.new" "${crt}"
  mv "${key}.new" "${key}"
}

# $1 = phase: "http" (port 80 only, to get every certificate) or "full" (adds the 443/TLS blocks).
write_site() {
  phase="$1"
  mkdir -p "$(dirname "${NGINX_SITE}")" "${WEBROOT}"
  selinux_prepare
  {
    cat <<'HEAD'
# Managed by https-setup.sh: changes are overwritten by the next setup/renew.
map $http_upgrade $identity_connection_upgrade {
    default upgrade;
    ''      close;
}
HEAD
    for pair in ${SITES}; do
      host="${pair%%:*}"
      upstream="${pair#*:}"
      cat <<HTTP

server {
    listen 80;
    listen [::]:80;
    server_name ${host};

    location /.well-known/acme-challenge/ {
        root "${WEBROOT}";
    }

    location / {
        return 301 https://${host}\$request_uri;
    }
}
HTTP
      if [ "${phase}" = "full" ]; then
        cat <<TLS

server {
    listen 443 ssl;
    listen [::]:443 ssl;
    server_name ${host};

    ssl_certificate     "$(crt_of "${host}")";
    ssl_certificate_key "$(key_of "${host}")";
    ssl_protocols TLSv1.2 TLSv1.3;

    location / {
        proxy_pass ${upstream};
        proxy_http_version 1.1;
        # The fixed hostname, not \$host - see deploy/personal/nginx/identity.conf's own comment
        # on why this must not be forwarded verbatim.
        proxy_set_header Host ${host};
        proxy_set_header X-Forwarded-For \$remote_addr;
        proxy_set_header X-Forwarded-Proto https;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection \$identity_connection_upgrade;
        # Both apps use SignalR (long-lived hub connections) - see identity.conf's own comment.
        proxy_read_timeout 3600s;
    }
}
TLS
      fi
    done
  } > "${NGINX_SITE}.new"
  mv "${NGINX_SITE}.new" "${NGINX_SITE}"
  if [ -n "${NGINX_LINK}" ]; then
    mkdir -p "$(dirname "${NGINX_LINK}")"
    ln -sf "${NGINX_SITE}" "${NGINX_LINK}"
  fi
}

cmd_setup() {
  CA_URL="" FINGERPRINT="" PROVISIONER="" DURATION="${DEFAULT_DURATION}"
  while [ $# -gt 0 ]; do
    case "$1" in
      --ca-url) [ $# -ge 2 ] || usage; CA_URL="$2"; shift 2 ;;
      --fingerprint) [ $# -ge 2 ] || usage; FINGERPRINT="$2"; shift 2 ;;
      --provisioner) [ $# -ge 2 ] || usage; PROVISIONER="$2"; shift 2 ;;
      --duration) [ $# -ge 2 ] || usage; DURATION="$2"; shift 2 ;;
      *) usage ;;
    esac
  done
  FINGERPRINT="$(printf '%s' "${FINGERPRINT}" | tr -d ': ' | tr 'A-F' 'a-f')"

  printf '%s' "${CA_URL}" | grep -Eq '^https://[A-Za-z0-9._:-]+(/)?$' || fail "the CA address '${CA_URL}' must look like https://ca.example.lan:9000" 2
  printf '%s' "${FINGERPRINT}" | grep -Eq '^[0-9a-f]{64}$' || fail "the fingerprint of the CA must be 64 hexadecimal characters (step certificate fingerprint root_ca.crt)." 2
  [ -z "${PROVISIONER}" ] || printf '%s' "${PROVISIONER}" | grep -Eq '^[A-Za-z0-9._-]+$' || fail "the provisioner name '${PROVISIONER}' is not valid." 2
  [ -z "${DURATION}" ] || printf '%s' "${DURATION}" | grep -Eq '^[0-9]+h$' || fail "the duration '${DURATION}' must be a number of hours, like 2160h (90 days)." 2

  need nginx "Install it with your package manager (sudo apt install nginx)."
  need step "Install step-cli (https://smallstep.com/docs/step-cli/installation) and run this again."

  save_settings

  previous=""
  [ -f "${NGINX_SITE}" ] && previous="${NGINX_SITE}.previous" && cp -p "${NGINX_SITE}" "${previous}"

  say "Trusting the CA ${CA_URL}"
  mkdir -p "${STEPPATH}"
  step ca bootstrap --ca-url "${CA_URL}" --fingerprint "${FINGERPRINT}" --force

  if [ -z "${PROVISIONER}" ]; then
    choose_provisioner
    save_settings
  fi

  write_site http
  reload_nginx || { [ -n "${previous}" ] && mv "${previous}" "${NGINX_SITE}"; fail "nginx does not accept the temporary configuration (nginx -t)." 1; }

  for pair in ${SITES}; do
    host="${pair%%:*}"
    if certificate_is_good "${host}"; then
      say "The certificate for ${host} is still good: not asking for a new one."
    else
      say "Asking the CA for a certificate for ${host} (ACME, through nginx on port 80)"
      issue_certificate "${host}" || fail "the CA did not issue a certificate for ${host}. It must reach this computer on port 80 by that name." 1
    fi
  done

  write_site full
  if ! reload_nginx; then
    if [ -n "${previous}" ]; then mv "${previous}" "${NGINX_SITE}"; else rm -f "${NGINX_SITE}" "${NGINX_LINK}"; fi
    reload_nginx || true
    fail "nginx does not accept the configuration (nginx -t): the previous one was put back." 1
  fi
  rm -f "${previous}"

  if systemd_running; then
    systemctl enable --now "${TIMER}" >/dev/null 2>&1 || say "Copy identity-https-renew.service/.timer to /etc/systemd/system first, then: systemctl enable --now ${TIMER}"
  fi
  say ""
  say "HTTPS is ready: https://idp.homenet.dgdevelopment.it/ and https://identity-admin.homenet.dgdevelopment.it/"
  say "Certificates renew by themselves (timer ${TIMER}). Ports 80 and 443 must be open in the firewall and forwarded on your router."
}

cmd_renew() {
  load_settings
  need step "Install step-cli."
  need nginx "Install nginx."
  renewed=0
  for pair in ${SITES}; do
    host="${pair%%:*}"
    if certificate_is_good "${host}"; then
      continue
    fi
    say "Renewing the certificate for ${host}"
    issue_certificate "${host}" || fail "the CA did not renew the certificate for ${host}." 1
    renewed=1
  done
  if [ "${renewed}" -eq 1 ]; then
    reload_nginx || fail "nginx does not accept the configuration after the renewal (nginx -t)." 1
    say "Renewed."
  else
    say "No certificate needed renewing yet."
  fi
}

cmd_status() {
  load_settings
  say "CA:           ${CA_URL}"
  say "Provisioner:  ${PROVISIONER}"
  for pair in ${SITES}; do
    host="${pair%%:*}"
    crt="$(crt_of "${host}")"
    say ""
    say "${host}:"
    if [ -s "${crt}" ] && command -v step >/dev/null 2>&1; then
      step certificate inspect "${crt}" --short || true
    else
      say "  Certificate:  none yet"
    fi
  done
}

cmd_remove() {
  purge=false
  [ "${1:-}" = "--purge" ] && purge=true
  if systemd_running; then
    systemctl disable --now "${TIMER}" >/dev/null 2>&1 || true
  fi
  rm -f "${NGINX_LINK}" "${NGINX_SITE}" "${NGINX_SITE}.new" "${NGINX_SITE}.previous"
  command -v nginx >/dev/null 2>&1 && reload_nginx || true
  if [ "${purge}" = true ]; then
    rm -rf "${STEPPATH}" "${TLS_DIR}" "${SETTINGS}" "${WEBROOT}"
  fi
  say "The HTTPS configuration is removed$([ "${purge}" = true ] && printf ' (certificates and CA included)')."
}

[ $# -ge 1 ] || usage
command="$1"
shift
case "${command}" in
  setup) cmd_setup "$@" ;;
  renew) cmd_renew ;;
  status) cmd_status ;;
  remove) cmd_remove "$@" ;;
  *) usage ;;
esac
