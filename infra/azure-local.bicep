// Local Development Bicep - Azure Bot Service for local debugging
// Creates an Azure Bot Service that points to your dev tunnel endpoint

targetScope = 'resourceGroup'

@description('Name of the bot')
param botName string

@description('The Bot ID (Microsoft App ID) - created by M365 Agents Toolkit')
param botId string

@description('Bot messaging endpoint')
param botEndpoint string

@description('Tenant ID')
param tenantId string

@description('Bot Service SKU')
param botServiceSku string = 'F0'

// ========================================
// Azure Bot Service
// ========================================
resource botService 'Microsoft.BotService/botServices@2021-03-01' = {
  kind: 'azurebot'
  location: 'global'
  name: botName
  properties: {
    displayName: botName
    endpoint: botEndpoint
    msaAppId: botId
    msaAppTenantId: tenantId
    msaAppType: 'SingleTenant'
  }
  sku: {
    name: botServiceSku
  }
}

// ========================================
// Teams Channel
// ========================================
resource teamsChannel 'Microsoft.BotService/botServices/channels@2021-03-01' = {
  parent: botService
  name: 'MsTeamsChannel'
  location: 'global'
  properties: {
    channelName: 'MsTeamsChannel'
  }
}

output botServiceName string = botService.name
