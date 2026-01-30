// Local Development Bicep - Two App Security Model
// App 1: Bot App (created by M365 Agents Toolkit) - uses client secret for Bot Service authentication
// App 2: SSO App (created by this Bicep) - uses federated credentials for user authentication
// This deploys: Bot Service Principal → SSO App Registration → Azure Bot Service → OAuth Connections

targetScope = 'resourceGroup'

@description('Name of the bot')
param botName string

@description('The Bot ID (Microsoft App ID) - created by M365 Agents Toolkit')
param botId string

@description('Bot messaging endpoint')
param botEndpoint string

@description('Tenant ID')
param tenantId string

@description('Location for all resources')
param location string = resourceGroup().location

@description('Bot Service SKU')
param botServiceSku string = 'F0'

// ========================================
// STEP 2: Create Azure Bot Service (First-time only)
// ========================================
// Uses Bot App (with client secret) for authentication
resource botService 'Microsoft.BotService/botServices@2021-03-01' = if (isFirstTimeDeployment) {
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
// STEP 7: Update Bot Endpoint (Always - for dev tunnel changes)
// ========================================
// This runs on every deployment to update the bot endpoint with the latest dev tunnel URL
module updateBotEndpoint 'modules/update-bot-endpoint.bicep' = if (!isFirstTimeDeployment) {
  name: 'update-bot-endpoint-local'
  params: {
    botServiceName: botName
    botAppId: botId
    botEndpoint: botEndpoint
    botAppTenantId: tenantId
    botDisplayName: botName
    botServiceSku: botServiceSku
  }
}