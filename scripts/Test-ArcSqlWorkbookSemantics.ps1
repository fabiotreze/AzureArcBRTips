#Requires -Version 7.5

<#
.SYNOPSIS
  Runs the SQL PAYG workbook queries against fictitious resources in memory, without Azure access.
.PARAMETER KqlModulePath
  Path to a local pskql.dll from KustoLoco 1.5.2.
.PARAMETER BaselinePath
  Optional folder containing the prior workbook JSONs under workbooks, for a PAYG 2.11.5 comparison.
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory)][string]$KqlModulePath,
  [string]$RepositoryPath = (Join-Path $PSScriptRoot '..'),
  [string]$BaselinePath
)

$ErrorActionPreference = 'Stop'
Import-Module (Resolve-Path -LiteralPath $KqlModulePath)
[pscustomobject]@{ seed = 1 } | Edit-Kql 'project seed' | Out-Null
$context = [KustoLoco.Core.KustoQueryContext]::new()
$clock = [datetime]::new(2026, 12, 28, 12, 0, 0, [DateTimeKind]::Utc)
$fixedNow = "datetime($($clock.ToString('s')))"
$prefix = '/subscriptions/scope-a/resourceGroups/rg-fixture/providers'
$machineType = 'Microsoft.HybridCompute/machines'
$extensionType = "$machineType/extensions"
$sqlType = 'Microsoft.AzureArcData/sqlServerInstances'

function Get-Items($Items) {
  foreach ($item in $Items) {
    $item
    if ($item.type -eq 12) { Get-Items $item.content.items }
  }
}

function Get-Queries($Root, $Project, $Language) {
  $suffix = if ($Language -eq 'PT') { '-pt-br' } else { '' }
  $path = Join-Path $Root "workbooks\$Project-workbook$suffix.json"
  $workbook = Get-Content -LiteralPath $path -Raw -Encoding utf8 | ConvertFrom-Json -Depth 100
  $queries = @{}
  foreach ($item in Get-Items $workbook.items) {
    if ($item.type -eq 3) { $queries[$item.name] = $item.content.query }
  }
  $queries
}

function New-Row($Name, $Type, $Properties, $Id = "$prefix/$Type/$Name") {
  @{ name = $Name; id = $Id; type = $Type; subscriptionId = 'scope-a'
     resourceGroup = 'rg-fixture'; location = 'region-fixture'; properties = $Properties }
}

function New-Machine($Name, $Status = 'Connected') {
  New-Row $Name $machineType @{
    status = $Status; osType = 'windows'; osVersion = '10.0'; agentVersion = '1.71.100'
    agentConfiguration = @{ configMode = 'full' }
    detectedProperties = @{ mssqldiscovered = 'true'; manufacturer = 'fixture'; model = 'fixture'; coreCount = 8; logicalCoreCount = 8; physicalSocketCount = 1 }
  }
}

function New-Sql($Name, $HostName, $License = 'Paid', $Service = '', $Role = 'None', $Cluster = @{}, $Upload = $null) {
  New-Row $Name $sqlType @{
    containerResourceId = "$prefix/$machineType/$HostName"; edition = 'Standard'; version = 'SQL Server 2022'
    licenseType = $License; serviceType = $Service; alwaysOnRole = $Role; failoverCluster = $Cluster
    status = 'Connected'; provisioningState = 'Succeeded'
    lastInventoryUploadTime = $clock.AddDays(-7).ToString('o'); lastUsageUploadTime = $Upload
  }
}

function New-Extension($HostName, $License = 'Paid', $Version = '1.1.3518.465', $StatusMessage = '', $State = 'Succeeded') {
  $name = 'sql-extension'
  New-Row $name $extensionType @{
    publisher = 'Microsoft.AzureData'; type = 'WindowsAgent.SqlServer'; provisioningState = $State
    settings = @{ LicenseType = $License }; typeHandlerVersion = $Version
    instanceView = @{ status = @{ message = $StatusMessage } }
  } "$prefix/$machineType/$HostName/extensions/$name"
}

