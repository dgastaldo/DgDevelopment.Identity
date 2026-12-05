<#
.SYNOPSIS
  One-time manual bootstrap for infra/terraform/README.md's "One-time manual bootstrap" section -
  everything Terraform itself can't create because Terraform needs it to already exist (the state
  backend) or because it's a CI identity, not a resource this repo's Terraform manages.

.DESCRIPTION
  Idempotent: safe to re-run. Creating an already-existing resource group/storage
  account/container/app registration/federated credential/role assignment is a no-op (or updates
  in place), it does not fail or duplicate anything.

  -SetGitHubSecrets also writes AZURE_CLIENT_ID/AZURE_TENANT_ID/AZURE_SUBSCRIPTION_ID to each
  GitHub Environment below via `gh secret set` (requires `gh auth login` and write access to the
  repo). Without it, the script just prints the three values for you to paste in by hand.

  What this does NOT do: GHCR_PULL_TOKEN, SQL_ADMIN_PASSWORD, FCM_API_KEY - those need a value only
  a person can provide or decide on (a PAT, a password, a Firebase project), so the script leaves
  them for you to set in each GitHub Environment's secrets yourself.

.EXAMPLE
  az login
  .\bootstrap.ps1

.EXAMPLE
  az login
  gh auth login
  .\bootstrap.ps1 -SetGitHubSecrets
#>
[CmdletBinding()]
param(
    [switch]$SetGitHubSecrets,
    [string]$Location = "westeurope",
    [string]$AppName = "DgDevelopment.Identity-terraform"
)

$ErrorActionPreference = "Stop"

$Repo = "dgastaldo/DgDevelopment.Identity"
$ResourceGroup = "rg-terraform"
$StorageAccount = "dgdevterraformstates"
$Container = "identity-tfstate"

# branch -> GitHub Environment (the branch that runs `terraform apply` for that environment - see
# 07-terraform.yml's resolve-environment job for this exact mapping).
$BranchEnvironments = @{
    "personal"    = "personal"
    "docs"        = "docs"
    "integration" = "integration"
    "main"        = "production"
}

function Test-CommandExists {
    param([string]$Name)
    return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

if (-not (Test-CommandExists "az")) {
    Write-Error "az (Azure CLI) is not installed. See https://learn.microsoft.com/cli/azure/install-azure-cli"
    exit 1
}
if ($SetGitHubSecrets -and -not (Test-CommandExists "gh")) {
    Write-Error "gh (GitHub CLI) is not installed, but -SetGitHubSecrets needs it."
    exit 1
}

try {
    az account show --output none
}
catch {
    Write-Error "Not logged in. Run: az login"
    exit 1
}

$SubscriptionId = az account show --query id -o tsv
$TenantId = az account show --query tenantId -o tsv
Write-Host "Subscription: $SubscriptionId"
Write-Host "Tenant:       $TenantId"

Write-Host ""
Write-Host "== 1. State backend storage account =="
az group create --name $ResourceGroup --location $Location --output none
az storage account create `
    --name $StorageAccount `
    --resource-group $ResourceGroup `
    --location $Location `
    --sku Standard_LRS `
    --min-tls-version TLS1_2 `
    --output none
az storage container create `
    --account-name $StorageAccount `
    --name $Container `
    --auth-mode login `
    --output none
Write-Host "Resource group $ResourceGroup, storage account $StorageAccount, container $Container ready."

Write-Host ""
Write-Host "== 2. CI -> Azure OIDC identity =="
$AppId = az ad app list --display-name $AppName --query "[0].appId" -o tsv
if ([string]::IsNullOrWhiteSpace($AppId)) {
    $AppId = az ad app create --display-name $AppName --query appId -o tsv
    Write-Host "Created app registration $AppName ($AppId)"
}
else {
    Write-Host "Reusing existing app registration $AppName ($AppId)"
}

$spExists = $true
try { az ad sp show --id $AppId --output none } catch { $spExists = $false }
if (-not $spExists) {
    az ad sp create --id $AppId --output none
}

foreach ($branch in $BranchEnvironments.Keys) {
    $credentialName = "github-$branch"
    $subject = "repo:${Repo}:ref:refs/heads/$branch"
    $existing = az ad app federated-credential list --id $AppId --query "[?name=='$credentialName'].name" -o tsv
    if ([string]::IsNullOrWhiteSpace($existing)) {
        $params = @{
            name      = $credentialName
            issuer    = "https://token.actions.githubusercontent.com"
            subject   = $subject
            audiences = @("api://AzureADTokenExchange")
        } | ConvertTo-Json -Compress
        az ad app federated-credential create --id $AppId --parameters $params --output none
        Write-Host "Federated credential $credentialName created ($subject)"
    }
    else {
        Write-Host "Federated credential $credentialName already exists"
    }
}

Write-Host ""
Write-Host "== 3. Role assignments =="
function Grant-RoleIfMissing {
    param([string]$Role, [string]$Scope)
    $found = az role assignment list --assignee $AppId --role $Role --scope $Scope --query "[0]" -o tsv
    if ([string]::IsNullOrWhiteSpace($found)) {
        az role assignment create --assignee $AppId --role $Role --scope $Scope --output none
        Write-Host "Granted $Role on $Scope"
    }
    else {
        Write-Host "$Role on $Scope already granted"
    }
}

Grant-RoleIfMissing -Role "Storage Blob Data Contributor" `
    -Scope "/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.Storage/storageAccounts/$StorageAccount"
# Subscription-level Contributor: simplest for a first pass (Terraform's own resource-group module
# creates each environment's resource group, so there's nothing narrower to scope to yet). Narrow
# this to individual resource groups later if you'd rather not grant subscription-wide Contributor.
Grant-RoleIfMissing -Role "Contributor" -Scope "/subscriptions/$SubscriptionId"

Write-Host ""
Write-Host "== 4. GitHub Environment secrets (AZURE_CLIENT_ID/AZURE_TENANT_ID/AZURE_SUBSCRIPTION_ID) =="
if ($SetGitHubSecrets) {
    foreach ($environment in $BranchEnvironments.Values) {
        $AppId | gh secret set AZURE_CLIENT_ID --env $environment -R $Repo
        $TenantId | gh secret set AZURE_TENANT_ID --env $environment -R $Repo
        $SubscriptionId | gh secret set AZURE_SUBSCRIPTION_ID --env $environment -R $Repo
        Write-Host "Set AZURE_CLIENT_ID/AZURE_TENANT_ID/AZURE_SUBSCRIPTION_ID on GitHub Environment $environment"
    }
}
else {
    Write-Host "Add these three secrets to every GitHub Environment (personal, docs, integration, production):"
    Write-Host "  AZURE_CLIENT_ID=$AppId"
    Write-Host "  AZURE_TENANT_ID=$TenantId"
    Write-Host "  AZURE_SUBSCRIPTION_ID=$SubscriptionId"
    Write-Host "(re-run with -SetGitHubSecrets to have this script do it for you via gh)"
}

Write-Host ""
Write-Host "== Still needed by hand, per GitHub Environment (not generated here) =="
Write-Host "  - GHCR_PULL_TOKEN: a classic PAT with read:packages"
Write-Host "  - SQL_ADMIN_PASSWORD: e.g. a random 24+ character string"
Write-Host "  - FCM_API_KEY: only if you want Android push notifications working"
Write-Host "  - AKS_KUBERNETES_VERSION (a variable, not a secret): only needed on integration/production (AKS)"
