@description('Name of the Azure SQL logical server.')
param sqlServerName string

@description('Key Vault key URI with version.')
param keyVaultKeyUri string

@description('Server key name in format: vaultName_keyName_keyVersion.')
param serverKeyName string

resource sqlServer 'Microsoft.Sql/servers@2023-08-01-preview' existing = {
  name: sqlServerName
}

resource serverKey 'Microsoft.Sql/servers/keys@2023-08-01-preview' = {
  parent: sqlServer
  name: serverKeyName
  properties: {
    serverKeyType: 'AzureKeyVault'
    uri: keyVaultKeyUri
  }
}

resource encryptionProtector 'Microsoft.Sql/servers/encryptionProtector@2023-08-01-preview' = {
  parent: sqlServer
  name: 'current'
  dependsOn: [serverKey]
  properties: {
    serverKeyType: 'AzureKeyVault'
    serverKeyName: serverKeyName
    autoRotationEnabled: true
  }
}
