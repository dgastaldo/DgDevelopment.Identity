# Infrastructure as Code — Azure, via Terraform

Supersedes the original plan (in `docs/deployment.md`'s "Aspire-native deployment model") to let
`AppHost.cs` provision `AddAzureKubernetesEnvironment`/`AddAzureAppServiceEnvironment` itself for
`integration`/`main`/`docs`. **Decided instead**: Terraform owns every Azure resource this project
needs, across every environment; Aspire/`aspire deploy` is no longer used to provision anything —
it stays only for `personal`/`develop`'s Docker Compose stack (already working, not Azure, nothing
to change there). For `docs`/`integration`/`production`, the app itself is deployed by a plain
build-image → push-to-GHCR → `az webapp config container set` / `kubectl set image` step, the same
shape `05-deploy-personal.yml` already uses for `personal` — not written yet, tracked separately
from this IaC layer. `AppHost.cs` never grows the `docs`/`integration`/`main` cases that were
sketched in `docs/deployment.md`; that section of the doc needs a follow-up edit to reflect this.

## Layout

```
infra/terraform/
  modules/              # reusable building blocks, one Azure concept each
    resource-group/
    networking/          # VNet + compute/private-endpoint subnets + SQL private DNS zone
    notification-hub/   # push MFA (Azure Notification Hub)
    sql/                 # Azure SQL server + IdentityDb database, Private-Endpoint-only
    app-service/         # docs' Linux Web App x2 (Server + IdentityPlatform), GHCR-sourced containers, VNet-integrated
    aks/                 # integration/production's AKS cluster, VNet-attached node pool
    ghcr-pull-secret/    # k8s imagePullSecret for GHCR, used by aks environments
  environments/
    personal/   # RG + its own Notification Hub only - personal itself stays on the NUC
    docs/       # RG + networking + SQL + Notification Hub + App Service
    integration/# RG + networking + SQL + Notification Hub + AKS + GHCR pull secret
    production/ # same shape as integration, fully separate resource group/cluster
```

`develop` has no environment folder of its own: its ephemeral test stack is Docker Compose on a
GitHub-hosted runner, same as `personal`, and its own Notification Hub namespace is explicitly
deferred per `docs/deployment.md` ("`develop`'s ANH namespace can wait") — add one when the UI-level
push-MFA E2E test that needs it actually gets written.

**Email: Aruba SMTP only, no Azure resource.** The `shared` environment and its
`communication-services` module (Azure Communication Services) have been removed — ACS was never
consumed by app code, Azure stopped onboarding new ACS customers 2026-10-23, and the SendGrid
alternative was removed from `DgDevelopment.Notifications.Abstractions` too. `SmtpNotificationService`
(plain SMTP, Aruba) is the only `INotificationService` and needs no cloud resource to provision —
just credentials. `personal` gets them via `deploy/personal/.env`; `docs` gets them via the
`smtp_*` Terraform variables below, wired into its App Service `app_settings` as `Email__*`.
`integration`/`production` don't have an app-deployment mechanism in Terraform yet at all (see
"Supersedes" note above), so there's nothing to wire email into there until that lands.

## One-time manual bootstrap (cannot be done by Terraform itself)

1. **State backend storage account** — Terraform's own state has to live somewhere before Terraform
   can run. Create by hand (Azure Portal or `az cli`, once): a resource group
   `rg-terraform`, a Storage Account inside it named `dgdevterraformstates` (must be globally
   unique — adjust in every `versions.tf` if taken), and a blob container `identity-tfstate` inside
   that account. Each environment gets its own state file (`key = "<env>.tfstate"`) in the same
   container — no cross-environment locking conflicts. `rg-terraform`/`dgdevterraformstates` are
   shared infrastructure, not specific to this repo — a sibling project's own state could live in a
   different container in the same storage account, or its own storage account, as needed.
