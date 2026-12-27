#Requires -Version 7.0

<#
.SYNOPSIS
  Compares before/after PAYG snapshots offline and writes a local CSV.
  Compara snapshots antes e depois do PAYG e grava um CSV local, sem acessar o Azure.

.DESCRIPTION
  Works for any path to PAYG: direct PAYG or physical core license (unlimited virtualization).
  Output:
    - console summary: scenario transitions, hosts added or removed, hosts that changed, hosts still not PAYG, hosts with ATTENTION after
    - a CSV with one row per changed field (Change, HostId, MachineName, Field, Before, After)
  -PlannedHostsCsv (optional): a CSV with a column MachineName or HostId listing the hosts you meant to convert.
    CONVERTED means the after snapshot reports PAYG configuration and Check OK, with a matching active PAYG plan
    candidate for pCore. Other results: CONVERTED_WITH_ATTENTION, NOT_CONVERTED, NOT_FOUND_AFTER, AMBIGUOUS_AFTER.
    Use HostId instead of MachineName for duplicate names. This checks the after state, not when a change happened.
  Timing note: the ARG state can lag behind the change; run the AFTER snapshot after the change has propagated
  (how long it takes is not verified).
  Requested scopes must match when both snapshots have .scope.json metadata. With older snapshots,
  comparison continues with a warning. Matching scope does not establish that the same data was visible.
  Cores are estimates, not billing. This script does not prove billing, entitlement or compliance.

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
  ./Compare-ArcSqlPaygSnapshot.ps1 -Before .\arc-payg-snapshots\snapshot_Before_*.csv -After .\arc-payg-snapshots\snapshot_After_*.csv
  ./Compare-ArcSqlPaygSnapshot.ps1 -Before b.csv -After a.csv -PlannedHostsCsv planned.csv -OutDir .\out
