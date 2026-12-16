// Monitoring, Backup and Disaster Recovery Lab
// Fictional 180-room 4-star Amsterdam hotel. Designed/documented lab:
// this template has been compiled locally but NOT deployed to Azure.
// Scope: Log Analytics, action group, Recovery Services vault (GRS +
// cross-region restore + soft delete), VM backup policy, geo-redundant
// storage for backup artefacts/reports, diagnostic settings, tags, outputs.
// No credentials, tenant IDs, or production data.

@description('Azure region for the lab resources. West Europe is primary for the Netherlands; North Europe is the paired/DR region for cross-region restore.')
param location string = 'westeurope'

@description('Short prefix used in resource names. Lowercase letters and numbers only.')
@minLength(3)
@maxLength(9)
param namePrefix string = 'hotelres'

@description('Email address for Sev 0/1 alert notifications. Placeholder in the example parameters; supply a real monitored mailbox only at approved deployment time.')
param alertEmail string

@description('Log Analytics retention in days (hot). Archive-tier retention is a per-table policy decision, see docs/cost-and-governance.md.')
@minValue(30)
@maxValue(730)
param logRetentionDays int = 30

@description('Soft-delete retention for the Recovery Services vault, in days.')
@minValue(14)
@maxValue(180)
param softDeleteRetentionDays int = 14

@description('Daily backup retention in days for the VM backup policy.')
@minValue(7)
@maxValue(365)
param dailyRetentionDays int = 30

@description('Tags applied to every resource.')
param tags object = {
  project: 'monitoring-backup-dr-lab'
  environment: 'lab'
  owner: 'Emmanuel Oscar Sowah Jnr'
  purpose: 'Hotel monitoring backup DR design'
  dataClassification: 'fictional-lab-no-production-data'
}

var logAnalyticsName = 'log-${namePrefix}'
var actionGroupName = 'ag-${namePrefix}-sev01'
var vaultName = 'rsv-${namePrefix}'
var storageName = 'st${namePrefix}${uniqueString(resourceGroup().id)}'
var backupPolicyName = 'pol-vm-daily-${namePrefix}'

resource logAnalytics 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: logAnalyticsName
  location: location
  tags: tags
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: logRetentionDays
    features: {
      enableLogAccessUsingOnlyResourcePermissions: true
    }
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
  }
}

resource actionGroup 'Microsoft.Insights/actionGroups@2023-01-01' = {
  name: actionGroupName
  location: 'Global'
  tags: tags
  properties: {
    groupShortName: 'hotelSev01'
    enabled: true
    emailReceivers: [
      {
        name: 'oncall-email'
        emailAddress: alertEmail
        useCommonAlertSchema: true
      }
    ]
  }
}

resource vault 'Microsoft.RecoveryServices/vaults@2024-04-01' = {
  name: vaultName
  location: location
  tags: tags
  sku: {
    name: 'RS0'
    tier: 'Standard'
  }
  properties: {
    redundancySettings: {
      standardTierStorageRedundancy: 'GeoRedundant'
      crossRegionRestore: 'Enabled'
    }
    securitySettings: {
      softDeleteSettings: {
        softDeleteState: 'Enabled'
        softDeleteRetentionPeriodInDays: softDeleteRetentionDays
        enhancedSecurityState: 'Enabled'
      }
      // Immutability starts Unlocked in this design. Locking is irreversible
      // for existing recovery points and needs management sign-off first
      // (see docs/backup-policy.md).
      immutabilitySettings: {
        state: 'Unlocked'
      }
    }
    monitoringSettings: {
      azureMonitorAlertSettings: {
        alertsForAllJobFailures: 'Enabled'
      }
    }
  }
}

resource vmBackupPolicy 'Microsoft.RecoveryServices/vaults/backupPolicies@2024-04-01' = {
  parent: vault
  name: backupPolicyName
  properties: {
    backupManagementType: 'AzureIaasVM'
    instantRpRetentionRangeInDays: 2
    schedulePolicy: {
      schedulePolicyType: 'SimpleSchedulePolicy'
      scheduleRunFrequency: 'Daily'
      scheduleRunTimes: [
        '2025-01-01T01:00:00Z'
      ]
      scheduleWeeklyFrequency: 0
    }
    retentionPolicy: {
      retentionPolicyType: 'LongTermRetentionPolicy'
      dailySchedule: {
        retentionTimes: [
          '2025-01-01T01:00:00Z'
        ]
        retentionDuration: {
          count: dailyRetentionDays
          durationType: 'Days'
        }
      }
      weeklySchedule: {
        daysOfTheWeek: [
          'Sunday'
        ]
        retentionTimes: [
          '2025-01-01T01:00:00Z'
        ]
        retentionDuration: {
          count: 8
          durationType: 'Weeks'
        }
      }
      monthlySchedule: {
        retentionScheduleFormatType: 'Weekly'
        retentionScheduleWeekly: {
          daysOfTheWeek: [
            'Sunday'
          ]
          weeksOfTheMonth: [
            'First'
          ]
        }
        retentionTimes: [
          '2025-01-01T01:00:00Z'
        ]
        retentionDuration: {
          count: 12
          durationType: 'Months'
        }
      }
    }
    timeZone: 'W. Europe Standard Time'
  }
}

resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: storageName
  location: location
  tags: tags
  sku: {
    name: 'Standard_GRS'
  }
  kind: 'StorageV2'
  properties: {
    accessTier: 'Hot'
    allowBlobPublicAccess: false
    allowSharedKeyAccess: false
    supportsHttpsTrafficOnly: true
    minimumTlsVersion: 'TLS1_2'
    publicNetworkAccess: 'Disabled'
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices'
    }
    encryption: {
      keySource: 'Microsoft.Storage'
      services: {
        blob: {
          enabled: true
        }
        file: {
          enabled: true
        }
      }
    }
  }
}

resource vaultDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'diag-${vaultName}-to-log'
  scope: vault
  properties: {
    workspaceId: logAnalytics.id
    logs: [
      {
        categoryGroup: 'allLogs'
        enabled: true
      }
    ]
    metrics: [
      {
        category: 'AllMetrics'
        enabled: true
      }
    ]
  }
}

output logAnalyticsWorkspaceId string = logAnalytics.id
output logAnalyticsName string = logAnalytics.name
output actionGroupId string = actionGroup.id
output recoveryServicesVaultName string = vault.name
output vmBackupPolicyName string = vmBackupPolicy.name
output storageAccountName string = storage.name
output primaryRegion string = location
output drRegionNote string = 'North Europe is the paired/DR region: cross-region restore target for the geo-redundant vault.'
