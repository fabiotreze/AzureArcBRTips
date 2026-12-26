#Requires -Version 7.0

<#
.SYNOPSIS
  Executes anonymous agent-workbook regression fixtures in Azure Resource Graph (read-only).
  Executa casos anonimos de regressao do workbook no Azure Resource Graph (somente leitura).
.DESCRIPTION
  Uses an existing Az.Accounts context; never starts interactive authentication.
  Usa contexto Az.Accounts existente; nunca inicia autenticacao interativa.
  Requires at least one resource in the selected subscription to seed fixtures.
  Requer pelo menos um recurso na assinatura selecionada para iniciar os casos.

.NOTES
  Personal and independent project without institutional endorsement by Microsoft.
  GitHub Copilot in VS Code assisted with authoring. Review results against official sources and keep environment data private.
  Projeto pessoal e independente, sem endosso institucional da Microsoft.
  O GitHub Copilot no VS Code auxiliou na autoria. Confira os resultados nas fontes oficiais e mantenha privados os dados do ambiente.

.LINK
  https://github.com/fabiotreze/AzureArcBRTips/blob/main/DISCLAIMER.md

.LINK
  https://github.com/fabiotreze/AzureArcBRTips/blob/main/SECURITY.md
#>
[CmdletBinding()]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Interactive CLI tool: Write-Host is used deliberately for status/progress output to the operator, never for a function''s return value.')]
param(
  [string]$WorkbookPath = (Join-Path $PSScriptRoot '..\workbooks\arc-agent-support-workbook.json'),
  [string]$Subscription
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ArcQuerySupport.ps1')
Import-Module Az.Accounts -ErrorAction Stop
if (-not $Subscription) { $Subscription = (Get-AzContext -ErrorAction Stop).Subscription.Id }
if (-not $Subscription) { throw 'An existing Azure context or -Subscription is required; no login is attempted.' }
$workbook = Get-Content -LiteralPath $WorkbookPath -Raw -Encoding utf8 | ConvertFrom-Json -Depth 100
function Get-WorkbookItem($Items) {
  foreach ($item in $Items) {
    $item
    if ($item.type -eq 12) { Get-WorkbookItem -Items $item.content.items }
  }
}
$items = @(Get-WorkbookItem -Items $workbook.items)
$script:caseCount = 0
function Get-Query([string]$Name) { ($items | Where-Object name -eq $Name).content.query }
function Get-Line([string]$Query, [string]$Prefix) {
  $lines = @($Query -split '\r?\n' | Where-Object { $_.StartsWith($Prefix) })
  if ($lines.Count -ne 1) { throw "Expected one query line: $Prefix; found $($lines.Count)" }
  $lines[0]
}
function Invoke-Fixture([string]$Name, [string]$Query, [int]$ExpectedCount) {
  $result = Invoke-ArcGraphQuery -Query $Query -Subs $Subscription
  if ($result.Truncated) { throw "$Name returned incomplete results." }
  $rows = $result.Rows
  $failed = @($rows | Where-Object { $_.Passed -ne $true })
  if ($rows.Count -ne $ExpectedCount -or $failed.Count) {
    throw "$Name failed: expected $ExpectedCount rows, got $($rows.Count); $($failed | ConvertTo-Json -Depth 20 -Compress)"
  }
  Write-Host "PASS $Name ($ExpectedCount cases)"
  $script:caseCount += $ExpectedCount
}
function Get-Source($Cases) {
  $json = ConvertTo-Json -InputObject @($Cases) -Depth 30 -Compress
  "resources | take 1 | project fixtures = dynamic($json) | mv-expand c = fixtures"
}

$base = Get-Query -Name 'inventory'
$cases = @(
  @{ agent = 1069; reference = 1069; expected = 'At reference' },
  @{ agent = 1070; reference = 1069; expected = 'Ahead of reference' },
  @{ agent = 1059; reference = 1070; expected = 'Within configured window' },
  @{ agent = 1058; reference = 1070; expected = 'Outside configured window' },
  @{ agent = $null; reference = 1070; expected = 'Unknown' },
  @{ agent = 1069; reference = $null; expected = 'Unknown' }
)
$query = @(
  Get-Source -Cases $cases
  '| project agentRank = toint(c.agent), latestRank = toint(c.reference), Expected = tostring(c.expected)'
  Get-Line -Query $base -Prefix '| extend versionsBehind ='
  Get-Line -Query $base -Prefix '| extend versionComparison ='
  '| project Expected, Actual = versionComparison, Passed = Expected == versionComparison'
) -join "`n"
Invoke-Fixture -Name 'version-comparison-boundaries' -Query ($query.Replace('{SupportWindow}', '12')) -ExpectedCount $cases.Count

$cases = @(
  @{ agent = 1060; expected = 'Below security floor' },
  @{ agent = 1061; expected = 'At or above configured floor' },
  @{ agent = 1062; expected = 'At or above configured floor' },
  @{ agent = $null; expected = 'Unknown' }
)
$query = @(
  Get-Source -Cases $cases
  '| project agentRank = toint(c.agent), Expected = tostring(c.expected)'
  Get-Line -Query $base -Prefix '| extend floorRank ='
  Get-Line -Query $base -Prefix '| extend securityFloor ='
  '| project Expected, Actual = securityFloor, Passed = Expected == securityFloor'
) -join "`n"
Invoke-Fixture -Name 'configured-floor-boundaries' -Query ($query.Replace('{SecurityFloorVersion}', '1.61')) -ExpectedCount $cases.Count

$cases = @(
  @{ Override = 1066; Auto = 1070; Expected = 1066 },
  @{ Override = 1071; Auto = 1070; Expected = 1071 },
  @{ Override = $null; Auto = 1070; Expected = 1070 },
  @{ Override = $null; Auto = -1; Expected = $null }
)
$query = @(
  Get-Source -Cases $cases
  '| project overrideRank = toint(c.Override), autoLatest = toint(c.Auto), Expected = toint(c.Expected)'
  Get-Line -Query $base -Prefix '| extend latestRank ='
  '| project Expected, Actual = latestRank, Passed = (isnull(Expected) and isnull(latestRank)) or Expected == latestRank'
) -join "`n"
Invoke-Fixture -Name 'manual-reference-priority' -Query $query -ExpectedCount $cases.Count

$cases = @(
  @{ agent = 1066; reference = 1070; enabled = 'Enabled'; status = 'Connected'; attempt = ''; expected = 'Below minimum (manual upgrade)' },
  @{ agent = 1067; reference = 1068; enabled = 'Enabled'; status = 'Connected'; attempt = ''; expected = 'On track' },
  @{ agent = 1069; reference = 1070; enabled = 'N/A'; status = 'Connected'; attempt = ''; expected = 'Unknown enablement' },
  @{ agent = 1069; reference = 1070; enabled = 'Disabled'; status = 'Connected'; attempt = ''; expected = 'Disabled (minimum met)' },
  @{ agent = 1069; reference = 1070; enabled = 'Enabled'; status = 'Disconnected'; attempt = ''; expected = 'Blocked (not connected)' },
  @{ agent = 1069; reference = 1070; enabled = 'Enabled'; status = 'Connected'; attempt = 'Failed'; expected = 'Failing' },
  @{ agent = 1068; reference = 1070; enabled = 'Enabled'; status = 'Connected'; attempt = ''; expected = 'Lagging' },
  @{ agent = 1069; reference = $null; enabled = 'Enabled'; status = 'Connected'; attempt = ''; expected = 'Unknown reference' },
  @{ agent = $null; reference = 1070; enabled = 'Disabled'; status = 'Connected'; attempt = ''; expected = 'Unknown' }
)
$query = @(
  Get-Source -Cases $cases
  '| project agentRank = toint(c.agent), latestRank = toint(c.reference), autoUpgradeLabel = tostring(c.enabled), status = tostring(c.status), lastAttemptStatus = tostring(c.attempt), Expected = tostring(c.expected)'
  '| extend minAutoRank = 1067'
  Get-Line -Query $base -Prefix '| extend versionsBehind ='
  Get-Line -Query $base -Prefix '| extend upgradeHealth ='
  '| project Expected, Actual = upgradeHealth, Passed = Expected == upgradeHealth'
) -join "`n"
Invoke-Fixture -Name 'automatic-upgrade-evidence' -Query ($query.Replace('{AutoUpgradeTolerance}', '1')) -ExpectedCount $cases.Count

$cases = @(
  @{ agent = 1069; reference = 1069; enabled = 'Enabled'; status = 'Connected'; attempt = '' },
  @{ agent = 1070; reference = 1069; enabled = 'Disabled'; status = 'Connected'; attempt = '' },
  @{ agent = 1057; reference = 1070; enabled = 'Enabled'; status = 'Expired'; attempt = 'Failed' }
)
foreach ($test in @(@{ Name = 'kpi-row0-tiles'; Count = 5 }, @{ Name = 'kpi-row1-tiles'; Count = 6 })) {
  $kpi = Get-Query -Name $test.Name
  $query = @(
    Get-Source -Cases $cases
    '| project agentRank = toint(c.agent), latestRank = toint(c.reference), autoUpgradeLabel = tostring(c.enabled), status = tostring(c.status), lastAttemptStatus = tostring(c.attempt)'
    '| extend minAutoRank = 1067, floorRank = 1061'
    Get-Line -Query $kpi -Prefix '| extend versionsBehind ='
    Get-Line -Query $kpi -Prefix '| extend versionComparison ='
    Get-Line -Query $kpi -Prefix '| extend upgradeHealth ='
    Get-Line -Query $kpi -Prefix '| extend securityFloor ='
    $kpi.Substring($kpi.IndexOf('| summarize Total ='))
    '| extend Expected = case(Order == 1, 3, Order in (2,6,7), 2, Order in (3,5,9), 0, 1)'
    '| project Order, Expected, Actual = Value, Passed = Expected == Value'
  ) -join "`n"
  $query = $query.Replace('{SupportWindow}', '12').Replace('{AutoUpgradeTolerance}', '1').Replace('{Language}', 'EN')
  Invoke-Fixture -Name "$($test.Name)-version-and-upgrade-counts" -Query $query -ExpectedCount $test.Count
}
$utc = [DateTime]::UtcNow
$today = $utc.ToString('yyyy/MM/dd', [Globalization.CultureInfo]::InvariantCulture)
$old = $utc.AddDays(-4).ToString('yyyy/MM/dd', [Globalization.CultureInfo]::InvariantCulture)
$sqlHealthy = "SQL Server Extension Agent: Healthy; uploadStatus : OK; timestampUTC : $today, 00:00:00"
$cases = @(
  @{ state = 'Succeeded'; message = '{"SystemErrors":[],"InstancesStatus":[{"Status":"Not Protected","Errors":["Worker failed"]}]}'; expected = 'Health warning' },
  @{ state = 'Succeeded'; message = 'prefix {"SystemErrors":[],"InstancesStatus":[{"Status":"Not Protected","Errors":["Worker failed"]}]} trailing text'; expected = 'Health warning' },
  @{ state = 'Succeeded'; message = '{"SystemErrors":["Error"],"InstancesStatus":[]}'; expected = 'Health warning' },
  @{ state = 'Succeeded'; message = '{"healthIssues":["Unhealthy"]}'; expected = 'Health warning' },
  @{ state = 'Failed'; message = 'Unable to run'; expected = 'Failure' },
  @{ state = 'Succeeded'; message = 'Non-JSON diagnostic'; expected = 'Diagnostic review' },
  @{ state = 'Succeeded'; message = '{"SystemErrors":['; expected = 'Diagnostic review' },
  @{ state = 'Succeeded'; message = '{"UnknownSchema":true}'; expected = 'Diagnostic review' },
  @{ state = 'Succeeded'; message = '{"SystemErrors":[],"InstancesStatus":[{"Status":"Protected","Errors":[]}]}'; expected = 'Not assessed' },
  @{ state = 'Succeeded'; message = ''; expected = 'Not assessed' },
  @{ state = 'Succeeded'; message = 'Extension Message: Successfully completed'; expected = 'Not assessed' },
  @{ type = 'WindowsAgent.SqlServer'; state = 'Succeeded'; message = $sqlHealthy; expected = 'Not assessed' },
  @{ type = 'LinuxAgent.SqlServer'; state = 'Succeeded'; message = $sqlHealthy.Replace('Healthy', 'Unhealthy'); expected = 'Health warning'; reason = 'Extension agent status: Unhealthy' },
  @{ type = 'WindowsAgent.SqlServer'; state = 'Succeeded'; message = $sqlHealthy.Replace($today, $old); expected = 'Health warning'; reason = 'Last upload:' },
  @{ type = 'LinuxAgent.SqlServer'; state = 'Succeeded'; message = 'SQL Server Extension Agent: Healthy; uploadStatus : OK'; expected = 'Health warning'; reason = 'no timestamp' },
  @{ type = 'WindowsAgent.SqlServer'; state = 'Succeeded'; message = $sqlHealthy + ' PurviewPlugin: {"status":"Failed"}'; expected = 'Diagnostic review'; reason = 'plugin reported' }
)
foreach ($name in 'ext-detail','ext-issues') {
  $extension = Get-Query -Name $name
  $start = $extension.IndexOf('| extend _jsonText =')
  $end = $extension.IndexOf('| extend Issue = replace_regex', $start)
  if ($start -lt 0 -or $end -lt 0) { throw "Diagnostic block not found: $name" }
  $query = @(
    Get-Source -Cases $cases
    '| project Extension = tostring(c.type), _state = tostring(c.state), _msg = tostring(c.message), Expected = tostring(c.expected), Reason = tostring(c.reason)'
    $extension.Substring($start, $end - $start)
    '| project Expected, Actual = IssueCategory, Passed = Expected == IssueCategory and (isempty(Reason) or Issue contains Reason)'
  ) -join "`n"
  Invoke-Fixture -Name "$name-functional-diagnostics" -Query $query -ExpectedCount $cases.Count
}

$cases = @(
  @{ ver = ''; expected = 'Unknown (installed version missing or invalid)' },
  @{ ver = 'invalid'; expected = 'Unknown (installed version missing or invalid)' },
  @{ ver = '1.0'; expected = 'Not returned by selected regional catalog' },
  @{ ver = '2.0'; expected = 'At regional catalog reference' },
  @{ ver = '3.0'; expected = 'Ahead of regional catalog' }
)
$detail = Get-Query -Name 'ext-detail'
$rank = (Get-Line -Query $detail -Prefix '| extend vr =').Split(', avail = ')[0]
$query = @(
  Get-Source -Cases $cases
  '| project ver = tostring(c.ver), Expected = tostring(c.expected)'
  $rank
  '| extend availCount = 1, availMax = long(2000000000000000), tr = long(2000000000000000), listed = 0'
  Get-Line -Query $detail -Prefix '| extend VersionStatus ='
  '| project Expected, Actual = VersionStatus, Passed = Expected == VersionStatus'
) -join "`n"
Invoke-Fixture -Name 'extension-catalog-uncertainty' -Query $query -ExpectedCount $cases.Count

$cases = @(@{ ver = '4.11' }, @{ ver = '1.5.87' })
$extension = Get-Query -Name 'extensions'
$query = @(
  Get-Source -Cases $cases
  '| project machineId = tostring(c.ver), ver = tostring(c.ver), Publisher = "test", ExtensionType = "test", location = "test", State = "Succeeded", au = false, subscriptionId = "00000000-0000-0000-0000-000000000000"'
  $extension.Substring($extension.IndexOf('| extend vr ='))
  "| project Passed = NewestInstalled == '4.11' and OldestInstalled == '1.5.87'"
) -join "`n"
Invoke-Fixture -Name 'reported-extension-version-format' -Query $query -ExpectedCount 1

$paths = Get-Query -Name 'upgrade-paths'
$cases = @(
  @{ comparison = 'Ahead of reference'; below = 0; offline = 0; failed = 0; unknown = 0; expected = 'Ahead of reference; do not downgrade' },
  @{ comparison = 'Within configured window'; below = 1; offline = 0; failed = 0; unknown = 0; expected = 'Manual upgrade needed for minimum; verify OS-compatible version' },
  @{ comparison = 'Within configured window'; below = 0; offline = 1; failed = 0; unknown = 0; expected = 'Verify Arc connection; review local upgrade separately' },
  @{ comparison = 'Within configured window'; below = 0; offline = 0; failed = 1; unknown = 0; expected = 'Investigate failed automatic upgrade' },
  @{ comparison = 'Within configured window'; below = 0; offline = 0; failed = 0; unknown = 1; expected = 'Verify automatic upgrade setting and prerequisites' },
  @{ comparison = 'Within configured window'; below = 0; offline = 0; failed = 0; unknown = 0; expected = 'Auto-upgrade enabled; verify prerequisites and monitor rollout' }
)
$query = @(
  Get-Source -Cases $cases
  '| project VersionComparison = tostring(c.comparison), BelowMinimum = toint(c.below), Offline = toint(c.offline), FailedAttempts = toint(c.failed), UnknownEnablement = toint(c.unknown), Expected = tostring(c.expected), Machines = 1, AutoUpgradeOn = 1, bf = 0'
  Get-Line -Query $paths -Prefix '| extend Action ='
  '| project Expected, Actual = Action, Passed = Expected == Action'
) -join "`n"
Invoke-Fixture -Name 'upgrade-path-blockers' -Query $query -ExpectedCount $cases.Count

$available = Get-Query -Name 'ext-available'
$extensionsSourcePattern = "resources`n| where type =~ 'microsoft.hybridcompute/machines/extensions'"
if (-not $available.Contains($extensionsSourcePattern)) { throw "Fixture substitution pattern not found in 'ext-available' (extensions source); update the pattern to match the current query text." }
$available = $available.Replace($extensionsSourcePattern, @"
resources | take 1
| project id = 'fixture/machine/extensions/test', location = 'test', properties = dynamic({"publisher":"test","type":"test","typeHandlerVersion":"1.2.3"})
"@)
$machinesJoinSourcePattern = "    resources`n    | where type =~ 'microsoft.hybridcompute/machines'"
if (-not $available.Contains($machinesJoinSourcePattern)) { throw "Fixture substitution pattern not found in 'ext-available' (machines join source); update the pattern to match the current query text." }
$available = $available.Replace($machinesJoinSourcePattern, @"
    resources | take 1
    | project id = 'fixture/machine', properties = dynamic({"osType":"windows","status":"Connected","agentUpgrade":{"enableAutomaticUpgrade":true}})
"@)
foreach ($test in @(
  @{ Name = 'matching-machine'; OS = 'windows'; State = 'Connected'; Auto = 'Enabled'; Expected = 1 },
  @{ Name = 'excluded-connection'; OS = 'All'; State = 'Expired'; Auto = 'All'; Expected = 0 },
  @{ Name = 'excluded-os'; OS = 'linux'; State = 'All'; Auto = 'All'; Expected = 0 },
  @{ Name = 'excluded-auto-upgrade'; OS = 'All'; State = 'All'; Auto = 'Disabled'; Expected = 0 },
  @{ Name = 'all-machines'; OS = 'All'; State = 'All'; Auto = 'All'; Expected = 1 }
)) {
  $query = $available.Replace('{ExtPublisher}', 'test').Replace('{ExtType}', 'test').Replace('{ExtLocation}', 'test').
    Replace('{ExtAvailable}', '1.2.3').Replace('{ExtAvailableJson}', '1.2.3').
    Replace('{OsFilter}', "'$($test.OS)'").Replace('{StatusFilter}', "'$($test.State)'").Replace('{AutoUpgradeFilter}', "'$($test.Auto)'")
  $query += "`n| summarize Total = sumif(Machines, Version startswith 'TOTAL ('), VersionCount = sumif(Machines, not(Version startswith 'TOTAL (')) | project Passed = Total == $($test.Expected) and VersionCount == $($test.Expected)"
  Invoke-Fixture -Name "extension-count-$($test.Name)" -Query $query -ExpectedCount 1
}

$linkedTags = @{ ConnectorType = 'ConfigurationManager'; OnPremisesConnectorResourceId = 'fixture/connector' }
$fixtures = @(
  @{ name = 'inventory-awaiting'; tags = $linkedTags; p = @{ osType = 'windows'; status = 'AwaitingConnection'; agentUpgrade = @{ enableAutomaticUpgrade = $false } } },
  @{ name = 'inventory-blank'; tags = $linkedTags; p = @{ osType = 'windows'; agentUpgrade = @{ enableAutomaticUpgrade = $false } } },
  @{ name = 'linked-with-agent'; tags = $linkedTags; p = @{ osType = 'windows'; status = 'Connected'; agentVersion = '1.71.0'; agentUpgrade = @{ enableAutomaticUpgrade = $true } } },
  @{ name = 'site-connector'; kind = 'ConfigManagerConnector'; tags = @{ ConnectorType = 'ConfigurationManager' }; p = @{ osType = 'windows'; status = 'Disconnected'; agentVersion = '1.71.0'; agentUpgrade = @{ enableAutomaticUpgrade = $true } } },
  @{ name = 'status-unreported'; p = @{ osType = 'windows'; agentVersion = '1.71.0'; agentUpgrade = @{ enableAutomaticUpgrade = $true } } }
)
$fixtureSource = (Get-Source -Cases $fixtures) + @'

| project id = strcat('fixture/', tostring(c.name)), name = tostring(c.name), properties = c.p, tags = c.tags, ['kind'] = tostring(c['kind']), subscriptionId = 'fixture', resourceGroup = 'fixture', location = 'fixture'
'@
$machineSource = [regex]::new("(?i)\Aresources\r?\n\| where type =~ 'microsoft\.hybridcompute/machines'")
$fixtureParameters = @{
  Language = 'EN'; FleetRef = 'windows|1071|1071|1071|1071|1071|1|,1071,'; IncludeFleetMax = 'No'
  AnyOsTarget = '1.71'; LatestOverride = ''; MinAutoUpgradeVersion = '1.67'; SupportWindow = '12'
  AutoUpgradeTolerance = '1'; SecurityFloorVersion = '1.61'
  OsFilter = "'All'"; StatusFilter = "'All'"; SupportFilter = "'All'"; AutoUpgradeFilter = "'All'"
}
foreach ($test in @(
  @{ Item = 'kpi-row0-tiles'; Name = 'inventory-only-excluded-from-agent-kpis'; Count = 1; Assertion = '| summarize Total = countif(Order == 1 and Value == 3), Connected = countif(Order == 6 and Value == 1), Offline = countif(Order == 13 and Value == 1) | project Passed = Total == 1 and Connected == 1 and Offline == 1' },
  @{ Item = 'kpi-banner'; Name = 'inventory-only-reported-separately-en'; Count = 1; Assertion = "| project Passed = Msg contains 'Disconnected or expired: 1' and Msg contains 'Other or unreported status: 1' and Msg contains 'Configuration Manager inventory only: 2'" },
  @{ Item = 'kpi-banner'; Name = 'inventory-only-reported-separately-pt'; Language = 'PT'; Count = 1; Assertion = "| project Passed = Msg contains 'Desconectados ou expirados: 1' and Msg contains 'Estado diferente ou não reportado: 1' and Msg contains 'Somente inventário do Configuration Manager: 2'" },
  @{ Item = 'inventory'; Name = 'inventory-only-retained-without-upgrade-verdict'; Count = 5; Assertion = @'
| project Server, Passed = case(Server startswith 'inventory-', AutoUpgrade == 'N/A' and UpgradeHealth == 'Inventory only' and VersionSource == 'Not reported' and Latest == '-' and ConnectionStatus == iff(Server == 'inventory-awaiting', 'AwaitingConnection', 'Not reported'), Server == 'linked-with-agent', AutoUpgrade == 'Enabled' and ConnectionStatus == 'Connected' and VersionSource == 'Azure Resource Graph', Server == 'site-connector', ConnectionStatus == 'Disconnected' and VersionSource == 'Azure Resource Graph', Server == 'status-unreported', ConnectionStatus == 'Not reported' and VersionSource == 'Azure Resource Graph', false)
'@ }
)) {
  $sourceQuery = Get-Query -Name $test.Item
  if (-not $machineSource.IsMatch($sourceQuery)) { throw "Fixture substitution pattern not found in '$($test.Item)' query; update `$machineSource` to match the current workbook text." }
  $query = $machineSource.Replace($sourceQuery, $fixtureSource, 1)
  foreach ($parameter in $fixtureParameters.Keys) {
    $value = if ($parameter -eq 'Language' -and $test.Language) { $test.Language } else { $fixtureParameters[$parameter] }
    $query = $query.Replace("{$parameter}", $value)
  }
  if ($query -match '\{[A-Za-z][A-Za-z0-9_]*\}') { throw "Unresolved parameter in $($test.Item) fixture: $($Matches[0])" }
  Invoke-Fixture -Name $test.Name -Query ($query + "`n" + $test.Assertion) -ExpectedCount $test.Count
}
Write-Host "All $script:caseCount anonymous semantic cases passed. This does not validate portal rendering or official support."
