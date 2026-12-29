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

$extensionParameters = ($items | Where-Object name -eq 'parameters-ext').content.parameters
$pt = ($items | Where-Object name -eq 'global-controls').content.parameters.Where({ $_.name -eq 'Language' })[0].value -eq 'PT'
$indices = (0..28) -join ','
# Three newer 9.9 installations, each excluded by a different machine filter.
$extensionSeed = @"
resources | take 1 | extend fixtureRows=dynamic([$indices]) | mv-expand n=fixtureRows to typeof(long) limit 29
| extend v=case(n<24,'1.2',n<26,'1.10','9.9')
| project id=strcat('fixture/host-',n,'/extensions/test'),location='fixture',properties=parse_json(strcat('{"publisher":"test","type":"test","enableAutomaticUpgrade":true,"typeHandlerVersion":"',v,'"}'))
"@
$machineSeed = @"
resources | take 1 | extend fixtureRows=dynamic([$indices]) | mv-expand n=fixtureRows to typeof(long) limit 29
| extend host=strcat('host-',n)
| project id=strcat('fixture/',host),name=host,resourceGroup='fixture',properties=parse_json(strcat('{"osType":"',iff(n==26,'linux','windows'),'","status":"',iff(n==27,'Expired','Connected'),'","agentUpgrade":{"enableAutomaticUpgrade":',iff(n==28,'false','true'),'}}'))
"@
function Get-ExtensionFixtureRows($Query, $Tokens, $ExtensionFixture = $extensionSeed) {
  $query = $Query.Replace("resources`n| where type =~ 'microsoft.hybridcompute/machines/extensions'", $ExtensionFixture).
    Replace("resources`n    | where type =~ 'microsoft.hybridcompute/machines'", $machineSeed)
  foreach ($key in $Tokens.Keys) { $query = $query.Replace("{$key}", $Tokens[$key]) }
  if ($query -match '\{[A-Za-z][A-Za-z0-9_]*\}') { throw "Unresolved extension fixture token $($Matches[0])" }
  $result = Invoke-ArcGraphQuery -Query $query -Subs $Subscription
  if ($result.Truncated) { throw 'Extension fixture returned incomplete rows.' }
  $result.Rows
}
$at = if ($pt) { 'No alvo ou acima' } else { 'At or above target' }
$below = if ($pt) { 'Abaixo do alvo' } else { 'Below target' }
$unknown = if ($pt) { 'Versão desconhecida' } else { 'Unknown version' }
$unlisted = if ($pt) { 'Não retornada pelo catálogo regional selecionado' } else { 'Not returned by selected regional catalog' }
$atCatalog = if ($pt) { 'Na referência do catálogo regional' } else { 'At regional catalog reference' }
$noCatalog = if ($pt) { 'Sem catálogo' } else { 'No catalog' }
$yesCatalog = if ($pt) { 'Sim' } else { 'Yes' }
$noMembership = if ($pt) { 'Não' } else { 'No' }
$distance = if ($pt) { 'VersõesPublicadasAtéAlvo' } else { 'PublishedVersionsToTarget' }
$fallbackTarget = if ($pt) { '→ 1.10 (maior instalada; catálogo não retornou versões)' } else { '→ 1.10 (highest installed; catalog returned no versions)' }
$totalLabel = if ($pt) { 'de 26 servidores · ' } else { 'of 26 servers · ' }
$selectedLabel = if ($pt) { 'Alvo: ' } else { 'Target: ' }
$fallbackLabel = if ($pt) { 'Referência: 1.10 (maior instalada)' } else { 'Reference: 1.10 (highest installed)' }
$catalogLabel = if ($pt) { 'Referência: 1.10 (catálogo regional)' } else { 'Reference: 1.10 (regional catalog)' }
$meetsTarget = if ($pt) { 'Atende ao alvo' } else { 'Meets target' }
$highestInstalled = if ($pt) { 'Na maior versão instalada no escopo; catálogo indisponível' } else { 'At highest installed version in scope; catalog unavailable' }
$autoUpgrade = if ($pt) { 'Atualização automática ativada; rollout não garantido' } else { 'Auto-upgrade enabled; rollout not guaranteed' }
$catalogOutlook = if ($pt) { 'Na referência do catálogo; suporte não avaliado' } else { 'At catalog reference; support not assessed' }
$extensionScope = @{
  ExtPublisher = 'test'; ExtType = 'test'; ExtLocation = 'fixture'
  OsFilter = "'windows'"; StatusFilter = "'Connected'"; AutoUpgradeFilter = "'Enabled'"
}
foreach ($test in @(
  @{ Name = 'latest-empty'; Catalog = ''; Selected = 'latest'; Target = $fallbackTarget; SummaryTarget = $fallbackLabel; Below = 24; At = 2; StatusA = $below; StatusB = $at; OutlookA = $autoUpgrade; OutlookB = $highestInstalled },
  @{ Name = 'selected-b-empty'; Catalog = ''; Selected = '1.10'; Target = '→ 1.10'; SummaryTarget = "${selectedLabel}1.10"; Below = 24; At = 2; StatusA = $below; StatusB = $at; OutlookA = $autoUpgrade; OutlookB = $meetsTarget },
  @{ Name = 'selected-a-empty'; Catalog = ''; Selected = '1.2'; Target = '→ 1.2'; SummaryTarget = "${selectedLabel}1.2"; Below = 0; At = 26; StatusA = $at; StatusB = $at; OutlookA = $meetsTarget; OutlookB = $meetsTarget },
  @{ Name = 'latest-populated'; Catalog = '1.3,1.10,1.10'; Selected = 'latest'; Target = '→ 1.10 (latest)'; SummaryTarget = $catalogLabel; Below = 24; At = 2; StatusA = $unlisted; StatusB = $atCatalog; OutlookA = $autoUpgrade; OutlookB = $catalogOutlook; DistA = 2; DistB = 0; MemberA = $noMembership; MemberB = $yesCatalog },
  @{ Name = 'selected-not-published'; Catalog = '1.2'; Selected = '1.10'; Target = '→ 1.10'; SummaryTarget = "${selectedLabel}1.10"; Below = 24; At = 2; StatusA = $below; StatusB = $at; OutlookA = $autoUpgrade; OutlookB = $meetsTarget; DistA = 0; DistB = 0; MemberA = $yesCatalog; MemberB = $noMembership }
)) {
  $tokens = $extensionScope + @{
    ExtAvailableJson = $test.Catalog; ExtTargetVersion = $test.Selected
    ExtCatalogMinimum = '-2'; ExtMinInstalledRank = '-'
  }
  foreach ($name in 'ExtLatestPublished', 'ExtLatestInstalled') {
    if ($name -eq 'ExtLatestInstalled' -and $tokens.ExtLatestPublished -ne '-') {
      $tokens[$name] = '-'
      continue
    }
    $parameterQuery = ($extensionParameters | Where-Object name -eq $name).query
    $reference = @(Get-ExtensionFixtureRows -Query $parameterQuery -Tokens $tokens)
    if ($reference.Count -ne 1) { throw "$($test.Name)/$name did not return one reference." }
    $tokens[$name] = $reference[0].value
  }
  $tiles = @(Get-ExtensionFixtureRows -Query (Get-Query 'ext-target-summary') -Tokens $tokens)
  if ($tiles.Count -ne 3 -or ($tiles.Metric -join '|') -cne "$below|$at|$unknown" -or
      ($tiles.Value -join ',') -cne "$($test.Below),$($test.At),0" -or
      $tiles[0].Subtitle -cne "$totalLabel$($test.SummaryTarget)" -or
      @($tiles | Select-Object -Skip 1 | Where-Object Subtitle).Count) {
    throw "$($test.Name) returned the wrong target tiles: $($tiles | ConvertTo-Json -Compress)"
  }
  $detail = @(Get-ExtensionFixtureRows -Query (Get-Query 'ext-detail') -Tokens $tokens)
  if ($detail.Count -ne 26 -or @($detail.Server | Sort-Object -Unique).Count -ne 26 -or
      @($detail | Where-Object InstalledVersion -eq '1.2').Count -ne 24) {
    throw "$($test.Name) expected exactly 26 filtered servers."
  }
  foreach ($row in $detail) {
    $suffix = if ($row.InstalledVersion -eq '1.2') { 'A' } elseif ($row.InstalledVersion -eq '1.10') { 'B' }
    else { throw "$($test.Name) included an unexpected version: $($row.InstalledVersion)" }
    $member = if ($test.Catalog) { $test["Member$suffix"] } else { $noCatalog }
    $distanceOk = if ($test.Catalog) { $row.$distance -ceq $test["Dist$suffix"] } else { $null -eq $row.$distance }
    if ($row.Target -cne $test.Target -or $row.VersionStatus -cne $test["Status$suffix"] -or $row.UpgradeOutlook -cne $test["Outlook$suffix"] -or
        $row.InCatalog -cne $member -or -not $distanceOk) {
      throw "$($test.Name) returned the wrong comparison: $($row | ConvertTo-Json -Compress)"
    }
  }
  $versions = @(Get-ExtensionFixtureRows -Query (Get-Query 'ext-available') -Tokens $tokens)
  $expectedVersions = if ($test.Name -eq 'latest-populated') { '1.10,1.3,1.2' } else { '1.10,1.2' }
  if (($versions.Version -join ',') -cne $expectedVersions -or
      ($versions[0].PSObject.Properties.Name -join ',') -cne 'Version,PublishedByAzure') {
    throw "$($test.Name) returned the wrong version choices."
  }
  Write-Host "PASS extension-target-$($test.Name) (26 servers, 3 tiles)"
  $script:caseCount++
  if ($test.Name -eq 'latest-empty') {
    $manualOutlook = if ($pt) { 'Upgrade manual ou ativar a atualização automática' } else { 'Manual upgrade or enable auto-upgrade' }
    $manualFixture = $extensionSeed.Replace('"enableAutomaticUpgrade":true', '"enableAutomaticUpgrade":false')
    $manual = @(Get-ExtensionFixtureRows -Query (Get-Query 'ext-detail') -Tokens $tokens -ExtensionFixture $manualFixture)
    if ($manual.Count -ne 26 -or
        @($manual | Where-Object { $_.VersionStatus -ceq $below -and $_.UpgradeOutlook -ceq $manualOutlook }).Count -ne 24 -or
        @($manual | Where-Object { $_.VersionStatus -ceq $at -and $_.UpgradeOutlook -ceq $highestInstalled }).Count -ne 2) {
      throw 'An empty catalog must keep manual upgrade guidance for servers below the highest installed version.'
    }
    Write-Host 'PASS extension-target-latest-empty-manual (24 below reference, 2 at reference)'
    $script:caseCount++
  }
}

