#Requires -Version 7.5

<#
.SYNOPSIS
  Runs the two SQL workbooks' queries against fictitious resources in memory, without Azure access.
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
$agType = "$sqlType/availabilityGroups"

function Get-WorkbookItem($Items) {
  foreach ($item in $Items) {
    $item
    if ($item.type -eq 12) { Get-WorkbookItem $item.content.items }
  }
}

function Get-WorkbookQueryMap($Root, $Project, $Language) {
  $suffix = if ($Language -eq 'PT') { '-pt-br' } else { '' }
  $path = Join-Path $Root "workbooks\$Project-workbook$suffix.json"
  $workbook = Get-Content -LiteralPath $path -Raw -Encoding utf8 | ConvertFrom-Json -Depth 100
  $queries = @{}
  foreach ($item in Get-WorkbookItem $workbook.items) {
    if ($item.type -eq 3) { $queries[$item.name] = $item.content.query }
  }
  $queries
}

function New-Row {
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Returns an in-memory test fixture; no external state is changed.')]
  param($Name, $Type, $Properties, $Id = "$prefix/$Type/$Name")

  @{ name = $Name; id = $Id; type = $Type; subscriptionId = 'scope-a'
     resourceGroup = 'rg-fixture'; location = 'region-fixture'; properties = $Properties }
}

function New-Machine {
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Returns an in-memory test fixture; no external state is changed.')]
  param($Name, $Status = 'Connected')

  New-Row $Name $machineType @{
    status = $Status; osType = 'windows'; osVersion = '10.0'; agentVersion = '1.71.100'
    agentConfiguration = @{ configMode = 'full' }
    detectedProperties = @{ mssqldiscovered = 'true'; manufacturer = 'fixture'; model = 'fixture'; coreCount = 8; logicalCoreCount = 8; physicalSocketCount = 1 }
  }
}

function New-Sql {
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Returns an in-memory test fixture; no external state is changed.')]
  param($Name, $HostName, $License = 'Paid', $Service = '', $Role = 'None', $Cluster = @{}, $Upload = $null)

  New-Row $Name $sqlType @{
    containerResourceId = "$prefix/$machineType/$HostName"; edition = 'Standard'; version = 'SQL Server 2022'
    licenseType = $License; serviceType = $Service; alwaysOnRole = $Role; failoverCluster = $Cluster
    status = 'Connected'; provisioningState = 'Succeeded'
    lastInventoryUploadTime = $clock.AddDays(-7).ToString('o'); lastUsageUploadTime = $Upload
  }
}

function New-Extension {
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Returns an in-memory test fixture; no external state is changed.')]
  param($HostName, $License = 'Paid', $Version = '1.1.3518.465', $StatusMessage = '', $State = 'Succeeded')

  $name = 'sql-extension'
  New-Row $name $extensionType @{
    publisher = 'Microsoft.AzureData'; type = 'WindowsAgent.SqlServer'; provisioningState = $State
    settings = @{ LicenseType = $License }; typeHandlerVersion = $Version
    instanceView = @{ status = @{ message = $StatusMessage } }
  } "$prefix/$machineType/$HostName/extensions/$name"
}

function New-Ag {
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Returns an in-memory test fixture; no external state is changed.')]
  param($Group, $Parent, $Health, $State = 'Succeeded')

  New-Row $Group $agType @{
    availabilityGroupId = $Group; provisioningState = $State
    info = @{ primaryReplica = 'replica-a'; synchronizationHealthDescription = $Health }
  } "$prefix/$sqlType/$Parent/availabilityGroups/$Group"
}

function New-Change {
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Returns an in-memory test fixture; no external state is changed.')]
  param($Instance, $DaysAgo, $Previous, $Current, $ChangeType = 'Update')

  @{
    targetResourceId = "$prefix/$sqlType/$Instance"; targetResourceType = $sqlType; changeType = $ChangeType
    changeAttributes = @{ timestamp = $clock.AddDays(-$DaysAgo).ToString('o') }
    changes = @{ 'properties.licenseType' = @{ previousValue = $Previous; newValue = $Current } }
  }
}

