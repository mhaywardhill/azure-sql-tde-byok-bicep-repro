# Azure SQL TDE with Customer Managed Key (BYOK) — Bicep

Deploy an Azure SQL logical server and database with Transparent Data Encryption (TDE) using a customer-managed key (CMK / BYOK) stored in Azure Key Vault. All resources are defined as Bicep modules.

## Architecture

```text
+-------------------------------------- Resource Group -------------------------------------+
|                                                                                           |
|   +---------------------------+                   +-----------------------------------+   |
|   | Azure Key Vault           |                   | Azure SQL Server                  |   |
|   | (RBAC, purge-protected)   |                   | (system-assigned managed identity)|   |
|   +-------------+-------------+                   +----------------+------------------+   |
|                 |                                                  |                      |
|                 v                                                  v                      |
|   +---------------------------+                   +-----------------------------------+   |
|   | RSA 2048 Key              |                   | Server Key                        |   |
|   | (tde-protector)           |<--wraps/unwraps---| (AzureKeyVault type)              |   |
|   +---------------------------+                   +----------------+------------------+   |
|                                                                    |                      |
|                 ^                                                  v                      |
|                 |                                  +-----------------------------------+  |
|                 |                                  | Encryption Protector (CMK)        |  |
|                 |                                  | (auto-rotation enabled)           |  |
|                 |                                  +----------------+------------------+  |
|                 |                                                   |                     |
|                 |                                                   v                     |
|                 |                                  +-----------------------------------+  |
|                 |                                  | SQL Database (appdb)              |  |
|                 |                                  | TDE encrypted with CMK            |  |
|                 |                                  +-----------------------------------+  |
|                 |                                                                         |
|   +-----------------------------------------------------------------------+               |
|   | Role Assignment                                                       |               |
|   | SQL Server Identity --> Key Vault Crypto Service Encryption User      |               |
|   +-----------------------------------------------------------------------+               |
|                                                                                           |
+-------------------------------------------------------------------------------------------+
```

## Prerequisites

- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) v2.50+
- An Azure subscription
- The deploying identity needs:
  - **Contributor** on the target resource group (to create resources)
  - **User Access Administrator** or **Owner** on the resource group (to create the Key Vault role assignment)

## Project Structure

```
├── deploy.sh                              # Deployment script
└── infra/
    ├── main.bicep                         # Orchestrates all modules
    ├── main.parameters.json               # Sample parameter values
    └── modules/
        ├── key-vault.bicep                # Key Vault + key + role assignment
        ├── sql-server.bicep               # SQL logical server with managed identity
        ├── sql-server-tde.bicep           # Server key + encryption protector (CMK)
        └── sql-database.bicep             # SQL Database
```

## Deployment

### Option 1 — Using the deploy script

```bash
export RESOURCE_GROUP="rg-sql-tde-byok"
export LOCATION="eastus"
export SQL_SERVER_NAME="<globally-unique-sql-server-name>"
export KEY_VAULT_NAME="<globally-unique-key-vault-name>"
export ENTRA_ADMIN_LOGIN="<entra-admin-display-name>"
export ENTRA_ADMIN_OBJECT_ID="<entra-admin-object-id-guid>"

./deploy.sh
```

### Option 2 — Using Azure CLI directly

```bash
az group create --name rg-sql-tde-byok --location eastus

az deployment group create \
  --resource-group rg-sql-tde-byok \
  --template-file infra/main.bicep \
  --parameters infra/main.parameters.json
```

## Parameters

| Parameter | Required | Default | Description |
|---|---|---|---|
| `location` | No | Resource group location | Azure region |
| `sqlServerName` | Yes | — | Globally unique SQL server name |
| `keyVaultName` | Yes | — | Globally unique Key Vault name |
| `keyName` | No | `tde-protector` | Name of the key in Key Vault |
| `entraAdminLogin` | Yes | — | Entra admin display name |
| `entraAdminObjectId` | Yes | — | Entra admin object ID (GUID) |
| `databaseName` | No | `appdb` | SQL database name |
| `databaseSkuName` | No | `S0` | Database SKU name |
| `databaseSkuTier` | No | `Standard` | Database SKU tier |

## How It Works

1. **SQL Server** is created with a system-assigned managed identity and Entra-only authentication.
2. **Key Vault** is created with RBAC authorization, soft-delete, and purge protection enabled. An RSA 2048 key is generated for TDE.
3. The SQL Server's managed identity is granted the **Key Vault Crypto Service Encryption User** role on the vault.
4. The key is registered as a **server key** on the SQL Server and set as the **encryption protector** with auto-rotation enabled.
5. The **SQL Database** is created — it automatically inherits the server-level CMK encryption.