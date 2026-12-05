#!/usr/bin/env bash
# One-time manual bootstrap for infra/terraform/README.md's "One-time manual bootstrap" section -
# everything Terraform itself can't create because Terraform needs it to already exist (the state
# backend) or because it's a CI identity, not a resource this repo's Terraform manages.
#
# Usage:
#   az login
#   gh auth login   # only needed if --set-github-secrets is used
#   ./bootstrap.sh [--set-github-secrets] [--location <region>] [--app-name <name>]
#
# Idempotent: safe to re-run. Creating an already-existing resource group/storage
# account/container/app registration/federated credential/role assignment is a no-op (or updates
# in place), it does not fail or duplicate anything.
#
# --set-github-secrets also writes AZURE_CLIENT_ID/AZURE_TENANT_ID/AZURE_SUBSCRIPTION_ID to each
# GitHub Environment below via `gh secret set` (requires `gh auth login` and write access to the
# repo). Without it, the script just prints the three values for you to paste in by hand.
#
# What this does NOT do: GHCR_PULL_TOKEN, SQL_ADMIN_PASSWORD, FCM_API_KEY - those need a value only
# a person can provide or decide on (a PAT, a password, a Firebase project), so the script leaves
# them for you to set in each GitHub Environment's secrets yourself.
set -euo pipefail

REPO="dgastaldo/DgDevelopment.Identity"
RESOURCE_GROUP="rg-terraform"
STORAGE_ACCOUNT="dgdevterraformstates"
CONTAINER="identity-tfstate"
LOCATION="westeurope"
APP_NAME="DgDevelopment.Identity-terraform"
SET_GITHUB_SECRETS=0

# branch:environment pairs - the branch that runs `terraform apply` for that GitHub Environment
# (see 07-terraform.yml's resolve-environment job for this exact mapping).
BRANCH_ENVIRONMENTS=(
  "personal:personal"
  "docs:docs"
  "integration:integration"
  "main:production"
)

while [[ $# -gt 0 ]]; do
  case "$1" in
    --set-github-secrets) SET_GITHUB_SECRETS=1; shift ;;
    --location) LOCATION="$2"; shift 2 ;;
    --app-name) APP_NAME="$2"; shift 2 ;;
    --help|-h)
      sed -n '2,20p' "$0"
      exit 0
      ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

command -v az >/dev/null 2>&1 || { echo "az (Azure CLI) is not installed. See https://learn.microsoft.com/cli/azure/install-azure-cli" >&2; exit 1; }
if [[ "${SET_GITHUB_SECRETS}" -eq 1 ]]; then
  command -v gh >/dev/null 2>&1 || { echo "gh (GitHub CLI) is not installed, but --set-github-secrets needs it." >&2; exit 1; }
fi

az account show >/dev/null 2>&1 || { echo "Not logged in. Run: az login" >&2; exit 1; }

SUBSCRIPTION_ID=$(az account show --query id -o tsv)
TENANT_ID=$(az account show --query tenantId -o tsv)
echo "Subscription: ${SUBSCRIPTION_ID}"
echo "Tenant:       ${TENANT_ID}"

echo ""
echo "== 1. State backend storage account =="
az group create --name "${RESOURCE_GROUP}" --location "${LOCATION}" --output none
az storage account create \
  --name "${STORAGE_ACCOUNT}" \
  --resource-group "${RESOURCE_GROUP}" \
  --location "${LOCATION}" \
  --sku Standard_LRS \
  --min-tls-version TLS1_2 \
  --output none
az storage container create \
  --account-name "${STORAGE_ACCOUNT}" \
  --name "${CONTAINER}" \
  --auth-mode login \
  --output none
echo "Resource group ${RESOURCE_GROUP}, storage account ${STORAGE_ACCOUNT}, container ${CONTAINER} ready."

echo ""
echo "== 2. CI -> Azure OIDC identity =="
APP_ID=$(az ad app list --display-name "${APP_NAME}" --query "[0].appId" -o tsv)
if [[ -z "${APP_ID}" ]]; then
  APP_ID=$(az ad app create --display-name "${APP_NAME}" --query appId -o tsv)
  echo "Created app registration ${APP_NAME} (${APP_ID})"
