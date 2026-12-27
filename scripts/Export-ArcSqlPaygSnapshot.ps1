#Requires -Version 7.0

<#
.SYNOPSIS
  Read-only snapshot of SQL Server enabled by Azure Arc, to compare BEFORE and AFTER a PAYG change.
  Snapshot somente leitura do SQL Server habilitado pelo Azure Arc, para comparar ANTES e DEPOIS de uma mudanca PAYG.

.DESCRIPTION
  Reads Azure Resource Graph (machines, SQL extension, SQL instances, SQLServerLicense) and writes a local CSV.
  No Azure resource or licensing changes are made.
  One row per host ID that has SQL instance resources, with:
    Scenario  DirectPAYG           extension LicenseType = PAYG and no physical core license applied
              PhysicalCoreLicense  UsePhysicalCoreLicense applied (physical core license / unlimited virtualization)
              NotPAYG              Paid, LicenseOnly or not reported
              Unknown              no Arc machine or no SQL extension visible in ARG
    Check     OK or ATTENTION, with Findings codes (see below)
  Findings (ATTENTION): NO_MACHINE, ARC_NOT_CONNECTED, EXT_MISSING, EXT_NOT_SUCCEEDED, ESU_MISSING,
                        PCORE_NO_LICENSE_VISIBLE, PCORE_PLAN_MISMATCH
  Findings (INFO):      SQL_NOT_DISCOVERED, FREE_EDITIONS_ONLY, CONSENT_NOT_REPORTED
  Core values are estimates (same rules as the PAYG workbook), not billing.

  Run it once BEFORE the change (-Label Before) and once AFTER (-Label After), then use Compare-ArcSqlPaygSnapshot.ps1.
  Keep the CSV with its .scope.json file, which records hashes of the requested subscription set and CSV.
  Keep both private and out of the repository (the default path is ignored by Git).

.NOTES
  Personal and independent project without institutional endorsement by Microsoft.
  GitHub Copilot in VS Code assisted with authoring. Review results against official sources and keep environment data private.
  Projeto pessoal e independente, sem endosso institucional da Microsoft.
  O GitHub Copilot no VS Code auxiliou na autoria. Confira os resultados nas fontes oficiais e mantenha privados os dados do ambiente.

.LINK
  https://github.com/fabiotreze/AzureArcBRTips/blob/main/DISCLAIMER.md

.LINK
  https://github.com/fabiotreze/AzureArcBRTips/blob/main/SECURITY.md

.EXAMPLE
  ./Export-ArcSqlPaygSnapshot.ps1 -Label Before -Subscriptions <subscription-id>
  ./Export-ArcSqlPaygSnapshot.ps1 -Label After -Subscriptions <subscription-id>
