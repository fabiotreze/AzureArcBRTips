#Requires -Version 7.0
<#
.SYNOPSIS
  Offline package checks for the Azure Security Posture and Exposure project (no Azure, no network, no Pester).
  Verificacoes offline do pacote Postura de seguranca e exposicao (sem Azure, sem rede, sem Pester).
.DESCRIPTION
  Finds the newest versioned compact workbooks by file name and checks: each language template embeds its
  workbook unchanged and stays below 2,000,000 bytes; no UTF-8 BOM; one version in the file names, both guide
  headers, the CHANGELOG top heading, the template contentVersion and the in-workbook version; the SHA-256 of
  each compact workbook is in the exporter allowlist; the Deploy to Azure buttons point to the template of the
  guide language; query structure and scope agree across languages, and baseline/source states have regressions.
  Console output uses ASCII markers only.
.EXAMPLE
  pwsh -NoProfile -File .\scripts\Test-PosturePackage.Tests.ps1
#>
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Console test runner: Write-Host is used deliberately for PASS/FAIL status lines, never for a function''s return value.')]
param()
$ErrorActionPreference = 'Stop'

$script:pass = 0; $script:fail = 0
function Assert-True([bool]$Condition, [string]$Name, [string]$Detail = '') {
  if ($Condition) { $script:pass++; Write-Host "PASS $Name" }
  else { $script:fail++; Write-Host ("FAIL $Name" + $(if ($Detail) { " : $Detail" } else { '' })) }
}

$root = Split-Path -Parent $PSScriptRoot
$project = 'azure-security-posture-and-exposure'
$projectDir = Join-Path $root "workbooks/$project"
$guides = [ordered]@{ 'en-us' = 'README.md'; 'pt-br' = 'README.pt-BR.md' }
$rawBase = 'https://raw.githubusercontent.com/fabiotreze/AzureArcBRTips/main/'
$utf8 = [Text.UTF8Encoding]::new($false, $true)

# Normalize documentation only; workbook and embedded bytes must match exactly as the exporter sees them.
function Get-LfText([string]$Path) { [IO.File]::ReadAllText($Path, $utf8).Replace("`r`n", "`n") }
function Get-Sha256Hex([byte[]]$Bytes) { [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($Bytes)).ToLowerInvariant() }
function Test-Bom([string]$Path) {
  $b = [IO.File]::ReadAllBytes($Path)
  $b.Length -ge 3 -and $b[0] -eq 239 -and $b[1] -eq 187 -and $b[2] -eq 191
}
function Get-WorkbookItem($Items) {
  foreach ($item in $Items) {
    $item
    if ($item['type'] -eq 12 -and $item['content']) { Get-WorkbookItem -Items $item['content']['items'] }
  }
}
function Get-WorkbookQuerySignature($Items, [string]$Parent = '') {
  foreach ($item in $Items) {
    $name = "$Parent/$($item['name'])"
    $c = $item['content']
    if (-not $c) { continue }
    if ($c['query'] -or $item['type'] -eq 10) { New-WorkbookQuerySignature -Name $name -Content $c -Item $item }
    foreach ($p in $c['parameters']) {
      if ($p['query']) { New-WorkbookQuerySignature -Name "$name/$($p['name'])" -Content $p -Item $item }
    }
    if ($item['type'] -eq 12) { Get-WorkbookQuerySignature -Items $c['items'] -Parent $name }
  }
}
function New-WorkbookQuerySignature {
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Pure text transform that returns a masked signature string -- changes nothing external.')]
  param([string]$Name, $Content, $Item)
  # Mask localized quoted text and comments, but leave verbatim strings (e.g. regexes) intact.
  $quoted = @'
@(?:'(?:''|[^'])*'|"(?:""|[^"])*")|'(?:''|\\.|[^'\\])*'|"(?:""|\\.|[^"\\])*"|//[^\r\n]*
'@
  $query = [regex]::Replace([string]$Content['query'], $quoted, { param($m)
    if ($m.Value.StartsWith('//')) { return '' }
    if ($m.Value.StartsWith('@')) { return $m.Value }
    return '<literal>'
  })
  $scope = @('queryType','resourceType','crossComponentResources','timeContextFromParameter','timeContext',
    'url','path','httpMethod','body','resourceIds','resourceParameter','metricScope','metrics' |
    ForEach-Object { [ordered]@{ field = $_; value = $Content[$_] } }) | ConvertTo-Json -Compress -Depth 20
  $gates = @($Item['conditionalVisibility']) + @($Item['conditionalVisibilities'])
  $conditions = @(foreach ($gate in $gates) {
    if (-not $gate) { continue }
    $value = $gate['value']
    if ($gate['parameterName'] -ceq 'Sel_privsub' -and $value -cin @('Management group or root', 'Management group ou raiz')) { $value = '<group-or-root>' }
    [ordered]@{ parameter = $gate['parameterName']; comparison = $gate['comparison']; value = $value }
  }) | ConvertTo-Json -Compress -Depth 10
  [pscustomobject]@{ Name = $Name; Signature = ($query -replace '\s+', ' ').Trim() + "`n" + $scope + "`n" + $conditions }
}
function Get-FixtureBaseline([datetime]$Now, [timespan]$Period, [datetime[]]$Events) {
  $end = $Now - $Period; $start = $end.AddDays(-30)
  $historical = @($Events | Where-Object { $_ -ge $start -and $_ -lt $end } | Sort-Object)
  $days = @($historical | ForEach-Object { [math]::Floor(($_ - $start).TotalDays) } | Sort-Object -Unique).Count
  $startsAtBeginning = ($historical.Count -gt 0 -and $historical[0] -lt $start.AddDays(1))
  @{ Days = $days; Sufficient = ($days -ge 27 -and $startsAtBeginning) }
}
function Get-NewestVersioned([string]$Dir, [string]$Pattern) {
  @(Get-ChildItem -LiteralPath $Dir -File | ForEach-Object {
      if ($_.Name -match $Pattern) { [pscustomobject]@{ Version = [version]$Matches[1]; Name = $_.Name; Path = $_.FullName } }
    } | Sort-Object Version -Descending)
}

