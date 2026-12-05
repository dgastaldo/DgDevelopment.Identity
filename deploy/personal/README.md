# Personal deploy (Watchtower, pull-based)

No GitHub Actions runner lives on the NUC. The pipeline (`05-deploy-personal.yml`, GitHub-hosted
`ubuntu-latest`) only builds `identity-server`/`identity-platform` container images and pushes them
to GHCR as `ghcr.io/dgastaldo/dgdevelopment-identity-server:personal-latest` and
`ghcr.io/dgastaldo/dgdevelopment-identity-platform:personal-latest`. `identity-watchtower`, running
on the NUC, checks GHCR every 5 minutes and recreates the containers when a new `personal-latest`
digest appears.

`identity-watchtower` runs with `--run-once`: each check is a single pass that exits 0 immediately
after - same as e.g. Nextcloud AIO's watchtower, it sits `Exited (0)` between checks instead of
staying `Up` continuously. `identity-watchtower-scheduler` (a tiny `ofelia` container) is what
restarts it every 5 minutes; it's the one long-running/`Up` container of the pair. Watchtower's own
config (volumes, env vars) lives entirely on the `identity-watchtower` service above - the scheduler
only ever runs `docker start identity-watchtower` on a schedule, it doesn't recreate or duplicate
Watchtower's setup.

`containrrr/watchtower` is unmaintained (archived upstream) and its embedded Docker client hardcodes
API version 1.25, which a Docker Engine new enough to have dropped that version rejects
(`client version 1.25 is too old`) - `DOCKER_API_VERSION` pins it to the oldest version still
accepted instead. If a future Docker Engine update moves that floor again, bump the value to match
the error message's "Minimum supported API version" - or, longer term, switch to a maintained fork.

`admin-client-config-init` fixes a fresh `admin-client-config` volume's default root ownership
before `identity-server` (which runs as a non-root user) ever needs to write to it - without it,
first seed or `rotate-admin-client-secret` fails with `UnauthorizedAccessException: Access to the
path '/shared/admin-client-config.json' is denied`.

`identity-server`'s `Identity__Issuer` lists every host this server may legitimately see itself
issue OAuth tokens as - the `iss` claim is stamped from the *request's own* host
(`OidcIssuerProvider`), so a browser calling through the LAN address and `identity-platform`'s
server-side calling through the Docker-internal hostname produce different, both-legitimate issuer
values for the same server. Comma-separated, so a real public domain (once this server is exposed
beyond the LAN) or a future federated tenant's issuer is one more entry, not a code change.

## One-time NUC setup

1. Install Docker + the Compose plugin if not already present, and make sure your user can run
   `docker` without `sudo` (`sudo usermod -aG docker $USER`, then re-login).
2. Create a GitHub fine-grained PAT scoped to this repo with **read:packages** only, and log in once:
   ```bash
   docker login ghcr.io -u dgastaldo -p <PAT>
   ```
   This writes credentials to `~/.docker/config.json` - both `docker compose pull` and
   `identity-watchtower` (mounted read-only) reuse this same file. The PAT needs no expiry-renewal automation: it's only
   read once by `docker login`, not re-checked afterwards, but rotate it periodically like any
   long-lived credential.
3. Copy `docker-compose.yml` and `.env.example` (renamed to `.env`) from this folder onto the NUC.
   Fill in `.env` with real values - in particular `GHCR_DOCKER_CONFIG_FILE` should point at the
   `~/.docker/config.json` written in step 2, and `IDENTITY_SERVER_PUBLIC_URL`/
   `IDENTITY_PLATFORM_PUBLIC_URL` should be the NUC's actual LAN address (e.g. `http://192.168.1.5:8081`
   / `:8082`), not `localhost` - the browser, not the NUC itself, is what follows these redirects.
   `identity-server` also needs `IDENTITY_PLATFORM_PUBLIC_URL`'s value (wired through as
   `AdminPlatformBaseUrl`) so the seeded admin OAuth client's redirect URI matches wherever
   `identity-platform` is actually reached from - without it, login fails with "Invalid
   redirect_uri" regardless of what `IDENTITY_SERVER_PUBLIC_URL` is set to, since the two problems
   are independent (see `DbSeeder.EnsureAdminClientRedirectUriAsync`).