$invalidFixture = $extensionSeed.Replace("case(n<24,'1.2',n<26,'1.10','9.9')", "iff(n<24,'','invalid')")
function Test-ExtensionCatalogMinimum([bool]$Portuguese) {
  $language = if ($Portuguese) { 'PT' } else { 'EN' }
  $catalog = '1.0,1.3,1.9,1.10,1.11,1.10'
  $scope = $extensionScope + @{ Language = $language; ExtAvailableJson = $catalog }
  $fixture = $extensionSeed.Replace("case(n<24,'1.2',n<26,'1.10','9.9')", "case(n==0,'invalid',n<24,'1.2',n<26,'1.10','1.0')").
    Replace('| project id=', "| project subscriptionId='fixture',id=")
  $invalidSelectorFixture = $invalidFixture.Replace('| project id=', "| project subscriptionId='fixture',id=")
  $selector = Get-Query -Name 'extensions'
  $selected = @(Get-ExtensionFixtureRows -Query $selector -Tokens $scope -ExtensionFixture $fixture)
  $selectedWithoutVersions = @(Get-ExtensionFixtureRows -Query $selector -Tokens $scope -ExtensionFixture $invalidSelectorFixture)
  if ($selected.Count -ne 1 -or $selectedWithoutVersions.Count -ne 1) {
    throw 'Expected one extension choice for each filtered fixture.'
  }
  $dropdown = ($extensionParameters | Where-Object name -eq 'ExtCatalogMinimum').query
  $options = @(Get-ExtensionFixtureRows -Query $dropdown -Tokens $scope)
  $automatic = @($options | Where-Object selected -eq $true)
  $manual = @($options | Where-Object label -ceq '1.10')
  $allLabel = if ($Portuguese) { 'Todas as versões' } else { 'All versions' }
  $all = @($options | Where-Object label -ceq $allLabel)
  if ($automatic.Count -ne 1 -or $manual.Count -ne 1 -or $all.Count -ne 1) {
    throw 'Expected a default, one numeric minimum and an all-versions option.'
  }
  foreach ($test in @(
    @{ Name = 'automatic'; Choice = $automatic[0].value; Expected = '1.11,1.10,1.9,1.3,1.2' },
    @{ Name = 'manual'; Choice = $manual[0].value; Expected = '1.11,1.10' },
    @{ Name = 'all'; Choice = $all[0].value; Expected = '1.11,1.10,1.9,1.3,1.2,1.0' },
    @{ Name = 'empty-catalog'; Choice = $automatic[0].value; Expected = '1.10,1.2' },
    @{ Name = 'no-valid-installation'; Choice = $automatic[0].value; Expected = '1.11,1.10,1.9,1.3,1.0' }
  )) {
    $tokens = $scope + @{
      ExtCatalogMinimum = $test.Choice; ExtMinInstalledRank = $selected[0].CatalogMinInstalledRank
    }
    $rowsFixture = $fixture
    if ($test.Name -eq 'empty-catalog') { $tokens.ExtAvailableJson = '' }
    if ($test.Name -eq 'no-valid-installation') {
      $tokens.ExtMinInstalledRank = $selectedWithoutVersions[0].CatalogMinInstalledRank
      $rowsFixture = $invalidSelectorFixture
    }
    $rows = @(Get-ExtensionFixtureRows -Query (Get-Query -Name 'ext-available') -Tokens $tokens -ExtensionFixture $rowsFixture)
    if (($rows.Version -join ',') -cne $test.Expected) {
      throw "Catalog minimum $($test.Name) returned [$($rows.Version -join ',')], expected [$($test.Expected)]."
    }
    Write-Host "PASS catalog minimum $($test.Name): $($rows.Version -join ',')"
    $script:caseCount++
  }
}

