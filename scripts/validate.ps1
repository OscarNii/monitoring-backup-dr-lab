<#
.SYNOPSIS
  Read-only validation for a future approved deployment of this lab.

.DESCRIPTION
  Designed/documented lab — nothing has been deployed. After an approved
  deployment, this script checks (read-only): vault redundancy/cross-region
  restore/soft-delete state, backup policy presence, storage public-access
  and TLS settings, Log Analytics retention, and action group receivers.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ResourceGroupName
)

$ErrorActionPreference = 'Stop'

$context = Get-AzContext
if (-not $context) { throw 'Not signed in. Run Connect-AzAccount first.' }
Write-Host "Subscription: $($context.Subscription.Name)  ResourceGroup: $ResourceGroupName"
Write-Host ''

$vault = Get-AzRecoveryServicesVault -ResourceGroupName $ResourceGroupName -ErrorAction SilentlyContinue
if ($vault) {
    Write-Host "[vault] $($vault.Name) location=$($vault.Location)"
    $vaultDetail = Get-AzRecoveryServicesVault -ResourceGroupName $ResourceGroupName -Name $vault.Name
    $vaultDetail.Properties | Format-List
    $policies = Get-AzRecoveryServicesBackupProtectionPolicy -VaultId $vault.ID -ErrorAction SilentlyContinue
    foreach ($policy in $policies) { Write-Host "[policy] $($policy.Name)" }
} else {
    Write-Warning 'No Recovery Services vault found (expected before any deployment).'
}

$storageAccounts = Get-AzStorageAccount -ResourceGroupName $ResourceGroupName -ErrorAction SilentlyContinue
foreach ($sa in $storageAccounts) {
    Write-Host "[storage] $($sa.StorageAccountName) sku=$($sa.Sku.Name) publicNetworkAccess=$($sa.PublicNetworkAccess) allowBlobPublicAccess=$($sa.AllowBlobPublicAccess) httpsOnly=$($sa.EnableHttpsTrafficOnly) minTls=$($sa.MinimumTlsVersion)"
    if ($sa.PublicNetworkAccess -ne 'Disabled') { Write-Warning 'Storage public network access is not Disabled.' }
    if ($sa.AllowBlobPublicAccess) { Write-Warning 'Blob public access is allowed.' }
}

$workspaces = Get-AzOperationalInsightsWorkspace -ResourceGroupName $ResourceGroupName -ErrorAction SilentlyContinue
foreach ($ws in $workspaces) {
    Write-Host "[log-analytics] $($ws.Name) retentionDays=$($ws.RetentionInDays) sku=$($ws.Sku)"
}

$actionGroups = Get-AzActionGroup -ResourceGroupName $ResourceGroupName -ErrorAction SilentlyContinue
foreach ($ag in $actionGroups) {
    Write-Host "[action-group] $($ag.Name) enabled=$($ag.Enabled) emailReceivers=$($ag.EmailReceivers.Count)"
}

Write-Host ''
Write-Host 'Read-only validation complete. No changes were made.'