#>
[CmdletBinding()]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Used inside Invoke-CompareMain via implicit script scope, not passed as a formal parameter -- a known PSScriptAnalyzer false positive for this pattern.')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Interactive CLI tool: Write-Host is used deliberately for status/progress output to the operator, never for a function''s return value.')]
param(
  [string]$Before,
  [string]$After,
  [string]$PlannedHostsCsv,
  [string]$OutDir = (Join-Path (Get-Location) 'arc-payg-snapshots')
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ArcSqlPaygSnapshotSupport.ps1')

$script:CompareFields = 'MachineName', 'Scenario', 'Check', 'Findings', 'LicenseType', 'UsePhysicalCoreLicense', 'PhysicalCoreLicensePlans', 'EnableESU', 'ArcStatus', 'ExtensionState', 'ExtensionVersion', 'Instances', 'TopEdition', 'Versions', 'CoreEstimateNotBilling'
$script:PaygScenarios = 'DirectPAYG', 'PhysicalCoreLicense'

function Get-PaygCsvHeader {
  param([string]$Path)
  $first = Get-Content -LiteralPath $Path -TotalCount 1 -Encoding utf8
  if (-not $first) { return }
  # A synthetic row lets the CSV parser expose the column names even when the file has no data rows.
  $headerRow = ConvertFrom-Csv -InputObject "$first`n__header__"
  $headerRow.PSObject.Properties.Name
}

function Import-PaygSnapshot {
  param([string]$Path, [string]$Label)
  $headers = @(Get-PaygCsvHeader -Path $Path)
  $missing = @(@('HostId', 'CapturedAtUtc') + $script:CompareFields | Where-Object { $_ -notin $headers })
  if ($missing.Count) { throw "$Label snapshot is missing required columns: $($missing -join ', ')." }
  $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
  $record = 0
  foreach ($row in (Import-Csv -LiteralPath $Path -Encoding utf8)) {
    $record++
    foreach ($column in 'HostId', 'Scenario', 'LicenseType', 'Check') {
      if ([string]::IsNullOrWhiteSpace($row.$column)) { throw "$Label snapshot record $record is missing $column." }
    }
    if (-not $seen.Add($row.HostId)) { throw "$Label snapshot record $record has a duplicate HostId." }
    $row
  }
}

function Get-PaygSnapshotScope {
  param([string]$Path)
  $metadataPath = "$Path.scope.json"
  if (-not (Test-Path -LiteralPath $metadataPath)) { return }
  $metadata = Get-Content -LiteralPath $metadataPath -Raw -Encoding utf8 | ConvertFrom-Json -AsHashtable
  if ($metadata -isnot [Collections.IDictionary] -or $metadata.RequestedScopeSha256 -isnot [string] -or
      $metadata.RequestedScopeSha256 -notmatch '^[0-9a-f]{64}$' -or
      $metadata.SnapshotSha256 -ne (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash) {
    throw "Invalid scope metadata or CSV hash mismatch: $metadataPath."
  }
  $metadata.RequestedScopeSha256
}

function Import-PaygPlannedHosts {
  param([string]$Path)
  $headers = @(Get-PaygCsvHeader -Path $Path)
  if ('HostId' -notin $headers -and 'MachineName' -notin $headers) {
    throw 'Planned hosts CSV needs a HostId or MachineName column.'
  }
  $planned = @(Import-Csv -LiteralPath $Path -Encoding utf8)
  if (-not $planned.Count) { throw 'Planned hosts CSV has no host records.' }
  for ($i = 0; $i -lt $planned.Count; $i++) {
    if ([string]::IsNullOrWhiteSpace($planned[$i].HostId)) {
      if ([string]::IsNullOrWhiteSpace($planned[$i].MachineName)) {
        throw "Planned hosts CSV record $($i + 1) needs a HostId or MachineName value."
      }
      if ('HostId' -in $headers) { $planned[$i].HostId = '' }
    }
  }
  $planned
}

function Compare-Snapshot {
  param($BeforeRows, $AfterRows)
  $b = @{}; foreach ($r in $BeforeRows) { $b[[string]$r.HostId] = $r }
  $a = @{}; foreach ($r in $AfterRows) { $a[[string]$r.HostId] = $r }
  foreach ($id in ($b.Keys + $a.Keys | Sort-Object -Unique)) {
    if (-not $a.ContainsKey($id)) {
      [pscustomobject]@{ Change = 'Removed'; HostId = $id; MachineName = [string]$b[$id].MachineName; Field = ''; Before = ''; After = '' }
    } elseif (-not $b.ContainsKey($id)) {
      [pscustomobject]@{ Change = 'Added'; HostId = $id; MachineName = [string]$a[$id].MachineName; Field = ''; Before = ''; After = '' }
    } else {
      foreach ($f in $script:CompareFields) {
        $x = [string]$b[$id].$f; $y = [string]$a[$id].$f
        if ($x -ne $y) {
          [pscustomobject]@{ Change = 'Changed'; HostId = $id; MachineName = [string]$a[$id].MachineName; Field = $f; Before = $x; After = $y }
        }
      }
    }
  }
}

function Get-PlannedVerdict {
  param($Planned, $AfterRows)
  $byId = @{}; $byName = @{}
  foreach ($r in $AfterRows) {
    $byId[[string]$r.HostId] = $r
    if ([string]$r.MachineName) {
      $name = [string]$r.MachineName
      if (-not $byName.ContainsKey($name)) { $byName[$name] = [Collections.Generic.List[object]]::new() }
      $byName[$name].Add($r)
    }
  }
  foreach ($p in $Planned) {
    $key = if ($p.PSObject.Properties['HostId'] -and [string]$p.HostId) { [string]$p.HostId } else { [string]$p.MachineName }
    $rows = @(if ($p.PSObject.Properties['HostId'] -and [string]$p.HostId) {
      if ($byId.ContainsKey($key)) { $byId[$key] }
    } else { $byName[$key] })
    $row = if ($rows.Count -eq 1 -and $rows[0]) { $rows[0] }
    $payg = $row.Scenario -in $script:PaygScenarios -and $row.LicenseType -eq 'PAYG'
    $verdict = if ($rows.Count -gt 1) { 'AMBIGUOUS_AFTER' }
    elseif (-not $row) { 'NOT_FOUND_AFTER' }
    elseif ($payg -and $row.Check -eq 'OK' -and
        ($row.Scenario -ne 'PhysicalCoreLicense' -or ($row.PhysicalCoreLicensePlans -split ';') -contains 'PAYG')) { 'CONVERTED' }
    elseif ($payg) { 'CONVERTED_WITH_ATTENTION' }
    else { 'NOT_CONVERTED' }
    [pscustomobject]@{ Planned = $key; Verdict = $verdict; ScenarioAfter = [string]$row.Scenario; LicenseTypeAfter = [string]$row.LicenseType; CheckAfter = [string]$row.Check; FindingsAfter = [string]$row.Findings }
  }
}

function Invoke-CompareMain {
  if (-not $Before -or -not $After) { throw 'Provide -Before and -After (CSV files from Export-ArcSqlPaygSnapshot.ps1).' }
  $bf = @(Resolve-Path $Before -ErrorAction Stop | Select-Object -Last 1)[0].Path
  $af = @(Resolve-Path $After -ErrorAction Stop | Select-Object -Last 1)[0].Path
  $beforeRows = @(Import-PaygSnapshot -Path $bf -Label 'Before')
  $afterRows = @(Import-PaygSnapshot -Path $af -Label 'After')
  $beforeScope = Get-PaygSnapshotScope -Path $bf
  $afterScope = Get-PaygSnapshotScope -Path $af
  if ($beforeScope -and $afterScope) {
    if ($beforeScope -ne $afterScope) { throw 'Requested subscription scopes differ between the before and after snapshots.' }
  } else {
    Write-Warning 'Requested subscription scopes could not be verified (missing .scope.json). Added/Removed means present in only one file; confirm that the captures used the same scope.'
  }
  $planned = if ($PlannedHostsCsv) { @(Import-PaygPlannedHosts -Path $PlannedHostsCsv) }

  $changes = @(Compare-Snapshot -BeforeRows $beforeRows -AfterRows $afterRows)
  Write-Host "Before: $bf  ($($beforeRows.Count) hosts) $(if ($beforeRows.Count) { "$($beforeRows[0].CapturedAtUtc) UTC" })"
  Write-Host "After:  $af  ($($afterRows.Count) hosts) $(if ($afterRows.Count) { "$($afterRows[0].CapturedAtUtc) UTC" })"

  Write-Host "`nScenario transitions (hosts present in both):"
  $bById = @{}; foreach ($r in $beforeRows) { $bById[[string]$r.HostId] = $r }
  $trans = foreach ($r in $afterRows) { $o = $bById[[string]$r.HostId]; if ($o) { "$($o.Scenario) -> $($r.Scenario)" } }
  $trans | Group-Object | Sort-Object Name | ForEach-Object { Write-Host ("  {0,-45} {1}" -f $_.Name, $_.Count) }

  $added = @($changes | Where-Object Change -eq 'Added').Count
  $removed = @($changes | Where-Object Change -eq 'Removed').Count
  $changedHosts = @($changes | Where-Object Change -eq 'Changed' | Select-Object -ExpandProperty HostId -Unique).Count
  Write-Host "`nHosts added: $added   removed: $removed   with changed fields: $changedHosts"

  $stillNot = @($afterRows | Where-Object Scenario -eq 'NotPAYG')
  $attention = @($afterRows | Where-Object Check -eq 'ATTENTION')
  Write-Host "After: NotPAYG hosts: $($stillNot.Count)   ATTENTION hosts: $($attention.Count)"
  $attention | Group-Object { $_.Findings -split ';' | Where-Object { $_ -in 'NO_MACHINE', 'ARC_NOT_CONNECTED', 'EXT_MISSING', 'EXT_NOT_SUCCEEDED', 'ESU_MISSING', 'PCORE_NO_LICENSE_VISIBLE', 'PCORE_PLAN_MISMATCH' } | Select-Object -First 1 } |
    Sort-Object Count -Descending | ForEach-Object { Write-Host ("  first finding {0,-26} {1}" -f $_.Name, $_.Count) }

  $null = New-Item -ItemType Directory -Force -Path $OutDir
  $stamp = '{0}_{1}' -f (Get-Date).ToUniversalTime().ToString('yyyyMMdd_HHmmss_fffffff'), [guid]::NewGuid().ToString('N')
  $out = Join-Path $OutDir "compare_$stamp.csv"
  Export-PaygCsv -Path $out -Rows $changes -Columns 'Change', 'HostId', 'MachineName', 'Field', 'Before', 'After'
  Write-Host "`nChanges CSV: $out"

  if ($PlannedHostsCsv) {
    $verdicts = @(Get-PlannedVerdict -Planned $planned -AfterRows $afterRows)
    $vout = Join-Path $OutDir "planned_$stamp.csv"
    Export-PaygCsv -Path $vout -Rows $verdicts -Columns 'Planned', 'Verdict', 'ScenarioAfter', 'LicenseTypeAfter', 'CheckAfter', 'FindingsAfter'
    Write-Host "`nPlanned hosts ($($verdicts.Count)):"
    $verdicts | Group-Object Verdict | Sort-Object Name | ForEach-Object { Write-Host ("  {0,-26} {1}" -f $_.Name, $_.Count) }
    Write-Host "Planned verdicts CSV: $vout"
  }
  Write-Host "`nCores are estimates, not billing. Confirm charges in Cost Management."
  $out
}

if ($MyInvocation.InvocationName -ne '.') { Invoke-CompareMain }