$wbPattern = '^azure-security-posture-and-exposure-workbook-v(\d+\.\d+\.\d+)-compact-(?:en-us|pt-br)\.json$'
$workbooks = @(Get-NewestVersioned -Dir (Join-Path $root 'workbooks') -Pattern $wbPattern)
if ($workbooks.Count -eq 0) { Write-Host 'FAIL no versioned Posture compact workbook found in workbooks/'; Write-Host '0 passed, 1 failed.'; exit 1 }
$version = $workbooks[0].Version.ToString()
Write-Host "Posture version from file names: $version"

$deployments = @(Get-NewestVersioned -Dir (Join-Path $root 'templates') -Pattern '^azure-security-posture-and-exposure-v(\d+\.\d+\.\d+)-(?:en-us|pt-br)-azuredeploy\.json$')
$exporters = @(Get-NewestVersioned -Dir (Join-Path $root 'scripts') -Pattern '^Export-AzureWorkbookData-v(\d+\.\d+\.\d+)\.ps1$')
$older = @(($workbooks + $deployments + $exporters) | Where-Object { $_.Version.ToString() -ne $version } | ForEach-Object Name)
Assert-True -Condition ($older.Count -eq 0) -Name 'only the current Posture release is shipped' -Detail ($older -join ', ')

$exporter = $exporters | Select-Object -First 1
Assert-True -Condition ($null -ne $exporter) -Name 'exporter script found in scripts/'
$exporterText = if ($exporter) { [IO.File]::ReadAllText($exporter.Path, $utf8) } else { '' }
if ($exporter) {
  Assert-True -Condition ($exporter.Version.ToString() -eq $version) -Name "exporter file version is $version" -Detail $exporter.Name
  $release = [regex]::Match($exporterText, '\[string\]\$Release\s*=\s*''([0-9.]+)''')
  Assert-True -Condition ($release.Success -and $release.Groups[1].Value -eq $version) -Name "exporter -Release defaults to $version" -Detail $release.Groups[1].Value
}
$allowlist = @{}
foreach ($m in [regex]::Matches($exporterText, '(?m)^\s*''(azure-security-posture-and-exposure-workbook-v[0-9.]+-compact-(?:en-us|pt-br)\.json)''\s*=\s*@\(([^)]*)\)')) {
  $allowlist[$m.Groups[1].Value] = @([regex]::Matches($m.Groups[2].Value, '[0-9a-f]{64}') | ForEach-Object Value)
}