#>
[CmdletBinding()]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Used inside a separate function via implicit script scope, not passed as a formal parameter -- a known PSScriptAnalyzer false positive for this pattern.')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Interactive CLI tool: Write-Host is used deliberately for status/progress output to the operator, never for a function''s return value.')]
param(
  [string]$Label = 'snapshot',
  [string]$OutDir = (Join-Path (Get-Location) 'arc-payg-snapshots'),
  [string[]]$Subscriptions
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ArcQuerySupport.ps1')
. (Join-Path $PSScriptRoot 'ArcSqlPaygSnapshotSupport.ps1')

$script:Queries = [ordered]@{
  Instances = @"
resources
| where type =~ 'microsoft.azurearcdata/sqlserverinstances'
| project id, HostId=tolower(tostring(properties.containerResourceId)), Edition=tostring(properties.edition), Version=tostring(properties.version), InstanceLicenseType=tostring(properties.licenseType), LastInstanceInventory=tostring(properties.lastInventoryUploadTime)
| order by id asc
"@
  Machines = @"
resources
| where type =~ 'microsoft.hybridcompute/machines'
| project id, HostId=tolower(id), MachineName=name, SubscriptionId=subscriptionId, TenantId=tenantId, ResourceGroup=resourceGroup, ArcStatus=tostring(properties.status), OsType=tostring(properties.osType), SqlDiscovered=tostring(properties.detectedProperties.mssqldiscovered), LogicalCores=toint(properties.detectedProperties.logicalCoreCount), PhysicalCores=toint(properties.detectedProperties.coreCount), Manufacturer=tostring(properties.detectedProperties.manufacturer), Model=tostring(properties.detectedProperties.model)
| order by id asc
"@
  Extensions = @"
resources
| where type =~ 'microsoft.hybridcompute/machines/extensions'
| where tostring(properties.publisher) =~ 'Microsoft.AzureData'
| where tostring(properties.type) in~ ('WindowsAgent.SqlServer','LinuxAgent.SqlServer')
| project id, HostId=tolower(substring(id, 0, indexof(tolower(id), '/extensions'))), ExtensionState=tostring(properties.provisioningState), ExtensionVersion=tostring(properties.typeHandlerVersion), LicenseType=tostring(properties.settings.LicenseType), UsePcore=tostring(properties.settings.UsePhysicalCoreLicense.IsApplied), EnableESU=tostring(properties.settings.enableExtendedSecurityUpdates), Consent=tostring(properties.settings.ConsentToRecurringPAYG.Consented)
| order by id asc
"@
  Licenses = @"
resources
| where type =~ 'microsoft.azurearcdata/sqlserverlicenses'
| project id, LicenseSubscriptionId=subscriptionId, LicenseTenantId=tenantId, LicenseResourceGroup=resourceGroup, BillingPlan=tostring(properties.billingPlan), ActivationState=tostring(properties.activationState), ScopeType=tostring(properties.scopeType), LicenseCores=toint(properties.physicalCores)
| order by id asc
"@
}

function ConvertTo-VersionMajor {
  param([string]$Version)
  switch -Regex ($Version) {
    'SQL Server 2012|^11\.' { 'SQL Server 2012'; break }
    'SQL Server 2014|^12\.' { 'SQL Server 2014'; break }
    'SQL Server 2016|^13\.' { 'SQL Server 2016'; break }
    'SQL Server 2017|^14\.' { 'SQL Server 2017'; break }
    'SQL Server 2019|^15\.' { 'SQL Server 2019'; break }
    'SQL Server 2022|^16\.' { 'SQL Server 2022'; break }
    'SQL Server 2025|^17\.' { 'SQL Server 2025'; break }
    default { if ($Version) { $Version } else { 'Not identified' } }
  }
}

function Get-EditionRank {
  param([string]$Edition)
  if ($Edition -match 'Evaluation') { return 1 }
  if ($Edition -match 'Developer') { return 2 }
  if ($Edition -match 'Express') { return 3 }
  if ($Edition -match 'Enterprise') { 6 } elseif ($Edition -match 'Standard') { 5 } elseif ($Edition -match 'Web') { 4 }
  else { 0 }
}

function New-HostRecord {
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Builds and returns in-memory pscustomobject records only -- no file, registry, or external resource is changed.')]
  param($Instances, $Machines, $Extensions, $Licenses, [string]$SnapshotLabel, [string]$CapturedAt)

  $machineBy = @{}; foreach ($m in $Machines) { $machineBy[[string]$m.HostId] = $m }
  $extBy = @{}; foreach ($e in $Extensions) { $extBy[[string]$e.HostId] = $e }
  $groups = $Instances | Where-Object { ([string]$_.HostId) -like '*/providers/microsoft.hybridcompute/machines/*' } | Group-Object { [string]$_.HostId }

  foreach ($g in $groups) {
    $hostId = $g.Name
    $m = $machineBy[$hostId]; $x = $extBy[$hostId]
    $editions = @($g.Group | ForEach-Object { [string]$_.Edition } | Sort-Object -Unique)
    $versions = @($g.Group | ForEach-Object { ConvertTo-VersionMajor -Version ([string]$_.Version) } | Sort-Object -Unique)
    $activeRows = @($g.Group | Where-Object InstanceLicenseType -ne 'HADR')
    $rankRows = if ($activeRows.Count) { $activeRows } else { $g.Group }
    $topRank = ($rankRows | ForEach-Object { Get-EditionRank -Edition ([string]$_.Edition) } | Measure-Object -Maximum).Maximum
    $topEdition = switch ($topRank) { 6 { 'Enterprise' } 5 { 'Standard' } 4 { 'Web' } 3 { 'Express' } 2 { 'Developer' } 1 { 'Evaluation' } default { 'Not identified' } }
    $active = $activeRows.Count
    $freeOnly = @($g.Group | Where-Object { ([string]$_.Edition) -notmatch 'Developer|Evaluation|Express' }).Count -eq 0
    $esuVersion = @($g.Group | Where-Object {
      (ConvertTo-VersionMajor -Version ([string]$_.Version)) -in 'SQL Server 2014', 'SQL Server 2016' -and
      ([string]$_.Edition) -notmatch '\b(?:Developer|Evaluation|Express|Web)\b'
    }).Count -gt 0
    $serverCal = @($g.Group | Where-Object InstanceLicenseType -eq 'ServerCAL').Count -gt 0
    $lastInv = ($g.Group | ForEach-Object { [string]$_.LastInstanceInventory } | Where-Object { $_ } | Sort-Object -Descending | Select-Object -First 1)

    $arcStatus = if ($m) { [string]$m.ArcStatus } else { '' }
    $licenseType = if ($x -and [string]$x.LicenseType) { [string]$x.LicenseType } else { 'Not reported' }
    $pcore = [bool]($x -and ([string]$x.UsePcore) -eq 'true')
    $extState = if ($x) { [string]$x.ExtensionState } else { '' }
    $hostSub = if ($m) { [string]$m.SubscriptionId } else { ($hostId -split '/')[2] }
    $hostRg = if ($m) { [string]$m.ResourceGroup } else { ($hostId -split '/')[4] }
    $hostTenant = if ($m) { [string]$m.TenantId } else { '' }

    # Core estimate: same rules as the workbook (not billing).
    $isVm = $m.Manufacturer -cmatch 'VMware|QEMU|Amazon EC2|OpenStack|Hetzner|Mission Critical Cloud|DigitalOcean|UpCloud|oVirt|Alibaba|KubeVirt|Parallels|Bochs|XEN|Xen' -or
      $m.Model -cmatch 'OpenStack|Droplet|oVirt|Hypervisor|Virtual|BHYVE|KVM|Google Compute Engine' -or
      ($m.Manufacturer -clike '*Nutanix*' -and $m.Model -clike '*AHV*')
    $physicalForm = (-not $isVm) -and $m -and [string]$m.Model -and [string]$m.Manufacturer
    $logical = if ($m -and $null -ne $m.LogicalCores) { [int]$m.LogicalCores } else { $null }
    $physical = if ($m -and $null -ne $m.PhysicalCores) { [int]$m.PhysicalCores } else { $null }
    $raw = if ($physicalForm) { if ($null -ne $physical) { $physical } else { $logical } } else { if ($null -ne $logical) { $logical } else { $physical } }
    $hostIsLinux = $m -and ([string]$m.OsType) -eq 'linux'
    $cores = $null
    if ($topEdition -in 'Express', 'Developer', 'Evaluation' -or ($active -eq 0 -and -not $hostIsLinux)) { $cores = 0 }
    elseif ($serverCal -or $extState -ne 'Succeeded' -or $pcore -or $topEdition -eq 'Not identified' -or $null -eq $raw -or $raw -le 0) { $cores = $null }
    elseif ($topEdition -eq 'Standard') {
      $standard2025 = $rankRows | Where-Object { (Get-EditionRank -Edition $_.Edition) -eq 5 -and (ConvertTo-VersionMajor -Version $_.Version) -eq 'SQL Server 2025' } | Select-Object -First 1
      $stdLimit = if ($standard2025) { 32 } else { 24 }
      $cores = [math]::Max(4, [math]::Min($raw, $stdLimit))
    }
    else { $cores = [math]::Max(4, $raw) }

    # Scope + plan are candidate evidence only. An unknown tenant never matches another unknown tenant.
    $cand = @(foreach ($lic in $Licenses) {
      if ($lic.ActivationState -ne 'Activated') { continue }
      switch ($lic.ScopeType) {
        'Tenant' { if ($hostTenant -and $lic.LicenseTenantId -eq $hostTenant) { $lic } }
        'Subscription' { if ($hostSub -and $lic.LicenseSubscriptionId -eq $hostSub) { $lic } }
        'ResourceGroup' {
          if ($hostSub -and $hostRg -and $lic.LicenseSubscriptionId -eq $hostSub -and $lic.LicenseResourceGroup -eq $hostRg) { $lic }
        }
      }
    })
    $plans = @($cand | ForEach-Object { [string]$_.BillingPlan } | Sort-Object -Unique)

    $scenario = if (-not $m -or -not $x) { 'Unknown' }
    elseif ($pcore) { 'PhysicalCoreLicense' }
    elseif ($licenseType -eq 'PAYG') { 'DirectPAYG' }
    else { 'NotPAYG' }

    $attention = [System.Collections.Generic.List[string]]::new()
    $info = [System.Collections.Generic.List[string]]::new()
    if (-not $m) { $attention.Add('NO_MACHINE') }
    elseif ($arcStatus -ne 'Connected') { $attention.Add('ARC_NOT_CONNECTED') }
    if ($m) {
      if (-not $x) { $attention.Add('EXT_MISSING') } elseif ($extState -ne 'Succeeded') { $attention.Add('EXT_NOT_SUCCEEDED') }
      if (([string]$m.SqlDiscovered) -ne 'true') { $info.Add('SQL_NOT_DISCOVERED') }
    }
    if ($esuVersion -and $x -and ([string]$x.EnableESU) -ne 'true') { $attention.Add('ESU_MISSING') }
    if ($scenario -eq 'PhysicalCoreLicense') {
      if ($cand.Count -eq 0) { $attention.Add('PCORE_NO_LICENSE_VISIBLE') }
      elseif ($plans -notcontains $licenseType) { $attention.Add('PCORE_PLAN_MISMATCH') }
    }
    if ($freeOnly) { $info.Add('FREE_EDITIONS_ONLY') }
    if ($scenario -eq 'DirectPAYG' -and ([string]$x.Consent) -ne 'true') { $info.Add('CONSENT_NOT_REPORTED') }

    [pscustomobject][ordered]@{
      Snapshot             = $SnapshotLabel
      CapturedAtUtc        = $CapturedAt
      HostId               = $hostId
      MachineName          = if ($m) { [string]$m.MachineName } else { '' }
      SubscriptionId       = $hostSub
      ResourceGroup        = $hostRg
      Scenario             = $scenario
      Check                = if ($attention.Count -gt 0) { 'ATTENTION' } else { 'OK' }
      Findings             = (@($attention) + @($info)) -join ';'
      LicenseType          = $licenseType
      UsePhysicalCoreLicense = if ($pcore) { 'true' } else { 'false' }
      PhysicalCoreLicensePlans = $plans -join ';'
      EnableESU            = if ($x) { [string]$x.EnableESU } else { '' }
      ArcStatus            = $arcStatus
      ExtensionState       = $extState
      ExtensionVersion     = if ($x) { [string]$x.ExtensionVersion } else { '' }
      Instances            = $g.Count
      TopEdition           = $topEdition
      Editions             = $editions -join ';'
      Versions             = $versions -join ';'
      CoreEstimateNotBilling = $cores
      LastInstanceInventory = $lastInv
    }
  }
}

function Invoke-SnapshotMain {
  if (-not (Get-Command Invoke-AzRestMethod -ErrorAction SilentlyContinue)) { throw 'Az.Accounts is required (Connect-AzAccount).' }
  if (-not (Get-AzContext)) { throw 'Not signed in. Run Connect-AzAccount first.' }
  $subs = @($Subscriptions)
  if (-not $subs) { $subs = @(Get-AzSubscription -WarningAction SilentlyContinue | Where-Object State -eq 'Enabled' | ForEach-Object Id) }
  if (-not $subs) { throw 'No subscriptions found.' }
  Write-Host "Subscriptions in scope: $($subs.Count)"

  $data = @{}
  foreach ($k in $script:Queries.Keys) {
    $result = Invoke-ArcGraphQuery -Query $script:Queries[$k] -Subs $subs
    if ($result.Truncated) { throw "Incomplete ARG result for $k. No snapshot was written." }
    $data[$k] = $result.Rows
    Write-Host ("  {0,-11} {1} rows" -f $k, $data[$k].Count)
  }

  $stamp = (Get-Date).ToUniversalTime()
  $records = @(New-HostRecord -Instances $data.Instances -Machines $data.Machines -Extensions $data.Extensions -Licenses $data.Licenses -SnapshotLabel $Label -CapturedAt $stamp.ToString('s'))
  $null = New-Item -ItemType Directory -Force -Path $OutDir
  $safe = ($Label -replace '[^A-Za-z0-9._-]', '_')
  $file = Join-Path $OutDir ("snapshot_{0}_{1}_{2}.csv" -f $safe, $stamp.ToString('yyyyMMdd_HHmmss_fffffff'), [guid]::NewGuid().ToString('N'))
  Export-PaygCsv -Path $file -Rows $records -Columns $script:PaygSnapshotColumns
  @{
    RequestedScopeSha256 = Get-PaygScopeHash -Subscriptions $subs
    SnapshotSha256 = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
  } | ConvertTo-Json | Set-Content -LiteralPath "$file.scope.json" -Encoding utf8NoBOM

  Write-Host "Snapshot: $file"
  Write-Host "Requested scope metadata: $file.scope.json"
  Write-Host "Hosts with SQL instances: $($records.Count)"
  $records | Group-Object Scenario | Sort-Object Name | ForEach-Object { Write-Host ("  {0,-20} {1}" -f $_.Name, $_.Count) }
  Write-Host "Check ATTENTION: $(@($records | Where-Object Check -eq 'ATTENTION').Count)  (cores are estimates, not billing)"
  $responding = @(@($data.Instances) + @($data.Machines) | ForEach-Object { ([string]$_.HostId -split '/')[2] } | Where-Object { $_ } | Sort-Object -Unique).Count
  Write-Host "Subscriptions with Arc data: $responding of $($subs.Count) in scope"
  if ($responding -lt $subs.Count) { Write-Warning 'Some subscriptions returned no Arc data: they may have none, or your token may not reach them (MFA or another tenant). Run Connect-AzAccount -TenantId <tenant> and use -Subscriptions to confirm coverage.' }
  $file
}

if ($MyInvocation.InvocationName -ne '.') { Invoke-SnapshotMain }