Test-ExtensionCatalogMinimum -Portuguese $pt
$invalidTokens = $extensionScope + @{ ExtAvailableJson = ''; ExtTargetVersion = 'latest'; ExtLatestPublished = '-' }
$installedQuery = ($extensionParameters | Where-Object name -eq 'ExtLatestInstalled').query
$installed = @(Get-ExtensionFixtureRows -Query $installedQuery -Tokens $invalidTokens -ExtensionFixture $invalidFixture)
if ($installed.Count -ne 1 -or $installed[0].value -cne '-') {
  throw 'Expected no reference from the installed-version parameter when all versions are missing or invalid.'
}
$invalidTokens.ExtLatestInstalled = $installed[0].value
$invalid = @(Get-ExtensionFixtureRows -Query (Get-Query 'ext-detail') -Tokens $invalidTokens -ExtensionFixture $invalidFixture)
$invalidStatus = if ($pt) { 'Desconhecida (versão instalada ausente ou inválida)' } else { 'Unknown (installed version missing or invalid)' }
$invalidOutlook = if ($pt) { 'Versão instalada desconhecida; investigar' } else { 'Unknown installed version; investigate' }
# ARG's arg_max can blank the source version text when every rank is null.
$wrongOutlookCount = @($invalid | Where-Object { $_.VersionStatus -cne $invalidStatus -or $_.UpgradeOutlook -cne $invalidOutlook }).Count
if ($invalid.Count -ne 26 -or @($invalid.Server | Sort-Object -Unique).Count -ne 26 -or $wrongOutlookCount) {
  throw "Expected 26 distinct rows with unknown installed versions. Got $($invalid.Count) rows and $wrongOutlookCount with wrong classification."
}
Write-Host 'PASS extension-target-latest-no-valid-version (24 missing, 2 invalid)'
$script:caseCount++

