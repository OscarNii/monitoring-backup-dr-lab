<#
.SYNOPSIS
  Read-only health summary for a future approved deployment of this lab.

.DESCRIPTION
  Designed/documented lab — nothing has been deployed. After an approved
  deployment, this script summarises (read-only): resources present,
  vault backup items and last job states where available, and pointers to
  the KQL queries in ../queries for heartbeat/backup/identity health.
  It never modifies, deletes, or restores anything.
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

$resources = Get-AzResource -ResourceGroupName $ResourceGroupName -ErrorAction SilentlyContinue
if (-not $resources) {
    Write-Warning 'No resources found (expected before any deployment).'
    return
}
$resources | Select-Object Name, ResourceType, Location | Format-Table -AutoSize

$vault = Get-AzRecoveryServicesVault -ResourceGroupName $ResourceGroupName -ErrorAction SilentlyContinue
if ($vault) {
    Write-Host "Vault: $($vault.Name)"
    $jobs = Get-AzRecoveryServicesBackupJob -VaultId $vault.ID -ErrorAction SilentlyContinue |
        Sort-Object StartTime -Descending | Select-Object -First 10
    if ($jobs) {
        $jobs | Select-Object Operation, Status, StartTime, EndTime | Format-Table -AutoSize
        $failed = $jobs | Where-Object { $_.Status -eq 'Failed' }
        if ($failed) { Write-Warning "$($failed.Count) of the last 10 backup jobs failed — see docs/troubleshooting.md Tree 2." }
    } else {
        Write-Host 'No backup jobs yet (no protected items, or vault newly created).'
    }
}

Write-Host ''
Write-Host 'Deeper health checks (Log Analytics KQL in ../queries):'
Write-Host '  queries/heartbeat-and-health.kql        M01 heartbeat, capacity'
Write-Host '  queries/backup-and-restore.kql          M20/M21 failures, restore freshness'
Write-Host '  queries/identity-and-core-services.kql  AD/DNS/DHCP/GPO health'
Write-Host 'Read-only health check complete. No changes were made.'