else
  echo "Reusing existing app registration ${APP_NAME} (${APP_ID})"
fi
az ad sp show --id "${APP_ID}" >/dev/null 2>&1 || az ad sp create --id "${APP_ID}" --output none

for pair in "${BRANCH_ENVIRONMENTS[@]}"; do
  branch="${pair%%:*}"
  credential_name="github-${branch}"
  subject="repo:${REPO}:ref:refs/heads/${branch}"
  existing=$(az ad app federated-credential list --id "${APP_ID}" --query "[?name=='${credential_name}'].name" -o tsv)
  if [[ -z "${existing}" ]]; then
    az ad app federated-credential create --id "${APP_ID}" --parameters "{
      \"name\": \"${credential_name}\",
      \"issuer\": \"https://token.actions.githubusercontent.com\",
      \"subject\": \"${subject}\",
      \"audiences\": [\"api://AzureADTokenExchange\"]
    }" --output none
    echo "Federated credential ${credential_name} created (${subject})"
  else
    echo "Federated credential ${credential_name} already exists"
  fi
done

echo ""
echo "== 3. Role assignments =="
assign_role_if_missing() {
  local role="$1" scope="$2"
  if ! az role assignment list --assignee "${APP_ID}" --role "${role}" --scope "${scope}" --query "[0]" -o tsv | grep -q .; then
    az role assignment create --assignee "${APP_ID}" --role "${role}" --scope "${scope}" --output none
    echo "Granted ${role} on ${scope}"
  else
    echo "${role} on ${scope} already granted"
  fi
}

assign_role_if_missing "Storage Blob Data Contributor" \
  "/subscriptions/${SUBSCRIPTION_ID}/resourceGroups/${RESOURCE_GROUP}/providers/Microsoft.Storage/storageAccounts/${STORAGE_ACCOUNT}"
# Subscription-level Contributor: simplest for a first pass (Terraform's own resource-group module
# creates each environment's resource group, so there's nothing narrower to scope to yet). Narrow
# this to individual resource groups later if you'd rather not grant subscription-wide Contributor.
assign_role_if_missing "Contributor" "/subscriptions/${SUBSCRIPTION_ID}"

echo ""
echo "== 4. GitHub Environment secrets (AZURE_CLIENT_ID/AZURE_TENANT_ID/AZURE_SUBSCRIPTION_ID) =="
if [[ "${SET_GITHUB_SECRETS}" -eq 1 ]]; then
  for pair in "${BRANCH_ENVIRONMENTS[@]}"; do
    environment="${pair#*:}"
    gh secret set AZURE_CLIENT_ID --env "${environment}" --body "${APP_ID}" -R "${REPO}"
    gh secret set AZURE_TENANT_ID --env "${environment}" --body "${TENANT_ID}" -R "${REPO}"
    gh secret set AZURE_SUBSCRIPTION_ID --env "${environment}" --body "${SUBSCRIPTION_ID}" -R "${REPO}"
    echo "Set AZURE_CLIENT_ID/AZURE_TENANT_ID/AZURE_SUBSCRIPTION_ID on GitHub Environment ${environment}"
  done
else
  echo "Add these three secrets to every GitHub Environment (personal, docs, integration, production):"
  echo "  AZURE_CLIENT_ID=${APP_ID}"
  echo "  AZURE_TENANT_ID=${TENANT_ID}"
  echo "  AZURE_SUBSCRIPTION_ID=${SUBSCRIPTION_ID}"
  echo "(re-run with --set-github-secrets to have this script do it for you via gh)"
fi

echo ""
echo "== Still needed by hand, per GitHub Environment (not generated here) =="
echo "  - GHCR_PULL_TOKEN: a classic PAT with read:packages"
echo "  - SQL_ADMIN_PASSWORD: e.g. \$(openssl rand -base64 24)"
echo "  - FCM_API_KEY: only if you want Android push notifications working"
echo "  - AKS_KUBERNETES_VERSION (a variable, not a secret): only needed on integration/production (AKS)"
