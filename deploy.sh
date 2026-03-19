#!/usr/bin/env bash

set -euo pipefail

if ! command -v az >/dev/null 2>&1; then
  echo "Error: Azure CLI (az) is not installed or not in PATH." >&2
  exit 1
fi

if ! az account show >/dev/null 2>&1; then
  echo "Error: You are not logged in. Run: az login" >&2
  exit 1
fi

required_vars=(
  RESOURCE_GROUP
  LOCATION
  SQL_SERVER_NAME
  KEY_VAULT_NAME
  ENTRA_ADMIN_LOGIN
  ENTRA_ADMIN_OBJECT_ID
)

for var_name in "${required_vars[@]}"; do
  if [[ -z "${!var_name:-}" ]]; then
    echo "Error: Required environment variable '${var_name}' is not set." >&2
    exit 1
  fi
done

KEY_NAME="${KEY_NAME:-tde-protector}"
DATABASE_NAME="${DATABASE_NAME:-appdb}"
DATABASE_SKU_NAME="${DATABASE_SKU_NAME:-S0}"
DATABASE_SKU_TIER="${DATABASE_SKU_TIER:-Standard}"

echo "Ensuring resource group '${RESOURCE_GROUP}' exists in '${LOCATION}'..."
az group create --name "${RESOURCE_GROUP}" --location "${LOCATION}" >/dev/null

echo "Deploying SQL Server with TDE BYOK (CMK) encryption..."
az deployment group create \
  --resource-group "${RESOURCE_GROUP}" \
  --template-file "infra/main.bicep" \
  --parameters \
    location="${LOCATION}" \
    sqlServerName="${SQL_SERVER_NAME}" \
    keyVaultName="${KEY_VAULT_NAME}" \
    keyName="${KEY_NAME}" \
    entraAdminLogin="${ENTRA_ADMIN_LOGIN}" \
    entraAdminObjectId="${ENTRA_ADMIN_OBJECT_ID}" \
    databaseName="${DATABASE_NAME}" \
    databaseSkuName="${DATABASE_SKU_NAME}" \
    databaseSkuTier="${DATABASE_SKU_TIER}"

echo "Deployment completed successfully."