$emptyTokens = $tokens.Clone()
$emptyTokens.OsFilter = "'unsupported-fixture-os'"
$emptyTiles = @(Get-ExtensionFixtureRows -Query (Get-Query 'ext-target-summary') -Tokens $emptyTokens)
$emptySubtitle = if ($pt) { 'de 0 servidores · Alvo: 1.10' } else { 'of 0 servers · Target: 1.10' }
if ($emptyTiles.Count -ne 3 -or ($emptyTiles.Value -join ',') -cne '0,0,0' -or $emptyTiles[0].Subtitle -cne $emptySubtitle) {
  throw 'An empty extension scope must keep the selected target and report zero servers.'
}
Write-Host 'PASS extension-target-empty-scope (zero servers, 3 tiles)'
$script:caseCount++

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

function Test-LearnReleaseWindow([bool]$Portuguese) {
  $within = if ($Portuguese) { 'Nos últimos 12 meses' } else { 'Within last 12 months' }
  $outside = if ($Portuguese) { 'Fora dos últimos 12 meses' } else { 'Outside last 12 months' }
  $unknownDate = if ($Portuguese) { 'Data não confirmada' } else { 'Release date unconfirmed' }
  $boundary = if ($Portuguese) { 'Mês de corte: dia não informado' } else { 'Boundary month: day not reported' }
  $reportDay = '2026-12-29'
  $agentCases = @(
    @{ version = '1.60.100'; date = '2026-01'; today = $reportDay; expected = $within },
    @{ version = '1.59.100'; date = '2025-12'; today = $reportDay; expected = $boundary },
    @{ version = '1.59.100'; date = '2025-12'; today = '2026-12-01'; expected = $within },
    @{ version = '1.58.100'; date = '2025-11'; today = $reportDay; expected = $outside },
    @{ version = '1.999.100'; date = ''; today = $reportDay; expected = $unknownDate },
    @{ version = '1.60.invalid'; date = ''; today = $reportDay; expected = $unknownDate }
  )
  $sqlCases = @(
    @{ version = '1.1.3518.465'; date = '2026-08'; today = $reportDay; expected = $within },
    @{ version = '1.1.3238.350'; date = '2025-12'; today = $reportDay; expected = $boundary },
    @{ version = '1.1.3176.319'; date = '2025-09-15'; today = '2026-09-15'; expected = $within },
    @{ version = '1.1.3176.319'; date = '2025-09-15'; today = '2026-09-16'; expected = $outside },
    @{ version = '1.1.3599.487'; date = ''; today = $reportDay; expected = $unknownDate },
    @{ version = ''; date = ''; today = $reportDay; expected = $unknownDate }
  )
  foreach ($test in @(
    @{ Name = 'agent-release-window'; Cases = $agentCases },
    @{ Name = 'sql-release-window'; Cases = $sqlCases }
  )) {
    $itemQuery = Get-Query -Name $test.Name
    $fixtureQuery = @(
      Get-Source -Cases $test.Cases
      '| extend agentVersion=tostring(c.version),ver=tostring(c.version),ObservedAt=todatetime(c.today)'
      if ($test.Name -eq 'agent-release-window') {
        Get-Line -Query $itemQuery -Prefix '| extend AgentSeries='
      } else {
        Get-Line -Query $itemQuery -Prefix '| extend vp='
        Get-Line -Query $itemQuery -Prefix '| extend vr='
      }
      Get-Line -Query $itemQuery -Prefix '| extend ReleaseDate='
      (Get-Line -Query $itemQuery -Prefix '| extend releaseStart=').Replace('now()', 'ObservedAt')
      (Get-Line -Query $itemQuery -Prefix '| extend ReleaseWindow=').Replace('now()', 'ObservedAt')
      '| project Version=tostring(c.version),Date=ReleaseDate,Window=ReleaseWindow,Passed=ReleaseDate==tostring(c[''date'']) and ReleaseWindow==tostring(c.expected)'
    ) -join "`n"
    Invoke-Fixture -Name $test.Name -Query $fixtureQuery -ExpectedCount $test.Cases.Count
  }
}

