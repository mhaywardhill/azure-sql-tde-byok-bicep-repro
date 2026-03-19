targetScope = 'resourceGroup'

@description('Azure region for all resources.')
param location string = resourceGroup().location

@description('Name of the Azure SQL logical server (global uniqueness required).')
param sqlServerName string

@description('Name of the Azure Key Vault (global uniqueness required).')
param keyVaultName string

@description('Name of the key in Key Vault for TDE.')
param keyName string = 'tde-protector'

@description('Entra administrator login name (user, group, or service principal display name).')
param entraAdminLogin string

@description('Object ID (GUID) of the Entra administrator principal.')
param entraAdminObjectId string

@description('Name of the SQL database.')
param databaseName string = 'appdb'

@description('SKU name for the SQL database.')
param databaseSkuName string = 'S0'

@description('SKU tier for the SQL database.')
param databaseSkuTier string = 'Standard'

module sqlServer './modules/sql-server.bicep' = {
  name: 'sql-server-deployment'
  params: {
    location: location
    sqlServerName: sqlServerName
    entraAdminLogin: entraAdminLogin
    entraAdminObjectId: entraAdminObjectId
  }
}

module keyVault './modules/key-vault.bicep' = {
  name: 'key-vault-deployment'
  params: {
    location: location
    keyVaultName: keyVaultName
    keyName: keyName
    sqlServerPrincipalId: sqlServer.outputs.sqlServerPrincipalId
  }
}

module sqlServerTde './modules/sql-server-tde.bicep' = {
  name: 'sql-server-tde-deployment'
  params: {
    sqlServerName: sqlServer.outputs.sqlServerName
    keyVaultKeyUri: keyVault.outputs.keyUriWithVersion
    serverKeyName: '${keyVault.outputs.keyVaultName}_${keyVault.outputs.keyName}_${last(split(keyVault.outputs.keyUriWithVersion, '/'))}'
  }
}

module sqlDatabase './modules/sql-database.bicep' = {
  name: 'sql-database-deployment'
  dependsOn: [sqlServerTde]
  params: {
    location: location
    sqlServerName: sqlServer.outputs.sqlServerName
    databaseName: databaseName
    databaseSkuName: databaseSkuName
    databaseSkuTier: databaseSkuTier
  }
}

output sqlServerId string = sqlServer.outputs.sqlServerId
output sqlServerFqdn string = sqlServer.outputs.sqlServerFqdn
output keyVaultName string = keyVault.outputs.keyVaultName
output keyVaultUri string = keyVault.outputs.keyVaultUri
output databaseId string = sqlDatabase.outputs.databaseId
