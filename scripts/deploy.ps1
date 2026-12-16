<#
.SYNOPSIS
  Guarded deployment for the Monitoring, Backup & DR Lab (fictional hotel).

.DESCRIPTION
  Designed/documented lab. Nothing in this package has been deployed.
  This script is for a future, separately approved deployment only.
  It shows the current subscription/account, always runs a WhatIf preview,
  and requires explicit typed confirmation before deploying.
  No credentials are stored in this script; sign in with Connect-AzAccount.

.EXAMPLE
  ./scripts/deploy.ps1 -ResourceGroupName rg-hotelresilience-lab -Location westeurope -AlertEmail oncall@example.com
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter(Mandatory = $true)]
    [string]$ResourceGroupName,

    [string]$Location = 'westeurope',

    [Parameter(Mandatory = $true)]
    [string]$AlertEmail,

    [string]$NamePrefix = 'hotelres'
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Module -ListAvailable -Name Az.Resources)) {
    throw 'Az PowerShell module not found. Install with: Install-Module Az -Scope CurrentUser'
}

$context = Get-AzContext
if (-not $context) {
    throw 'Not signed in. Run Connect-AzAccount first, then re-run this script.'
}

Write-Host "Subscription : $($context.Subscription.Name) ($($context.Subscription.Id))"
Write-Host "Account      : $($context.Account.Id)"
Write-Host "ResourceGroup: $ResourceGroupName"
Write-Host "Location     : $Location"
Write-Host 'This deploys a LAB design (Log Analytics, action group, Recovery Services vault, backup policy, storage).'
Write-Host ''

$templateFile = Join-Path $PSScriptRoot '..\infra\main.bicep'
$parameters = @{
    location   = $Location
    namePrefix = $NamePrefix
    alertEmail = $AlertEmail
}

# WhatIf preview first, always.
Write-Host 'Running WhatIf preview...'
New-AzResourceGroupDeployment -ResourceGroupName $ResourceGroupName `
    -TemplateFile $templateFile -TemplateParameterObject $parameters -WhatIf

$confirmation = Read-Host "Type 'deploy' to proceed with deployment to '$ResourceGroupName', anything else to abort"
if ($confirmation -ne 'deploy') {
    Write-Host 'Aborted. Nothing was deployed.'
    return
}

if ($PSCmdlet.ShouldProcess($ResourceGroupName, 'Deploy Monitoring/Backup/DR lab template')) {
    if (-not (Get-AzResourceGroup -Name $ResourceGroupName -ErrorAction SilentlyContinue)) {
        New-AzResourceGroup -Name $ResourceGroupName -Location $Location | Out-Null
    }
    New-AzResourceGroupDeployment -ResourceGroupName $ResourceGroupName `
        -TemplateFile $templateFile -TemplateParameterObject $parameters -Verbose
    Write-Host 'Deployment submitted. Run scripts/validate.ps1 and scripts/health-check.ps1 (read-only) to verify.'
}