4. First run:
   ```bash
   docker compose pull
   docker compose up -d
   ```
   `identity-server` migrates its database, seeds a *random* admin OAuth client (unique to this
   environment, not something you choose), and writes its id/secret to the `admin-client-config`
   volume shared with `identity-platform` - which reads that file automatically at startup, no
   manual copying. The only race to be aware of: if `identity-platform` happens to start before
   `identity-server` finishes its first seed, it just won't have the file yet - one
   `docker compose restart identity-platform` once you've confirmed the server has seeded
   (`docker compose logs identity-server`, look for "Admin client config for identity-platform
   written to") fixes it. Same shared volume also gets the seeded superadmin *user* credentials,
   at `/shared/superadmin-credentials.txt` (`SuperadminCredentialsFile`) - retrieve them with
   `docker compose exec identity-server cat /shared/superadmin-credentials.txt`, no need to dig
   through logs for those either.

### Rotating the admin client secret later

```bash
docker compose run --rm identity-server dotnet DgDevelopment.Identity.Server.dll rotate-admin-client-secret
docker compose restart identity-platform
```

Generates a fresh secret, updates it in the database, and rewrites the same shared config file -
`identity-platform` picks it up on that restart. `ClientId` itself never changes (it's the OAuth
client's business key); only the secret rotates.

From here on, merging a promotion PR into `personal` (or running `05-deploy-personal.yml` via
`workflow_dispatch`) builds new images tagged with each app's current release-please version (from
`.release-please-manifest.json`) and re-points `personal-latest` at them; `identity-watchtower` picks
up the new `personal-latest` digest on its own within one poll interval, no further action needed on
the NUC.

## Rollback

Edit the two `image:` tags in `docker-compose.yml` from `:personal-latest` to a specific
`:personal-X.Y.Z` version (visible in the GHCR package's tag list - matches the app's release-please
version at the time it was deployed), then `docker compose up -d`. `identity-watchtower` will leave a
pinned version tag alone since it only watches `personal-latest`'s digest.

## Public access (nginx + step-ca)

Beyond the LAN, the two apps are reachable at `https://idp.homenet.dgdevelopment.it` (identity-server)
and `https://identity-admin.homenet.dgdevelopment.it` (identity-platform) - both on Azure DNS zones
you already control, kept pointed at the NUC's dynamic public IP by the separate
`azure-ddns-updater` project. Two ways to terminate TLS for them, pick one:

- **Option A - nginx on the host** (this is the one actually in use: `identity-server`/
  `identity-platform` run in Docker, e.g. as a Portainer-managed stack, but nginx itself runs
  directly on the NUC, not in a container). See "Option A" below.
- **Option B - nginx in Docker** (the `nginx` service already in `docker-compose.yml`), with
  certificates copied in by hand from wherever your step-ca process issues them. See "Option B"
  below.

Either way, the apps' own `8081`/`8082` LAN HTTP ports keep working unaffected, and port `443` must
be forwarded to the NUC on your router once the DNS records resolve to its public IP.

### Option A: nginx on the host, automated step-ca ACME (http-01)

`deploy/personal/https-setup.sh` is this repo's own analogue of
[`DgDevelopment.PrintServer`'s `deploy/service/https-setup`](https://github.com/dgastaldo/DgDevelopment.PrintServer/blob/develop/deploy/service/https-setup) -
same step-ca/ACME/nginx pattern, generalized to the two fixed hostnames/upstreams this repo exposes
(`idp.homenet.dgdevelopment.it` → `http://127.0.0.1:8081`, `identity-admin.homenet.dgdevelopment.it`
→ `http://127.0.0.1:8082` - the same ports `docker-compose.yml` already publishes, whether the
containers are started by plain `docker compose` or imported as a Portainer stack). It requests
certificates itself (no manual copying), reloads nginx, and renews on a timer - you don't touch
`docker-compose.yml`'s own `nginx`/`TLS_CERTS_DIR` at all with this option.

1. **Prerequisites on the NUC**: `nginx` and [`step-cli`](https://smallstep.com/docs/step-cli/installation)
   installed, and ports 80 + 443 reachable from outside (for the ACME http-01 challenge and for
   real traffic).
2. Copy the three files onto the NUC and install the renewal timer:
   ```bash
   sudo install -d -m 0755 /usr/lib/identity
   sudo install -m 0755 https-setup.sh /usr/lib/identity/https-setup.sh
   sudo install -m 0644 identity-https-renew.service identity-https-renew.timer /etc/systemd/system/
   sudo systemctl daemon-reload
   ```
3. Run the setup once (the same step-ca URL/fingerprint/provisioner `DgDevelopment.PrintServer`'s
   own `https-setup` already uses, if you've set that up before - same CA, same answers):
   ```bash
   sudo /usr/lib/identity/https-setup.sh setup \
     --ca-url https://<your-step-ca>:9000 \
     --fingerprint $(step certificate fingerprint root_ca.crt)
   ```
   This bootstraps trust in the CA, requests a certificate per hostname (ACME, through nginx on
   port 80), writes `/etc/nginx/sites-available/identity` (or `conf.d/identity.conf`) with both
   `server` blocks, reloads nginx, and enables `identity-https-renew.timer` (checks every six
   hours, renews whichever certificate is close to expiring - same `--expires-in 33%` threshold as
   PrintServer's own script).
4. `https-setup.sh status` shows both certificates' state; `https-setup.sh renew` forces an
   immediate check; `https-setup.sh remove [--purge]` undoes it.
5. In `.env`, keep `TRUSTED_PROXY_SUBNET` at `docker-compose.yml`'s `identity-net` subnet
   (`172.28.0.0/24` by default) and point `IDENTITY_SERVER_PUBLIC_URL`/`IDENTITY_PLATFORM_PUBLIC_URL`
   at the two `https://` domains (no port). A host-nginx connection to `127.0.0.1:8081`/`:8082`
   gets NATed by Docker to appear, from inside the container, as coming from `identity-net`'s own
   gateway address (`172.28.0.1` by default) - already inside that subnet, so no change should be
   needed there; double-check by looking at `identity-server`'s logs for the forwarded address if
   logins behave as though they're not using HTTPS.
6. Leave `docker-compose.yml`'s own `nginx` service and `TLS_CERTS_DIR` unset/unused with this
   option - don't run both at once, they'd both try to bind port 443.

### Option B: nginx in Docker, manual certificate copy

Setup, once the DNS records already resolve to the NUC's public IP and port `443` is forwarded to it
on your router:

1. **Certificates**: this repo never requests or renews anything - that stays entirely on your
   step-ca machine's own ACME/issuance process, for both `idp.homenet.dgdevelopment.it` and
   `identity-admin.homenet.dgdevelopment.it`. Land each domain's `fullchain.pem`/`privkey.pem` in a
   directory on the NUC laid out as:
   ```
   <TLS_CERTS_DIR>/idp.homenet.dgdevelopment.it/fullchain.pem
   <TLS_CERTS_DIR>/idp.homenet.dgdevelopment.it/privkey.pem
   <TLS_CERTS_DIR>/identity-admin.homenet.dgdevelopment.it/fullchain.pem
   <TLS_CERTS_DIR>/identity-admin.homenet.dgdevelopment.it/privkey.pem
   ```
   (however they actually get there from the step-ca machine - rsync/scp/shared mount - is outside
   this repo.) `nginx` doesn't reload a renewed certificate on its own: add
   `docker compose exec nginx nginx -s reload` as a post-renewal hook wherever step-ca's renewal
   runs, or restart the container by hand after each renewal.
2. In `.env`, set `TLS_CERTS_DIR` to that directory, keep `TRUSTED_PROXY_SUBNET` matching
   `docker-compose.yml`'s `identity-net` subnet (`172.28.0.0/24` by default - only change one if you
   change the other), and point `IDENTITY_SERVER_PUBLIC_URL`/`IDENTITY_PLATFORM_PUBLIC_URL` at the
   two `https://` domains above (no port - nginx listens on the standard `443`). See
   `.env.example`'s comments for exactly what each does.
3. `docker compose up -d` (re-)creates `nginx` alongside the two apps. `TrustedProxySubnet` makes
   `identity-server`/`identity-platform` trust nginx's `X-Forwarded-Proto`/`X-Forwarded-For`
   headers (and only nginx's - anything hitting `:8081`/`:8082` directly can't forge them from
   outside `identity-net`), so `OidcIssuerProvider`'s `iss` claim, OAuth redirect URIs, and every
   link the apps build come out as the real public `https://` address instead of nginx's own
   plain-HTTP connection to them.
4. If you change either domain, also rerun `DbSeeder.EnsureAdminClientRedirectUriAsync`'s
   trigger (an `identity-server` restart) so the seeded admin OAuth client's redirect URI gets
   updated to match - same as the existing LAN-only setup already requires in step 3 of "One-time
   NUC setup" above.

## What this doesn't cover yet

- No automated backup of the `sql-data` volume.