$changelogPath = Join-Path $projectDir 'CHANGELOG.md'
$topHeading = @(Get-Content -LiteralPath $changelogPath -Encoding utf8 | Where-Object { $_ -like '## *' }) | Select-Object -First 1
$heading = [regex]::Match([string]$topHeading, '^## (\d+\.\d+\.\d+) \u2014 \d{4}-\d{2}-\d{2}\s*$')
Assert-True -Condition ($heading.Success -and $heading.Groups[1].Value -eq $version) -Name "CHANGELOG top heading is '## $version - <yyyy-mm-dd>' (em dash)" -Detail ([string]$topHeading)

$bomFiles = @($changelogPath)
if ($exporter) { $bomFiles += $exporter.Path }
$querySignatures = @{}

foreach ($language in $guides.Keys) {
  $wbName = "azure-security-posture-and-exposure-workbook-v$version-compact-$language.json"
  $tplName = "azure-security-posture-and-exposure-v$version-$language-azuredeploy.json"
  $wbPath = Join-Path $root "workbooks/$wbName"
  $tplPath = Join-Path $root "templates/$tplName"
  $guidePath = Join-Path $projectDir $guides[$language]
  $haveWb = Test-Path -LiteralPath $wbPath
  $haveTpl = Test-Path -LiteralPath $tplPath
  Assert-True -Condition $haveWb -Name "compact workbook exists: $wbName"
  Assert-True -Condition $haveTpl -Name "template exists: $tplName"
  $bomFiles += @($wbPath, $tplPath, $guidePath) | Where-Object { Test-Path -LiteralPath $_ }
  if (-not ($haveWb -and $haveTpl)) { continue }

  $wbBytes = [IO.File]::ReadAllBytes($wbPath)
  $wbText = $utf8.GetString($wbBytes)
  $tplText = [IO.File]::ReadAllText($tplPath, $utf8)
  $template = $tplText | ConvertFrom-Json -AsHashtable -Depth 200
  $resource = @($template['resources'] | Where-Object { [string]$_['type'] -ieq 'microsoft.insights/workbooks' }) | Select-Object -First 1
  $serialized = if ($resource) { [string]$resource['properties']['serializedData'] } else { $null }
  Assert-True -Condition ($null -ne $serialized -and $serialized -ceq $wbText) -Name "$language template serializedData equals the compact workbook byte for byte"

  $tplBytes = [Text.Encoding]::UTF8.GetByteCount($tplText)
  Assert-True -Condition ($tplBytes -lt 2000000) -Name "$language template is below 2,000,000 bytes" -Detail "$tplBytes bytes"

  Assert-True -Condition ([string]$template['contentVersion'] -ceq "$version.0") -Name "$language template contentVersion is $version.0" -Detail ([string]$template['contentVersion'])

  $workbook = $wbText | ConvertFrom-Json -AsHashtable -Depth 200
  $parameters = @(Get-WorkbookItem -Items $workbook['items'] | Where-Object { $_['type'] -eq 9 } | ForEach-Object { $_['content']['parameters'] })
  $badge = @($parameters | Where-Object { $_['name'] -ceq 'VersaoWorkbook' }) | Select-Object -First 1
  $history = @($parameters | Where-Object { $_['name'] -ceq 'ChangeLog' }) | Select-Object -First 1
  Assert-True -Condition ($badge -and [string]$badge['value'] -ceq $version) -Name "$language in-workbook version (VersaoWorkbook) is $version" -Detail $(if ($badge) { [string]$badge['value'] })
  Assert-True -Condition ($history -and [string]$history['value'] -match "^VERS(?:ION|\u00c3O) $([regex]::Escape($version))\b") -Name "$language in-workbook history (ChangeLog) starts with VERSION/VERSAO $version"
  Assert-True -Condition ([regex]::Matches([string]$history['value'], '(?m)^VERS(?:ION|\u00c3O) \d+\.\d+\.\d+').Count -eq 5) -Name "$language workbook history includes five releases"

  $items = @(Get-WorkbookItem -Items $workbook['items'])
  $querySignatures[$language] = @(Get-WorkbookQuerySignature -Items $workbook['items'])
  $evidenceNames = @('dados_configuracao', 'dados_rede', 'dados_defender', 'dados_planos', 'dados_rbac', 'dados_policy', 'dados_isencoes', 'dados_advisor', 'dados_guardrails')
  $withoutId = @(foreach ($name in $evidenceNames) {
    $item = $items | Where-Object { $_['name'] -ceq $name } | Select-Object -First 1
    if (-not $item -or $item['content']['query'] -cnotmatch '\|\s*project\s+[^|]+\bSubscriptionId=tostring\(subscriptionId\)') { $name }
  })
  Assert-True -Condition ($withoutId.Count -eq 0) -Name "$language all nine Plan evidence queries expose SubscriptionId" -Detail ($withoutId -join ', ')
  $byName = @{}; foreach ($item in $items) { if ($item['name']) { $byName[$item['name']] = $item['content'] } }
  if ($language -ceq 'en-us') {
    $blockingCopy = 'Observed Deny/DenyAction (counted together) does not prove blocking: check the Blocking column in the "Azure Policy: compliance by assignment" panel below'
    Assert-True -Condition ($byName['pol2']['query'].Contains(", '$blockingCopy') | project")) `
      -Name 'policy summary directs readers to the Blocking column below for observed Deny and DenyAction'
  }
  $dayNote = $items | Where-Object { $_['name'] -ceq 'sel_int4_dia' } | Select-Object -First 1
  $dayGates = @((@($dayNote['conditionalVisibility']) + @($dayNote['conditionalVisibilities'])) | Where-Object { $_ })
  $excludedDays = @(foreach ($gate in $dayGates) {
    if ($gate['parameterName'] -ceq 'SelDiaMud' -and $gate['comparison'] -ceq 'isNotEqualTo') { [string]$gate['value'] }
  })
  $itemNames = @($items | ForEach-Object { $_['name'] })
  $dayNoteIndex = [array]::IndexOf($itemNames, 'sel_int4_dia')
  Assert-True -Condition ($dayNote['content']['json'].Contains('{SelDiaMud}') -and
    $dayNoteIndex -gt [array]::IndexOf($itemNames, 'int4_tot') -and $dayNoteIndex -gt [array]::IndexOf($itemNames, 'int4') -and
    $dayGates.Count -eq 2 -and $excludedDays -ccontains '' -and $excludedDays -ccontains '*' -and
    $byName['int4_tot']['title'] -cnotlike '*{SelDiaMud}*' -and $byName['int4']['title'] -cnotlike '*{SelDiaMud}*') `
    -Name "$language change panels show the selected day below the grids and hide it for empty or all days"
  Assert-True -Condition ($byName['mcsb1']['query'] -cmatch '\bby Padrao, Familia\b' -and
    $byName['mcsb2']['query'] -cmatch '\bby Benchmark=Padrao, Controle=') -Name "$language MCSB results do not combine different standards"
  Assert-True -Condition ($byName['rs_lg']['query'] -cmatch 'countif\(isnull\(d\)\)' -and
    $byName['exr']['query'] -cmatch 'tostring\(WSKnown\)' -and
    $byName['m2_7_wscfg']['query'] -cmatch "Ing =~ 'Enabled' or Qry =~ 'Enabled'") -Name "$language retention rollups distinguish unknown settings and either public endpoint differs from the ideal"
  Assert-True -Condition ($byName['app_secret']['query'] -cmatch 'by AADTenantId, Id, ObjetoId=' -and
    $byName['app_secret']['query'] -cmatch '\bEventos=count\(\)' -and
    $byName['soc_rep']['query'] -cmatch 'by TenantId, AlertName, Identificacao, HostId, SystemAlertId' -and
    $byName['soc_rep']['query'] -cmatch '\bAlertasDistintos=count\(\)') -Name "$language audit and repeated alert counts deduplicate native activity IDs"
  Assert-True -Condition ($byName['dados_defender']['query'] -cmatch '\|\s*project\s+IdItem,\s*AssessmentKey,' -and $byName['d5']['query'] -cmatch '\bAlertId=tostring\(id\)' -and $byName['apid']['query'] -cmatch '\bAttackPathId=tostring\(id\)') -Name "$language detail grids project native evidence keys"
  $queryPanels = @($items | Where-Object { $_['type'] -eq 3 -and $_['content']['queryType'] -in @(0, 1) })
  $extended = @($queryPanels | Where-Object { $_['content']['query'] -cmatch '\bproperties\.extended\b' })
  Assert-True -Condition ($extended.Count -gt 0 -and @($extended | Where-Object {
    $_['content']['title'] -cnotmatch 'Preview \((?:checked on|verificado em) \d{4}-\d{2}-\d{2}\)'
  }).Count -eq 0) -Name "$language Resource Graph extended-property panels label their preview dependency"
  $withoutOpen = @($queryPanels | Where-Object { $_['content']['showAnalytics'] -ne $true } | ForEach-Object { $_['name'] })
  Assert-True -Condition ($queryPanels.Count -gt 0 -and $withoutOpen.Count -eq 0) -Name "$language all Logs/ARG panels enable the native query action" -Detail ($withoutOpen -join ', ')
  # mv-apply is valid KQL for Log Analytics/Sentinel/ADX but is NOT in Azure Resource Graph's
  # supported tabular-operator list (https://learn.microsoft.com/azure/governance/resource-graph/concepts/query-language);
  # an ARG panel using it fails outright. Use mv-expand (+ summarize to re-aggregate) instead.
  $argPanels = @($queryPanels | Where-Object { $_['content']['queryType'] -eq 1 })
  $argPanelsWithMvApply = @($argPanels | Where-Object { $_['content']['query'] -cmatch '\bmv-apply\b' } | ForEach-Object { $_['name'] })
  Assert-True -Condition ($argPanels.Count -gt 0 -and $argPanelsWithMvApply.Count -eq 0) -Name "$language no Resource Graph (queryType 1) panel uses the unsupported mv-apply operator" -Detail ($argPanelsWithMvApply -join ', ')
  $parentLabel = if ($language -ceq 'en-us') { 'Parent processes' } else { 'Processos pai' }
  $encLabels = @($byName['exe_enc']['gridSettings']['labelSettings'] | Where-Object { $_['columnId'] -ceq 'Pais' })
  Assert-True -Condition ($encLabels.Count -eq 1 -and $encLabels[0]['label'] -ceq $parentLabel) -Name "$language encoded PowerShell panel labels parent processes, not geography"
  $shellQuery = $byName['exe_shell']['query']
  Assert-True -Condition ($shellQuery -cmatch 'let fimBase = agora - janela;\s*let inicioBase = fimBase - base;' -and
    $shellQuery -cmatch 'TimeGenerated >= inicioBase and TimeGenerated < fimBase' -and
    $shellQuery -cmatch 'Intervalo24h=bin_at\(TimeGenerated, 1d, inicioBase\)\s*\|\s*summarize [^\r\n]*DiasComProcessos=count\(\)' -and
    $shellQuery -cmatch 'Execucoes=countif\(TimeGenerated >= fimBase\), EventosBase=countif\(TimeGenerated < fimBase\)' -and
    $shellQuery -cmatch 'Primeiro=minif\(TimeGenerated, TimeGenerated >= fimBase\), Ultimo=maxif\(TimeGenerated, TimeGenerated >= fimBase\), Contas=make_set_if\(Conta, TimeGenerated >= fimBase, 5\)' -and
    $shellQuery -cmatch '(?m)^\| where Execucoes > 0\r?\n\| extend VistoAntes=EventosBase > 0$' -and
    $shellQuery -cmatch 'DiasComProcessos = coalesce\(DiasComProcessos, 0\)' -and
    $shellQuery -cmatch 'BaseSuficiente = DiasComProcessos > 0 and PrimeiroProcesso < inicioBase \+ 1d and DiasComProcessos >= diasBase \* 0\.9' -and
    $shellQuery -cmatch 'Historico = case\(coalesce\(VistoAntes, false\), [^,]+, not\(BaseSuficiente\),') -Name "$language shell classification uses exact aligned buckets, not localized labels or future events"
  $overviewQuery = $byName['visao_kpi_trafego']['query']
  Assert-True -Condition ($overviewQuery -cmatch 'distinct DeviceId;' -and
    $overviewQuery -cmatch 'summarize Sucesso=countif\(ActionType == ''ConnectionSuccess''\) by DeviceId' -and
    $overviewQuery -cmatch 'ServidoresObservados=count\(\), ComSaida=countif\(Sucesso > 0\), SemSucesso=countif\(Sucesso == 0\)' -and
    $overviewQuery -cnotmatch 'join|dcount|make_set') -Name "$language traffic KPI counts observed devices without unused per-device details"
  $mitreQuery = $byName['m8_2_mitre_rec']['query']
  Assert-True -Condition ($mitreQuery -cmatch "where tostring\(properties.metadata.severity\) =~ 'High' \| extend Recomendacao" -and
    $mitreQuery -cmatch "where tostring\(properties.metadata.severity\) =~ 'Medium' \| extend Recomendacao" -and
    $mitreQuery -cmatch "where tostring\(properties.metadata.severity\) !~ 'High' and tostring\(properties.metadata.severity\) !~ 'Medium' \| extend Recomendacao" -and
    $mitreQuery -cmatch '\| take 600' -and $mitreQuery -cmatch '\| take 250' -and $mitreQuery -cmatch '\| take 150') -Name "$language MITRE severity filtering precedes aggregation and retains branch limits"
  Assert-True -Condition ($byName['soc_rep']['query'] -cmatch 'arg_max\(TimeGenerated, Entities, AlertName, AlertSeverity, Status\) by TenantId, SystemAlertId' -and
    $byName['exe_enc']['query'] -cmatch 'order by Execucoes desc, Servidor asc, DeviceId asc') -Name "$language repeated alerts retain required fields and encoded PowerShell uses stable tie-breakers"
  $requiredTables = @{ wid1 = 'AADRiskyServicePrincipals'; wid2 = 'AADServicePrincipalRiskEvents'; ado1 = 'AzureDevOpsAuditing'; dv3 = 'AADServicePrincipalSignInLogs'; app_secret = 'AuditLogs' }
  foreach ($name in $requiredTables.Keys) {
    $source = $requiredTables[$name]
    Assert-True -Condition ($byName[$name]['query'] -cmatch "^$source\b" -and $byName[$name]['noDataMessage'] -clike "*$source*") -Name "$language $name does not substitute empty rows for an unavailable source"
  }
  $nows = $items | Where-Object { $_['name'] -ceq 'nows_signins_and_risk' } | Select-Object -First 1
  Assert-True -Condition ($nows['conditionalVisibility']['parameterName'] -ceq 'Workspace' -and
    $nows['conditionalVisibility']['comparison'] -ceq 'isEqualTo' -and $nows['conditionalVisibility']['value'] -ceq '' -and
    $byName['sig1']['query'].StartsWith('union isfuzzy=true (SigninLogs') -and
    $byName['act1']['query'] -cmatch 'union isfuzzy=true \(AzureActivity') -Name "$language sign-in panels distinguish no workspace and missing sources from a valid empty result"
  $promptName = if ($language -ceq 'en-us') { 'COPILOT-PROMPT.md' } else { 'COPILOT-PROMPT.pt-BR.md' }
  $prompt = Get-LfText -Path (Join-Path $projectDir $promptName)
  $route = [regex]::Match($prompt, '(?m)^ {3}6 [^\r\n]+').Value
  $missingTeams = @('Security', 'Platform', 'AI and data', 'Data', 'Applications' | Where-Object { $route -cnotmatch "(?<![A-Za-z])$([regex]::Escape($_))(?![A-Za-z])" })
  $flag = if ($language -ceq 'en-us') { 'Yes' } else { 'Sim' }
  Assert-True -Condition ($missingTeams.Count -eq 0 -and $byName['kvap']['query'] -cmatch "'$flag',''" -and $prompt -cmatch '\bYes\b' -and $prompt -cmatch '\bSim\b') -Name "$language prompt routes all configuration teams to step 6 and handles the localized Key Vault flags" -Detail ($missingTeams -join ', ')

  $sha = Get-Sha256Hex -Bytes $wbBytes
  Assert-True -Condition ($allowlist.ContainsKey($wbName) -and $allowlist[$wbName] -ccontains $sha) -Name "$language compact workbook SHA-256 is in the exporter allowlist" -Detail $sha

  $head = (Get-Content -LiteralPath $guidePath -Encoding utf8 -TotalCount 12) -join "`n"
  $m = [regex]::Match($head, '\*\*(?:Current version|Vers\u00e3o atual):?\*{0,2}\s*(\d+\.\d+\.\d+)')
  Assert-True -Condition ($m.Success -and $m.Groups[1].Value -eq $version) -Name "$($guides[$language]) header version is $version" -Detail $m.Groups[1].Value

  $guideText = Get-LfText -Path $guidePath
  $buttons = @([regex]::Matches($guideText, '\(https://portal\.azure\.com/#create/Microsoft\.Template/uri/([^)\s]+)\)') | ForEach-Object { $_.Groups[1].Value })
  $targets = @(foreach ($encoded in $buttons) { [Uri]::UnescapeDataString($encoded) })
  Assert-True -Condition ($buttons.Count -gt 0) -Name "$($guides[$language]) has a Deploy to Azure button"
  $badButtons = @(for ($i = 0; $i -lt $buttons.Count; $i++) {
      $target = $targets[$i]
      $relative = if ($target.StartsWith($rawBase, [StringComparison]::Ordinal)) { $target.Substring($rawBase.Length) } else { $null }
      if ([Uri]::EscapeDataString($target) -cne $buttons[$i] -or -not $relative -or -not (Test-Path -LiteralPath (Join-Path $root $relative))) { $target }
    })
  Assert-True -Condition ($badButtons.Count -eq 0) -Name "$($guides[$language]) Deploy buttons are URL-encoded raw URLs of existing files" -Detail ($badButtons -join ', ')
  Assert-True -Condition ($targets -ccontains ($rawBase + "templates/$tplName")) -Name "$($guides[$language]) Deploy button points to $tplName"
}

$enSignatures = @($querySignatures['en-us']); $ptSignatures = @($querySignatures['pt-br'])
$differences = @(Compare-Object $enSignatures $ptSignatures -Property Name, Signature -CaseSensitive)
Assert-True -Condition ($enSignatures.Count -gt 0 -and $enSignatures.Count -eq $ptSignatures.Count -and $differences.Count -eq 0) `
  -Name "EN and PT share the structure, scope and visibility of $($enSignatures.Count) query and metric definitions" -Detail (($differences.Name | Sort-Object -Unique) -join ', ')

$now = [datetime]::new(2026, 12, 23, 18, 30, 0, [DateTimeKind]::Utc)
foreach ($period in @([timespan]::FromDays(1), [timespan]::FromDays(7))) {
  $end = $now - $period; $start = $end.AddDays(-30)
  $complete = @(0..29 | ForEach-Object { $start.AddDays($_) }) + @($end.AddSeconds(-1), $end, $end.AddSeconds(1))
  $gaps = @(0..25 | ForEach-Object { $start.AddDays($_) })
  $minimum = @(0..26 | ForEach-Object { $start.AddDays($_) })
  $late = @(1..29 | ForEach-Object { $start.AddDays($_) })
  $fullResult = Get-FixtureBaseline -Now $now -Period $period -Events $complete
  $gapResult = Get-FixtureBaseline -Now $now -Period $period -Events $gaps
  $minimumResult = Get-FixtureBaseline -Now $now -Period $period -Events $minimum
  $lateResult = Get-FixtureBaseline -Now $now -Period $period -Events $late
  $noResult = Get-FixtureBaseline -Now $now -Period $period -Events @($end, $end.AddSeconds(1))
  Assert-True -Condition ($fullResult.Days -eq 30 -and $fullResult.Sufficient -and
    $gapResult.Days -eq 26 -and -not $gapResult.Sufficient -and $minimumResult.Days -eq 27 -and $minimumResult.Sufficient -and
    $lateResult.Days -eq 29 -and -not $lateResult.Sufficient -and $noResult.Days -eq 0 -and -not $noResult.Sufficient) `
    -Name "synthetic 30-day baseline handles boundaries, gaps, late telemetry, and absent telemetry at period $period"
}

foreach ($file in $bomFiles | Select-Object -Unique) {
  Assert-True -Condition (-not (Test-Bom -Path $file)) -Name "no UTF-8 BOM: $([IO.Path]::GetRelativePath($root, $file))"
}

Write-Host "$script:pass passed, $script:fail failed."
if ($script:fail -gt 0) { exit 1 }
exit 0