function Invoke-Fixture($Name, $Query, $Resources, $Changes = @()) {
  if (-not $Query) { throw "$Name not found in $language" }
  $resourcesJson = ConvertTo-Json -InputObject @($Resources) -Compress -Depth 20
  $changesJson = ConvertTo-Json -InputObject @($Changes) -Compress -Depth 20
  $query = $Query.Replace('{Language}', $language).Replace('now()', $fixedNow)
  $query = [regex]::Replace($query, '\bago\((\d+[hd])\)', { param($m) "($fixedNow - $($m.Groups[1].Value))" })
  # KustoLoco 1.5.2 does not implement the case-insensitive inequality operator.
  $query = [regex]::Replace($query, "(\btostring\([^()]+\)|\b\w+)\s*!~\s*('[^']*')", 'not($1 =~ $2)')
  $query = $query.Replace('pack_array(HostLocation)', 'repeat(HostLocation,1)')
  # The local engine cannot combine arg_min with grouped aggregations. Only the unasserted representative fields differ.
  $query = $query.Replace('| summarize arg_min(id,name),', '| summarize id=take_any(id),name=take_any(name),')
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
let resourcechanges=print fixture=dynamic($changesJson) | mv-expand properties=fixture;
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

function Assert-RowSet($Name, $Rows, $Key, $Expected) {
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

$reconProject = 'arc-sql-resource-reconciliation'
$paygProject = 'arc-sql-payg-readiness'
foreach ($language in 'PT','EN') {
  $pt = $language -eq 'PT'
  $recon = Get-WorkbookQueryMap $RepositoryPath $reconProject $language
  $payg = Get-WorkbookQueryMap $RepositoryPath $paygProject $language
  $single = if ($pt) { 'FCI com um único nó declarado: sem nó parceiro no Arc' } else { 'FCI with a single declared node: no partner node in Arc' }
  $inactive = if ($pt) { 'Nenhuma projeção ativa observada' } else { 'No active projection observed' }
  $resources = @(
    foreach ($scenario in 'single','node-count','inactive','blank-license','ok') {
      $license = switch ($scenario) { 'node-count' { 'Paid' }; 'blank-license' { '' }; default { 'HADR' } }
      $declared = if ($scenario -eq 'single') { @('host-a') } else { @('host-a','host-b') }
      $cluster = @{ id = "fci-$scenario"; networkName = "fci-$scenario"; hostNames = @($declared) }
      New-Sql "$scenario-fci" 'host-a' $license 'Engine' 'FailoverClusterInstance' $cluster
      $nodeA = @{ id = "FCI-$scenario" }
      if ($scenario -eq 'ok') { $nodeA.hostNames = @('host-a') }
      New-Sql "$scenario-node-a" 'host-a' 'HADR' 'Engine' 'FailoverClusterNode' $nodeA
      if ($scenario -ne 'node-count') {
        $nodeBType = if ($scenario -eq 'ok') { 'LicenseOnly' } else { 'hadr' }
        New-Sql "$scenario-node-b" 'host-b' $nodeBType 'Engine' 'FailoverClusterNode' $cluster
      }
    }
  )
  Assert-RowSet 'fci-summary' @(Invoke-Fixture 'fci-summary' $recon['fci-summary'] $resources) 'clusterId' @{
    'fci-single' = @{ severity = 'Review'; nodeProjectionCount = 2; validationResult = { param($s) $s.Contains($single) -and $s.Contains($inactive) } }
    'fci-node-count' = @{ severity = 'Review'; nodeProjectionCount = 1; validationResult = $single }
    'fci-inactive' = @{ severity = 'Review'; nodeProjectionCount = 2; validationResult = { param($s) $s.StartsWith($inactive) } }
    'fci-blank-license' = @{ severity = 'Review'; activeProjectionCount = 0; validationResult = { param($s) $s.StartsWith($inactive) } }
  }

  $resources = @(
    New-Sql 'sql-fci' 'host-a' 'Paid' 'Engine' 'FailoverClusterNode' @{ id = 'fci-x'; networkName = 'fci-x-net' }
    New-Sql 'sql-fci-peer' 'host-c' 'HADR' 'Engine' 'FailoverClusterInstance' @{ id = 'fci-y'; networkName = 'fci-y-net' }
    New-Sql 'sql-engine' 'host-b'
    New-Ag 'ag-mixed' 'sql-fci' 'HEALTHY'
    New-Ag 'AG-MIXED' 'sql-engine' 'NOT_HEALTHY'
    New-Ag 'ag-fci' 'sql-fci' 'HEALTHY'
    New-Ag 'AG-FCI' 'sql-fci-peer' 'HEALTHY'
    New-Ag 'ag-unhealthy' 'sql-engine' 'NOT_HEALTHY'
    New-Ag 'ag-unhealthy' 'sql-missing' 'NOT_HEALTHY'
    New-Ag 'ag-ok' 'sql-engine' 'HEALTHY'
    New-Ag 'ag-failed' 'sql-engine' 'HEALTHY' 'Failed'
    New-Ag 'ag-unknown' 'sql-engine' ''
  )
  Assert-RowSet 'ag-on-fci' @(Invoke-Fixture 'ag-on-fci' $recon['ag-on-fci'] $resources) 'availabilityGroupId' @{
    'ag-mixed' = @{ severity = 'Review'; fciRole = 'FailoverClusterNode' }
    'ag-fci' = @{
      severity = 'Review'
      clusterId = 'fci-x, fci-y'
      networkName = 'fci-x-net, fci-y-net'
      fciRole = { param($s) $s.Contains('FailoverClusterInstance') -and $s.Contains('FailoverClusterNode') }
      instanceId = { param($s) @($s -split ', ' | Where-Object { $_ -match '/(sql-fci|sql-fci-peer)$' }).Count -eq 2 }
    }
  }
  Assert-RowSet 'ag-summary' @(Invoke-Fixture 'ag-summary' $recon['ag-summary'] $resources) 'availabilityGroupId' @{
    'ag-mixed' = @{ severity = 'Review'; projectionCount = 2; validationResult = $(if ($pt) { 'Saúde diferente entre projeções' } else { 'Health differs across projections' }) }
    'ag-unhealthy' = @{ severity = 'Warning'; projectionCount = 2; validationResult = $(if ($pt) { 'AG sem projeção saudável' } else { 'AG without a healthy projection' }) }
    'ag-failed' = @{ findingStatus = $(if ($pt) { 'Falha informada pela fonte' } else { 'Failure reported by source' }) }
    'ag-unknown' = @{ findingStatus = $(if ($pt) { 'Sem dado' } else { 'No data' }) }
  }

  $resources = @(New-Machine 'host-a'; New-Sql 'sql-found' 'host-a'; New-Sql 'sql-residual' 'host-missing')
  Assert-RowSet 'rel-instance-container' @(Invoke-Fixture 'rel-instance-container' $recon['rel-instance-container'] $resources) 'resourceName' @{
    'sql-residual' = @{ DaysSinceInventory = 7; sqlStatus = 'Connected' }
  }

  $resources = @(
    New-Sql 'sql-hadr' 'HOST-A' 'HADR'
    New-Sql 'sql-ssis' 'host-a' 'Paid' 'SSIS'
    New-Sql 'sql-ssrs' 'host-b' 'HADR' 'SSRS'
    New-Sql 'sql-ssas' 'host-b' 'Paid' 'SSAS'
    New-Sql 'sql-active' 'host-c' 'Paid' 'Engine'
    New-Sql 'sql-pbirs' 'host-c' 'Paid' 'PBIRS'
  )
  Assert-RowSet 'license-associated-hadr' @(Invoke-Fixture 'license-associated-hadr' $recon['license-associated-hadr'] $resources) 'hostName' @{
    'host-a' = @{ severity = 'Review'; hadrEngines = 1; associatedServices = { param($s) "$s" -match 'SSIS' } }
  }

  $changes = @(
    New-Change 'SQL-REGULAR' 4 'HADR' 'Paid'; New-Change 'sql-regular' 3 'Paid' 'HADR'
    New-Change 'sql-regular' 2 'HADR' 'PAYG'; New-Change 'sql-regular' 1 'PAYG' 'HADR'
    New-Change 'sql-regular' 15 'Paid' 'HADR'; New-Change 'sql-regular' 0.5 'Paid' 'PAYG'
    New-Change 'sql-regular' 0.5 'LicenseOnly' 'hadr'; New-Change 'sql-regular' 0.25 'HADR' 'Paid' 'Delete'
    New-Change 'sql-regular' 0.2 '' 'HADR'; New-Change 'sql-regular' 0.1 'HADR' ''
    New-Change 'sql-removed' 14 'Paid' 'HADR'; New-Change 'sql-removed' 2 'HADR' 'LicenseOnly'; New-Change 'sql-removed' 1 'PAYG' 'HADR'
  )
  Assert-RowSet 'license-type-transitions' @(Invoke-Fixture 'license-type-transitions' $recon['license-type-transitions'] @(New-Sql 'sql-regular' 'host-a' 'HADR') $changes) 'Instance' @{
    'sql-regular' = @{ Host = 'host-a'; CurrentLicenseType = 'HADR'; Changes = 5; ToActive = 2; ToHADR = 3; severity = 'Review'; FirstChange = $clock.AddDays(-4); LastChange = $clock.AddDays(-0.5) }
    'sql-removed' = @{ Host = ''; CurrentLicenseType = ''; Changes = 3; ToActive = 1; ToHADR = 2; severity = 'Info'; FirstChange = $clock.AddDays(-14) }
  }

  $healthy = "SQL Server Extension Agent: Healthy; timestampUTC : $($clock.AddDays(-3).ToString('yyyy/MM/dd')); "
  $resources = @(
    New-Extension 'host-ok' 'PAYG' '1.1.3518.465' ($healthy + "UPLOADSTATUS `t: ok ;")
    New-Extension 'host-proxy' 'PAYG' '1.1.3518.465' ($healthy + "detail : $('x' * 300); uploadStatus : BadRequest; uploadMessage : proxy unavailable;")
    New-Extension 'host-firewall' 'PAYG' '1.1.3518.465' ($healthy + "uploadStatus : 0`nother : test;")
    New-Extension 'host-401' 'PAYG' '1.1.3518.465' ($healthy + 'uploadStatus : 401;')
    New-Extension 'host-not-ok' 'PAYG' '1.1.3518.465' ($healthy + 'uploadStatus : OKPartial;')
    New-Extension 'host-failed' 'PAYG' '1.1.3518.465' '' 'Failed'
  )
  $undetermined = if ($pt) { 'Causa indeterminada' } else { 'Undetermined cause' }
  $noCause = { param($s) $s.StartsWith($undetermined) }
  Assert-RowSet 'conn-extension-health' @(Invoke-Fixture 'conn-extension-health' $recon['conn-extension-health'] $resources) 'parentResourceId' @{
    "$prefix/$machineType/host-proxy" = @{ uploadCause = 'Proxy'; statusSnippet = { param($s) $s.Length -eq 300 -and -not $s.Contains('proxy') } }
    "$prefix/$machineType/host-firewall" = @{ uploadCause = $(if ($pt) { 'Provável bloqueio de firewall' } else { 'Likely firewall block' }) }
    "$prefix/$machineType/host-401" = @{ uploadCause = $noCause }
    "$prefix/$machineType/host-not-ok" = @{ uploadCause = $noCause }
    "$prefix/$machineType/host-failed" = @{ findingStatus = $(if ($pt) { 'Falha informada pela fonte' } else { 'Failure reported by source' }) }
  }

  $resources = @(
    New-Machine 'host-late' 'Disconnected'; New-Extension 'host-late' 'PAYG'
    New-Sql 'sql-stale' 'host-late' 'PAYG' -Upload $clock.AddHours(-25).ToString('o')
    New-Sql 'sql-staler' 'host-late' 'PAYG' -Upload $clock.AddHours(-26).ToString('o')
    New-Machine 'host-missing'; New-Extension 'host-missing' 'PAYG'; New-Sql 'sql-missing' 'host-missing' 'PAYG'
    New-Extension 'host-on-time' 'PAYG'
    New-Sql 'sql-previous' 'host-on-time' 'PAYG' -Upload $clock.AddHours(-25).ToString('o')
    New-Sql 'sql-boundary' 'host-on-time' 'PAYG' -Upload $clock.AddHours(-24).ToString('o')
    New-Machine 'host-paid'; New-Extension 'host-paid' 'Paid'; New-Sql 'sql-paid' 'host-paid' 'Paid'
  )
  Assert-RowSet 'conn-payg-usage-upload' @(Invoke-Fixture 'conn-payg-usage-upload' $recon['conn-payg-usage-upload'] $resources) 'hostName' @{
    'host-late' = @{ usageUploadStatus = $(if ($pt) { 'Atrasado' } else { 'Overdue' }); ArcStatus = 'Disconnected'; LastUsageUpload = $clock.AddHours(-25) }
    'host-missing' = @{ usageUploadStatus = $(if ($pt) { 'Sem dado' } else { 'No data' }); ArcStatus = 'Connected' }
  }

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
  Assert-RowSet 'full_inventory' $inv 'MachineName' @{
    'host-active' = @{ EngineInstances = 2; ServiceInstances = 1; ActiveInstances = 2; HadrInstances = 1; CoreEstimateNotBilling = 8 }
    'host-passive' = @{ EngineInstances = 2; ServiceInstances = 1; ActiveInstances = 1; HadrInstances = 2; CoreEstimateNotBilling = 8 }
    'host-ssis' = @{ EngineInstances = 0; CoreEstimateNotBilling = 8; ValidationFlags = { param($s) $s.Contains($serviceSignal) } }
    $residualId = @{ DaysSinceInventory = 7; ValidationFlags = { param($s) $s.Contains($missingMachine) -and -not $s.Contains($serviceSignal) } }
  }
  foreach ($panel in 'review_table','firstwave_table') {
    $residual = @(Invoke-Fixture $panel $payg[$panel] $resources | Where-Object id -ceq $residualId)
    Assert-RowSet $panel $residual 'id' @{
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
    $baseline = Get-WorkbookQueryMap $BaselinePath $paygProject $language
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
  Assert-RowSet 'platform_support' @(Invoke-Fixture 'platform_support' $payg['platform_support'] $resources) 'MachineName' @{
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