Test-LearnReleaseWindow -Portuguese $pt
function Test-SqlReleaseDisplay {
  $query = Get-Query -Name 'sql-release-window'
  $scope = $extensionScope.Clone()
  $scope.ExtPublisher = 'Microsoft.AzureData'
  $scope.ExtType = 'WindowsAgent.SqlServer'
  $fixture = $extensionSeed.Replace('"publisher":"test","type":"test"', '"publisher":"Microsoft.AzureData","type":"WindowsAgent.SqlServer"').
    Replace("case(n<24,'1.2',n<26,'1.10','9.9')", "iff(n<24,'1.1.3176.319','1.1.3599.487')")
  $rows = @(Get-ExtensionFixtureRows -Query $query -Tokens $scope -ExtensionFixture $fixture)
  if ($rows.Count -ne 1 -or $rows[0].InstalledVersion -cne '1.1.3176.319' -or
      $rows[0].ReleaseMonth -cne '2025-09' -or $rows[0].Servers -ne 24) {
    throw 'Expected one documented SQL version with month precision and no undated versions.'
  }
  $noDates = @(Get-ExtensionFixtureRows -Query $query -Tokens $scope -ExtensionFixture ($fixture.Replace('1.1.3176.319', '1.1.3609.491')))
  if ($noDates.Count) { throw 'The SQL release view must have no rows when all release dates are unconfirmed.' }
  Write-Host 'PASS sql-release-display (documented month only; no rows when no dates are confirmed)'
  $script:caseCount += 2
}

Test-SqlReleaseDisplay
$otherExtension = @(Get-ExtensionFixtureRows -Query (Get-Query -Name 'sql-release-window') -Tokens $extensionScope)
if ($otherExtension.Count -ne 0) { throw 'The SQL release window must not classify another publisher or extension type.' }
Write-Host 'PASS sql-release-window-not-applied-to-other-extensions'
$script:caseCount++
Write-Host "All $script:caseCount anonymous semantic cases passed. This does not validate portal rendering or official support."