function Invoke-Fixture($Name, $Query, $Resources) {
  if (-not $Query) { throw "$Name not found in $language" }
  $resourcesJson = ConvertTo-Json -InputObject @($Resources) -Compress -Depth 20
  $query = $Query.Replace('{Language}', $language).Replace('now()', $fixedNow)
  $query = [regex]::Replace($query, '\bago\((\d+[hd])\)', { param($m) "($fixedNow - $($m.Groups[1].Value))" })
  # KustoLoco 1.5.2 does not implement the case-insensitive inequality operator.
  $query = [regex]::Replace($query, "(\btostring\([^()]+\)|\b\w+)\s*!~\s*('[^']*')", 'not($1 =~ $2)')
  $query = $query.Replace('pack_array(HostLocation)', 'repeat(HostLocation,1)')
  # The local engine only supports literal property-bag keys. Expand the published lookups into equivalent cases.
  $query = [regex]::Replace($query, '(?m)^(\| extend (?:Ext)?Released = )todatetime\(dynamic\((\{[^\r\n]+\})\)\[(.+)\]\)$', {
    param($match)
    $selector = $match.Groups[3].Value
    $catalog = $match.Groups[2].Value | ConvertFrom-Json -AsHashtable
    $pairs = foreach ($entry in $catalog.GetEnumerator()) {
      $date = if ($null -eq $entry.Value) { 'null' } else { $entry.Value }
      "($selector)=='$($entry.Key)',datetime($date)"
    }
    $match.Groups[1].Value + 'case(' + ($pairs -join ',') + ',datetime(null))'
  })
  $result = $context.RunQuery(@"
let Resources=print fixture=dynamic($resourcesJson) | mv-expand r=fixture
| project id=tostring(r.id),name=tostring(r.name),type=tostring(r.type),resourceGroup=tostring(r.resourceGroup),subscriptionId=tostring(r.subscriptionId),location=tostring(r.location),properties=r.properties,tags=dynamic({});
let resources=Resources;
$query
"@).GetAwaiter().GetResult()
  if ($result.Error) { throw "$language/${Name}: $(($result.Error -split '\r?\n' | Select-Object -First 3) -join ' ')" }
  $result.ToDataTable().Rows
}

function Invoke-SummaryFixture($Query, $Resources) {
  $presentation = [regex]::Match($Query, '(?ms)^\| extend Items = pack_array\(\r?\n(?<metrics>.*?)\)\r?\n\| project Items\r?$')
  if (-not $presentation.Success) { throw "$language/Summary metric presentation not found" }
  # The local engine has no pack_array; project the same metric expressions and unpack the single row.
  $fields = @($presentation.Groups['metrics'].Value -split '\r?\n' | Where-Object { $_.Trim() })
  $projection = for ($i = 0; $i -lt $fields.Count; $i++) { "m$i=$($fields[$i].Trim().TrimEnd(','))" }
  $rows = @(Invoke-Fixture 'summary_metrics' ($Query.Substring(0, $presentation.Index) + '| project ' + ($projection -join ',')) $Resources)
  if ($rows.Count -ne 1) { throw "$language/Summary expected one totals row" }
  foreach ($metric in $rows[0].ItemArray) { $metric.ToJsonString() | ConvertFrom-Json }
}

function Assert-Rows($Name, $Rows, $Key, $Expected) {
  if ($Rows.Count -ne $Expected.Count) {
    throw "$language/$Name expected $($Expected.Count) rows, got $($Rows.Count): $($Rows.$Key -join ', ')"
  }
  $seen = @{}
  foreach ($row in $Rows) {
    $identity = $row[$Key]
    if (-not $Expected.ContainsKey($identity) -or $seen.ContainsKey($identity)) { throw "$language/$Name returned unexpected or repeated row $identity" }
    $seen[$identity] = $true
    foreach ($column in $Expected[$identity].Keys) {
      $want = $Expected[$identity][$column]
      $actual = $row[$column]
      $ok = if ($want -is [scriptblock]) { & $want $actual } else { $actual -ceq $want }
      if (-not $ok) { throw "$language/$Name/$identity/$column expected '$want', got '$actual'" }
    }
  }
  Write-Output "PASS $language/$Name ($($Rows.Count) rows)"
}

$paygProject = 'arc-sql-payg-readiness'
foreach ($language in 'PT','EN') {
  $pt = $language -eq 'PT'
  $payg = Get-Queries $RepositoryPath $paygProject $language
  $resources = @(
    foreach ($scenario in 'active','passive') {
      $hostName = "host-$scenario"
      $license = if ($scenario -eq 'active') { 'Paid' } else { 'HADR' }
      New-Machine $hostName; New-Extension $hostName
      New-Sql "$scenario-a-node" $hostName 'HADR' 'Engine' 'FailoverClusterNode' @{ networkName = 'fci-a' }
      New-Sql "$scenario-b-node" $hostName $license 'Engine' 'FailoverClusterNode' @{ networkName = 'fci-b' }
      New-Sql "$scenario-b-summary" $hostName $license 'Engine' 'FailoverClusterInstance' @{ networkName = 'FCI-b' }
      New-Sql "$scenario-ssis" $hostName 'Paid' 'SSIS'
    }
    New-Machine 'host-ssis'; New-Extension 'host-ssis'; New-Sql 'sql-services' 'host-ssis' 'Paid' 'SSIS'
    New-Sql 'sql-residual' 'host-residual' 'Paid' 'SSIS'
  )
  $serviceSignal = if ($pt) { 'Somente serviços associados (sem Database Engine): licença exigida' } else { 'Associated services only (no Database Engine): license required' }
  $missingMachine = if ($pt) { 'Sem máquina Arc' } else { 'No Arc machine' }
  $inv = @(Invoke-Fixture 'full_inventory' $payg['full_inventory'] $resources)
  $residualId = "$prefix/$machineType/host-residual".ToLowerInvariant()
  Assert-Rows 'full_inventory' $inv 'MachineName' @{
    'host-active' = @{ EngineInstances = 2; ServiceInstances = 1; ActiveInstances = 2; HadrInstances = 1; CoreEstimateNotBilling = 8 }
    'host-passive' = @{ EngineInstances = 2; ServiceInstances = 1; ActiveInstances = 1; HadrInstances = 2; CoreEstimateNotBilling = 8 }
    'host-ssis' = @{ EngineInstances = 0; CoreEstimateNotBilling = 8; ValidationFlags = { param($s) $s.Contains($serviceSignal) } }
    $residualId = @{ DaysSinceInventory = 7; ValidationFlags = { param($s) $s.Contains($missingMachine) -and -not $s.Contains($serviceSignal) } }
  }
  foreach ($panel in 'review_table','firstwave_table') {
    $residual = @(Invoke-Fixture $panel $payg[$panel] $resources | Where-Object id -ceq $residualId)
    Assert-Rows $panel $residual 'id' @{
      $residualId = @{
        ReviewReasons = { param($s) $s.Contains($missingMachine) -and -not $s.Contains($serviceSignal) }
        ValidationFlags = { param($s) $s.Contains($missingMachine) -and -not $s.Contains($serviceSignal) }
      }
    }
  }
  $summary = @(Invoke-SummaryFixture $payg['summary_metrics'] $resources)
  $coreTotal = $summary | Where-Object Metric -match '^(Core estimate - all hosts|Núcleos estimados - todos)'
  if ($coreTotal.Value -ne 24) { throw "$language/Summary expected 24 cores across the synthetic hosts." }
  Write-Output "PASS $language/summary_metrics (24 estimated cores)"
  if ($BaselinePath) {
    $baseline = Get-Queries $BaselinePath $paygProject $language
    $before = @(Invoke-SummaryFixture $baseline['summary_metrics'] $resources)
    $metricValue = { $_.Metric.Replace('excluídos', 'excluidos').Replace('extensão sem Succeeded', 'extensao sem Succeeded') + '=' + $_.Value }
    if ((($summary | ForEach-Object $metricValue) -join "`n") -cne (($before | ForEach-Object $metricValue) -join "`n")) {
      throw "$language/Summary values changed from the 2.11.5 baseline."
    }
    $oldInventory = @(Invoke-Fixture 'full_inventory baseline' $baseline['full_inventory'] $resources)
    $oldCores = @{}; foreach ($row in $oldInventory) { $oldCores[$row.id] = $row.CoreEstimateNotBilling }
    foreach ($row in $inv) {
      if (-not $oldCores.ContainsKey($row.id) -or $row.CoreEstimateNotBilling -ne $oldCores[$row.id]) {
        throw "$language/CoreEstimate changed for a synthetic host."
      }
    }
    if ($oldInventory.Count -ne $inv.Count) { throw "$language/Inventory host count changed." }
    Write-Output "PASS $language/2.11.5 baseline (all $($summary.Count) Summary metrics and per-host Inventory cores)"
  }

  $resources = @(
    foreach ($case in @{ latest = '1.1.3518.465'; 'undated-a' = '1.1.3579.481'; 'undated-b' = '1.1.3609.491'; unmapped = '1.1.9999.999'; 'no-version' = ''; old = '1.1.3021.274'; boundary = '1.1.3238.350'; missing = ''; other = '1.1.3609.491'; 'no-version-other' = '' }.GetEnumerator()) {
      $machine = New-Machine "host-$($case.Key)"
      if ($case.Key -in 'other','no-version-other') { $machine.properties.agentConfiguration.configMode = 'monitor' }
      $machine
      New-Sql "sql-$($case.Key)" $machine.name
      if ($case.Key -ne 'missing') { New-Extension $machine.name 'Paid' $case.Value }
    }
  )
  $undated = if ($pt) { 'Data de lançamento não confirmada: confira nas notas de versão' } else { 'Release date not confirmed: check the release notes' }
  $noVersion = if ($pt) { 'Versão da extensão não reportada' } else { 'Extension version not reported' }
  $ageFinding = { param($s) $s -match 'Revisar idade da versão da extensão SQL|Review SQL extension release age' }
  $modeFinding = { param($s) $s -match 'Agente Arc fora do modo full|Arc agent not in full mode' -and -not (& $ageFinding $s) }
  Assert-Rows 'platform_support' @(Invoke-Fixture 'platform_support' $payg['platform_support'] $resources) 'MachineName' @{
    'host-old' = @{ Findings = $ageFinding; ExtensionVersionStatus = '' }
    'host-boundary' = @{ Findings = $ageFinding; ExtensionVersionStatus = '' }
    'host-missing' = @{ Findings = { param($s) $s -match 'Extensão SQL ausente|SQL extension missing' } }
    'host-other' = @{ Findings = $modeFinding; ExtensionVersionStatus = $undated; ExtensionReleased = '' }
    'host-no-version-other' = @{ Findings = $modeFinding; ExtensionVersionStatus = $noVersion }
  }
  $counts = @(Invoke-Fixture 'platform_support_version_counts' $payg['platform_support_version_counts'] $resources)
  if ($counts.Count -ne 1 -or $counts[0].UnconfirmedReleaseHosts -ne 4 -or $counts[0].UnreportedVersionHosts -ne 2) {
    throw "$language expected 4 hosts with unconfirmed release dates and 2 with no extension version."
  }
  Write-Output "PASS $language/platform_support_version_counts (4 unconfirmed, 2 unreported)"
}
