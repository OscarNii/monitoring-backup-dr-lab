<#
.SYNOPSIS
  Strongly guarded cleanup for the Monitoring, Backup & DR Lab.

.DESCRIPTION
  Designed/documented lab — nothing has been deployed. If a future approved
  deployment exists, this script removes ONLY the named lab resource group.
  It refuses unless the resource group name contains 'lab', shows the
  subscription and every resource that would be deleted, and requires the
  operator to type the full resource group name to confirm.
  Warning: soft-deleted backup data and vault protections may prevent or
  delay full deletion — that is the protection working as designed.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter(Mandatory = $true)]
    [string]$ResourceGroupName
)

$ErrorActionPreference = 'Stop'

if ($ResourceGroupName -notmatch 'lab') {
    throw "Refusing: '$ResourceGroupName' does not look like a lab resource group (name must contain 'lab')."
}

$context = Get-AzContext
if (-not $context) { throw 'Not signed in. Run Connect-AzAccount first.' }

$rg = Get-AzResourceGroup -Name $ResourceGroupName -ErrorAction SilentlyContinue
if (-not $rg) {
    Write-Host "Resource group '$ResourceGroupName' not found. Nothing to clean up."
    return
}

Write-Host "Subscription : $($context.Subscription.Name) ($($context.Subscription.Id))"
Write-Host "Account      : $($context.Account.Id)"
Write-Host "Will DELETE resource group '$ResourceGroupName' and everything in it:"
Get-AzResource -ResourceGroupName $ResourceGroupName |
    Select-Object Name, ResourceType, Location | Format-Table -AutoSize
Write-Warning 'This is irreversible (subject to soft-delete protections). Backup data in the vault will be affected.'

$confirmation = Read-Host "Type the full resource group name '$ResourceGroupName' to confirm deletion, anything else to abort"
if ($confirmation -ne $ResourceGroupName) {
    Write-Host 'Aborted. Nothing was deleted.'
    return
}

if ($PSCmdlet.ShouldProcess($ResourceGroupName, 'Delete lab resource group')) {
    Remove-AzResourceGroup -Name $ResourceGroupName -Force -Verbose
    Write-Host "Deletion submitted for '$ResourceGroupName'. Verify in the portal; soft-deleted items may linger per retention."
}