2. **CI → Azure OIDC identity** — one Azure AD App Registration (Entra ID → App registrations →
   New registration), with a **Federated Credential** scoped to this repo + the branch that runs
   `terraform apply` for each environment (GitHub Actions OIDC, subject
   `repo:dgastaldo/DgDevelopment.Identity:ref:refs/heads/<branch>` — one federated credential per
   branch: `personal`, `docs`, `integration`, `main`, plus one for `develop`/pull_request if `plan`
   should run on PRs too). Grant it:
   - **Storage Blob Data Contributor** on the tfstate storage account (to read/write state).
   - **Contributor** on each resource group it manages (or on the subscription, if you'd rather not
     pre-create empty resource groups by hand — Terraform's own `resource-group` module creates
     them, so subscription-level Contributor is simplest for a first pass).
   Record `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID` as GitHub Environment
   secrets/variables per environment (same Environments `docs`/`integration`/`production` already
   used for Aspire's OIDC login — this is the same identity shape, just also used for Terraform
   now, so it can likely be the *same* App Registration `docs/deployment.md` already called for,
   with its federated credential's role grants widened to cover what Terraform now provisions).
3. **GHCR credentials** — a PAT with `read:packages` (same one `docs/deployment.md`'s "Manual,
   out-of-band setup" step 4 already calls for), passed to Terraform as `TF_VAR_ghcr_username` /
   `TF_VAR_ghcr_token`.
4. **SQL admin password**, per environment — generate and store as `TF_VAR_sql_admin_password` in
   that environment's GitHub Environment secrets. Consider migrating to Azure AD-only SQL auth
   later (removes this secret entirely).
5. **FCM / APNs credentials**, once you have a real Firebase project (see `CONTEXT.md`'s push-MFA
   gap) — `TF_VAR_fcm_api_key` per environment that should have Android push working.
6. **SMTP mailbox credentials** — use the same secret names, `SMTP_USERNAME`/`SMTP_PASSWORD`, on
   every environment's GitHub Environment (`personal`, `docs`, and `integration`/`production` once
   they have an app-deployment mechanism to read them), so the naming is consistent even though
   each one gets the value to the app differently today: `docs`'s Terraform `apply` job reads them
   straight as `TF_VAR_smtp_username`/`TF_VAR_smtp_password`; `personal` has no automated channel
   from GitHub secrets to the NUC (its deploy workflow only builds/pushes images, see
   `05-deploy-personal.yml`), so its copy of these secrets is for record-keeping/consistency only —
   the value that actually matters there still lives in `deploy/personal/.env`'s
   `EMAIL_USERNAME`/`EMAIL_PASSWORD` on the NUC itself, kept in sync by hand. `smtp_host`/
   `smtp_port`/`smtp_enable_ssl` already default to Aruba's STARTTLS settings and don't need
   setting anywhere unless you switch providers.

## Running locally

```bash
cd infra/terraform/environments/<env>
terraform init
terraform plan   -var-file=... # or TF_VAR_ environment variables, same as CI
terraform apply
```

Needs `az login` (or the same OIDC federated credential, via `az login --federated-token`) with
access to the subscription, plus the `TF_VAR_*` secrets above set as environment variables.
**Not run or validated from this session** — no Azure credentials or Terraform CLI available in
this environment; review before applying for real.

## Known caveats — read before applying

- **`notification-hub` module's FCM credential**: `azurerm_notification_hub`'s `gcm_credential`
  block only accepts the legacy FCM server key (`api_key`), not FCM v1 service-account credentials.
  `docs/deployment.md`'s checklist calls for FCM v1. Verify against the current `azurerm` provider
  docs before relying on this — the legacy server key (enable "Cloud Messaging API (Legacy)" in the
  Firebase console if needed) is the fallback if v1 truly isn't supported by the resource yet.
- **`integration`/`production`'s `kubernetes` provider**: it's configured from `module.aks`'s own
  output (so no separate `az aks get-credentials` step is needed), but this means the *first*
  `terraform apply` on a brand-new environment may need to run twice — the provider can't connect
  to a cluster that doesn't exist yet on the very first plan. If `terraform apply` fails on a fresh
  environment with a provider-connection error, run it again (the AKS cluster from the first,
  partially-applied run will already exist).
- **App Service + GHCR**: GHCR has no native Azure AD/managed-identity federation (unlike ACR), so
  `app-service`'s two Linux Web Apps authenticate to `ghcr.io` with a plain username/PAT via
  `DOCKER_REGISTRY_SERVER_*` app settings — rotate that PAT the same way the AKS pull secret's PAT
  gets rotated.
- **SQL network access — resolved via Private Endpoint**: `docs`/`integration`/`production` each
  get a `networking` module (VNet + a delegated/undelegated compute subnet + a Private Endpoint
  subnet + a `privatelink.database.windows.net` zone). `sql`'s
  `public_network_access_enabled` is now `false` whenever a Private Endpoint subnet is passed in
  (always, for these three environments) — the server has no public network path at all, only
  reachable from inside the VNet. App Service uses VNet Integration (`virtual_network_subnet_id`)
  to reach it; AKS attaches its node pool directly to the compute subnet (`vnet_subnet_id`, forcing
  Azure CNI instead of the default kubenet). This is a genuine fix, not a mitigated-but-still-open
  risk — SonarCloud's `terraform:S6329` should no longer fire once this applies for real.
- **App Service `auth_settings` — accepted, not fixable in code**: SonarCloud's `terraform:S6380`
  still flags `auth_settings { enabled = false }` on both Linux Web Apps as a hotspot to review.
  There's no code change that "really closes" this one: Server and IdentityPlatform **are** the
  OIDC identity provider, so turning on App Service's own built-in authentication in front of them
  would be circular (you'd need to already be authenticated to reach the login page). This needs a
  human to mark it Safe/Won't Fix in SonarCloud's UI, not a Terraform change.
- **No `terraform fmt`/`validate`/`init` run against these files** — written without a Terraform
  CLI or Azure credentials available in this session. Run `terraform fmt -recursive` and
  `terraform validate` (per environment, after `init`) before the first real `plan`.
