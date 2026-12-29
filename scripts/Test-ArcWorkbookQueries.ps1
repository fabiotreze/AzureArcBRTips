<#
.SYNOPSIS
  Query validation harness for Azure Workbooks (.workbook JSON) that use Azure Resource Graph (ARG) and ARM (queryType 12).

.DESCRIPTION
  Reads a workbook file, resolves supported static, ARG-backed and ARM-backed parameters,
  then runs visible queries across all tabs / sections against YOUR tenant and writes a CSV + summary:
  status, row count, duration, 429 count, retries, completeness, error text.
  ARG pages are collected up to 10,000 rows. Response metadata determines completeness;
  partial results are INCOMPLETE and fail the run, including when continuation is unavailable.
  This validates queries and simulated selections, not portal rendering or actual navigation clicks.

  Modes
    -DryRun        No Azure call. Parses, resolves tokens, evaluates visibility, counts queries per tab (offline lint).
    (default)      Runs queries sequentially with 429-aware retry (functional test).
    -Burst         Runs all queries of a tab at the same time (like the portal does when a tab opens) to reproduce 429s.
    -FilterCombos  OneFactor | Full | Subsets   Re-runs the tab queries for combinations of the multi-select filters
                   (OsFilter, StatusFilter, SupportFilter, AutoUpgradeFilter) to test parameter combinations.
                   Subsets includes every non-empty subset and the explicit All selection.
    -UseAzCli      Authenticates with the signed-in Azure CLI session (az login) instead of Az PowerShell.
    -CacheQueries Reuses identical expanded queries within this run and records CacheHit in the CSV. Not combinable with -Burst (its parallel runspaces cannot see this cache).
    -ExtensionDrill N  Agent workbook only: simulates clicking the first N rows of the Extensions table.
    -AllExtensionTargets  With -ExtensionDrill, tests every version offered by each regional comparison table.

  Requirements: PowerShell 7+, Az.Accounts (or Azure CLI with -UseAzCli), Reader on the subscriptions. Read-only against Azure.

  -SetParam overrides are applied before dependent parameters are resolved.
  Exit codes: 1 for failed queries, incomplete results, unresolved tokens or parameter failures; otherwise 0.
  Parameter failures are included in the CSV and the red final summary.
  Parameters awaiting exported row-selection values are reported as skipped, not failed.
  Drill-down parameter resolution remains strict after simulated selection.
  Saida: 1 para falhas de consulta/parametro, resultados incompletos ou tokens nao resolvidos; caso contrario 0.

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
  Connect-AzAccount -Tenant <tenant-id>
  ./Test-ArcWorkbookQueries.ps1 -WorkbookPath ./arc-sql-payg-readiness-workbook-pt-br.json -Burst
  ./Test-ArcWorkbookQueries.ps1 -WorkbookPath ./arc-agent-support-workbook.json -Language EN -FilterCombos OneFactor -ExtensionDrill 3
  ./Test-ArcWorkbookQueries.ps1 -WorkbookPath ./arc-agent-support-workbook.json -DryRun
  az login --tenant <tenant-id>
  ./Test-ArcWorkbookQueries.ps1 -WorkbookPath ./arc-sql-payg-readiness-workbook.json -Subscriptions <subscription-id> -UseAzCli
#>
[CmdletBinding()]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Interactive CLI tool: Write-Host is used deliberately for status/progress output to the operator, never for a function''s return value.')]
param(
  [Parameter(Mandatory)][string]$WorkbookPath,
  [string[]]$Subscriptions,
  [ValidateSet('EN','PT')][string]$Language = 'PT',
  [switch]$DryRun,
  [switch]$UseAzCli,
  [switch]$Burst,
  [ValidateSet('None','OneFactor','Full','Subsets')][string]$FilterCombos = 'None',
  [switch]$CacheQueries,
  [int]$ExtensionDrill = 0,
  [switch]$AllExtensionTargets,
  [hashtable]$SetParam = @{},
  [int]$MaxRetries = 5,
  [int]$ThrottleLimit = 40,
  [string]$OutDir = './workbook-test-results'
)

$ErrorActionPreference = 'Stop'
$querySupportPath = Join-Path $PSScriptRoot 'ArcQuerySupport.ps1'
. $querySupportPath
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
if ($Burst -and $CacheQueries) {
  # -Burst runs each tab's queries in separate ForEach-Object -Parallel runspaces; $queryCache is a plain
  # (non-thread-safe) hashtable local to the main runspace, so burst iterations can neither read nor populate it.
  # Silently reporting CacheHit=false there is misleading, so reject the combination instead.
  throw '-Burst and -CacheQueries cannot be combined: burst runspaces cannot see the query cache. Run them separately.'
}
# Normalize casing so KQL's case-sensitive '{Language}' == 'PT'/'EN' comparisons pick the right branch
# regardless of how -Language or -SetParam.Language was cased on the command line.
$Language = $Language.ToUpperInvariant()
if ($SetParam.ContainsKey('Language')) { $SetParam['Language'] = ([string]$SetParam['Language']).ToUpperInvariant() }
$wb = Get-Content -LiteralPath $WorkbookPath -Raw -Encoding utf8 | ConvertFrom-Json -Depth 100
$fixedEdition = @($wb.items | Where-Object type -eq 9 | ForEach-Object { $_.content.parameters } |
  Where-Object { $_.name -ceq 'Language' -and $_.type -eq 1 -and $_.isHiddenWhenLocked -and $_.value -cin 'EN','PT' })
if ($fixedEdition.Count -eq 1) {
  $edition = $fixedEdition[0].value
  if (($PSBoundParameters.ContainsKey('Language') -and $Language -ne $edition) -or
      ($SetParam.ContainsKey('Language') -and $SetParam['Language'] -ne $edition)) {
    throw "This workbook edition is fixed to $edition. Use the JSON for the edition you want to test."
  }
  $Language = $edition
}
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss_fff'
$results = [System.Collections.Concurrent.ConcurrentBag[object]]::new()
$queryCache = @{}

# ---------- helpers ----------
function Get-Flat {
  param($Items, $Tab = 'Always', [object[]]$Conditions = @())
  foreach ($it in $Items) {
    $own = if ($it.conditionalVisibilities) { @($it.conditionalVisibilities) } elseif ($it.conditionalVisibility) { @($it.conditionalVisibility) } else { @() }
    $inherited = @($Conditions) + $own
    if ($it.type -eq 12) {
      $t = $Tab
      foreach ($cv in $own) {
        if ($cv.parameterName -eq 'SelectedTab' -and $cv.comparison -in @($null, 'isEqualTo')) { $t = $cv.value }
      }
      Get-Flat -Items $it.content.items -Tab $t -Conditions $inherited
    } else {
      $copy = $it | ConvertTo-Json -Depth 100 | ConvertFrom-Json -Depth 100
      $copy | Add-Member -NotePropertyName conditionalVisibilities -NotePropertyValue $inherited -Force
      [pscustomobject]@{ Tab = $Tab; Item = $copy }
    }
  }
}

function Test-Visible {
  param($Item, [hashtable]$P, [string[]]$IgnoreParameterNames = @())
  $cv = $Item.conditionalVisibilities; if (-not $cv) { $cv = $Item.conditionalVisibility }
  if (-not $cv) { return $true }
  foreach ($v in @($cv)) {
    if ($v.parameterName -in $IgnoreParameterNames) { continue } # e.g. SelectedTab before Invoke-Tab has set it.
    $cur = [string]$P[$v.parameterName]; $val = [string]$v.value
    switch ($v.comparison) {
      { $_ -in $null, 'isEqualTo' } { if ($cur -ne $val) { return $false } } # comparison defaults to isEqualTo when omitted, per the workbook schema.
      'isNotEqualTo' { if ($cur -eq $val) { return $false } }
      default { throw "Unsupported conditionalVisibility comparison: $($v.comparison)" }
    }
  }
  return $true
}

function Expand-Token {
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'P is used inside the nested MatchEvaluator scriptblock passed to [regex]::Replace, not detected by static analysis of the outer function body.')]
  param([string]$Text, [hashtable]$P)
  [regex]::Replace($Text, '\{([A-Za-z][A-Za-z0-9_]*)\}', { param($m)
    $n = $m.Groups[1].Value
    if ($P.ContainsKey($n)) { [string]$P[$n] } else { $m.Value }
  })
}

function Get-ArgOperatorLimitError {
  param([string]$Query)
  # Mask KQL strings and line comments before counting operators, including leading and nested unions.
  $nonCode = @'
(?x) ```[\s\S]*?``` | ~~~[\s\S]*?~~~ | @'(?:''|[^'])*' | @"(?:""|[^"])*"
    | '(?:\\[\s\S]|[^'\\])*' | "(?:\\[\s\S]|[^"\\])*" | //[^\r\n]*
'@
  $bare = [regex]::Replace($Query, $nonCode, {
    param($match)
    if ($match.Value.StartsWith('//')) { ' ' } else { '""' }
  })
  if ($bare -match '\|\s*mv-apply\b') { return 'ARG does not support mv-apply; use mv-expand and re-aggregate.' }
  $joinsAndUnions = [regex]::Matches($bare, '(?i)(?:^|[|(;=])\s*(?:join|union)\b').Count
  $expands = [regex]::Matches($bare, '(?i)\|\s*(?:mv-expand|mvexpand)\b').Count
  if ($joinsAndUnions -gt 3 -or $expands -gt 3) {
    "ARG operator limit exceeded: join/union=$joinsAndUnions, mv-expand=$expands (max 3 each)."
  }
}

function Invoke-ArmQuery {
  param([string]$Json, [int]$MaxRetries, [ref]$Throttles, [ref]$OtherRetries)
  $q = $Json | ConvertFrom-Json -Depth 50
  if ($q.method -notin @('GET', 'GETARRAY')) { throw "Unsupported read-only ARM method: $($q.method)" }
  $tr = $q.transformers | Select-Object -First 1
  $tp = $tr.settings.tablePath
  $catalogProjection = $tp -eq '$' -and @($tr.settings.columns).Count -eq 1 -and
    $tr.settings.columns[0].path -ceq '$..properties.version'
  $qs = ($q.urlParams | ForEach-Object { "$([uri]::EscapeDataString([string]$_.key))=$([uri]::EscapeDataString([string]$_.value))" }) -join '&'
  $path = $q.path + '?' + $qs
  $pages = @(); $seen = @{}
  do {
    if ($seen.ContainsKey($path)) { throw 'ARM returned a repeated continuation link.' }
    $seen[$path] = $true
    $resp = Invoke-ArcReadRequest -Method GET -Path $path -MaxRetries $MaxRetries -Throttles $Throttles -OtherRetries $OtherRetries
    $body = $resp.Content | ConvertFrom-Json -Depth 100 -NoEnumerate
    $pages += ,$body
    $next = if ($body -is [array]) { '' } elseif ($body.nextLink) { [string]$body.nextLink } else { [string]$body.'@odata.nextLink' }
    if ($next -and $q.method -ne 'GETARRAY') { throw 'Incomplete ARM result: use GETARRAY to follow nextLink.' }
    if ($next) {
      $uri = [uri]$next
      if (-not $uri.IsAbsoluteUri -or $uri.Scheme -ne 'https' -or $uri.Host -ne 'management.azure.com') { throw 'ARM nextLink must use https://management.azure.com.' }
      $path = $uri.PathAndQuery
    }
    if ($pages.Count -ge 100 -and $next) { throw 'ARM paging exceeded 100 pages.' }
  } while ($next)
  if ($q.method -eq 'GETARRAY') {
    $body = @(foreach ($page in $pages) {
      if ($catalogProjection -and $page -is [array]) { $page }
      elseif ($page -isnot [array] -and $page.value -is [array]) { $page.value }
      else { throw 'ARM GETARRAY requires a value array on every page.' }
    })
  }
  $rows = @()
  if ($q.method -eq 'GETARRAY' -and $tp -eq '$.value') { throw 'GETARRAY returns a root array; use $[*], not $.value.' }
  if ($tp -eq '$.value') {
    if (-not $body.PSObject.Properties['value'] -or $body.value -isnot [array]) { throw 'ARM GET response is missing a value array.' }
    $rows = @($body.value)
  }
  elseif ($tp -eq '$[*]') { $rows = @($body) }
  elseif ($tp -match '^\$\.value\[\?\(@\.agentVersion >= ''(.*)''\)\]$') {
    # Judgment call: compare as semantic (major.minor[.build]) versions, not text - PowerShell's default string
    # '-ge' would put '1.10' below '1.9', contradicting how every other agent-version rank in this repo is
    # computed (see Test-ArcAgentSemantics.ps1's toint(major)*1000+toint(minor)). See PR description for details.
    $min = [version]$Matches[1]; $rows = @($body.value | Where-Object { [version]$_.agentVersion -ge $min })
  } elseif ($tp -eq '$') { $rows = @(,$body) }
  else { throw "Unsupported ARM table JSONPath: $tp" }
  $out = foreach ($r in $rows) {
    $o = [ordered]@{}
    foreach ($c in $tr.settings.columns) {
      $path = $c.path -replace '^\$\.', ''
      if ($catalogProjection) {
        $entries = if ($r -is [array]) { $r } elseif ($r.value -is [array]) { $r.value }
        else { throw 'Extension metadata response is missing the catalog array.' }
        $o[$c.columnid] = ($entries | ForEach-Object { $_.properties.version } | Where-Object { $_ }) -join ','
        continue
      }
      if ($c.path -eq '$[*].properties.version') { $o[$c.columnid] = @($body | ForEach-Object { $_.properties.version }) -join ','; continue }
      if ($path -match '^value\[[^\]]*\]\.(.+)$') {
        # e.g. $.value[*].properties.publisher: walk the requested sub-path per array element instead of hardcoding one field.
        $subPath = $Matches[1]
        $o[$c.columnid] = @($body.value | ForEach-Object {
          $cur = $_; foreach ($seg in $subPath.Split('.')) { if ($null -ne $cur) { $cur = $cur.$seg } }
          $cur
        }) -join ','
        continue
      }
      $cur = $r; foreach ($seg in $path.Split('.')) { if ($null -ne $cur) { $cur = $cur.$seg } }
      $o[$c.columnid] = $cur
    }
    [pscustomobject]$o
  }
  @($out)
}

function Invoke-WorkbookQuery {
  param([string]$Text, [bool]$IsArm, [string[]]$Subs, [int]$MaxRetries)
  $n429 = 0; $nOther = 0
  try {
    $value = if ($IsArm) { Invoke-ArmQuery -Json $Text -MaxRetries $MaxRetries -Throttles ([ref]$n429) -OtherRetries ([ref]$nOther) }
    else { Invoke-ArcGraphQuery -Query $Text -Subs $Subs -RowLimit 10000 -MaxRetries $MaxRetries -Throttles ([ref]$n429) -OtherRetries ([ref]$nOther) }
    [pscustomobject]@{ Ok = $true; Value = $value; N429 = $n429; Retries = $nOther; Error = $null }
  } catch {
    [pscustomobject]@{ Ok = $false; Value = $null; N429 = $n429; Retries = $nOther; Error = $_.Exception.Message }
  }
}

function Format-ParamValue {
  param($Param, [string[]]$Values)
  $quote = if ($Param.quote) { [string]$Param.quote } else { '' }
  $delim = if ($Param.delimiter) { [string]$Param.delimiter } else { ',' }
  ($Values | ForEach-Object {
    # Ordinary KQL literals use backslashes, not the doubled quotes used by verbatim literals.
    $escaped = if ($quote -in "'", '"') {
      $_.Replace('\', '\\').Replace($quote, '\' + $quote).Replace("`r", '\r').Replace("`n", '\n').Replace("`t", '\t')
    } else { $_ }
    "$quote$escaped$quote"
  }) -join $delim
}

function Get-ParamRowColumn {
  # Workbooks use the first projected field as the dropdown value, irrespective of its name.
  param($Row)
  ($Row.PSObject.Properties | Select-Object -First 1).Name
}

function Get-QueryParameterValue {
  param($Param, [object[]]$Rows)
  if ($Param.type -eq 2) {
    $selected = @($Rows | Where-Object { $_.selected -eq $true })
    if ($selected.Count) {
      $col = Get-ParamRowColumn -Row $selected[0]
      $selectedValues = @($selected | ForEach-Object { [string]$_.$col })
      if ($Param.multiSelect) { return Format-ParamValue -Param $Param -Values $selectedValues }
      return Format-ParamValue -Param $Param -Values @($selectedValues[0])
    }
    if ($Param.multiSelect -and $Param.typeSettings.selectAllValue) {
      return Format-ParamValue -Param $Param -Values @([string]$Param.typeSettings.selectAllValue)
    }
    if (-not $Rows.Count) { return '' }
    $col = Get-ParamRowColumn -Row $Rows[0]
    $values = @($Rows | ForEach-Object { [string]$_.$col })
    if ($Param.multiSelect) { return Format-ParamValue -Param $Param -Values $values }
    return Format-ParamValue -Param $Param -Values @($values[0])
  }
  if (-not $Rows.Count) { return '' }
  $col = Get-ParamRowColumn -Row $Rows[0]
  [string]$Rows[0].$col
}

function Invoke-ParameterQuery {
  param($Param, [hashtable]$P, [string[]]$Subs, [switch]$AllowSelectionSkip)
  $query = Expand-Token -Text $Param.query -P $P
  $unresolved = @([regex]::Matches($query, '\{([A-Za-z][A-Za-z0-9_]*)\}') | ForEach-Object Value | Select-Object -Unique)
  if ($unresolved.Count) {
    $unknown = @($unresolved | Where-Object { -not $selectionParameters.ContainsKey($_.Substring(1, $_.Length - 2)) })
    $skipped = $AllowSelectionSkip -and -not $unknown.Count
    return [pscustomobject]@{
      Ok = $false; Value = $null; N429 = 0; Retries = 0; Skipped = $skipped; Unresolved = ($unresolved -join ' ')
      Error = $(if ($skipped) { '' } else { "Unresolved parameter tokens: $($unresolved -join ' ')" })
    }
  }
  $isArm = $Param.queryType -eq 12
  if (-not $isArm) {
    $limitError = Get-ArgOperatorLimitError -Query $query
    if ($limitError) { return [pscustomobject]@{ Ok = $false; Value = $null; N429 = 0; Retries = 0; Error = $limitError } }
  }
  $key = "parameter|$($Param.queryType)|$($Subs -join ',')|$query"
  if ($CacheQueries -and $queryCache.ContainsKey($key)) { return $queryCache[$key] }
  $result = Invoke-WorkbookQuery -Text $query -IsArm $isArm -Subs $Subs -MaxRetries $MaxRetries
  if ($result.Ok -and -not $isArm) {
    if ($result.Value.Truncated) {
      $result.Ok = $false
      $result.Error = "Incomplete ARG parameter result: $($Param.name)"
      $result.Value = $null
    } else {
      $result.Value = $result.Value.Rows
    }
  }
  if ($CacheQueries -and $result.Ok) { $queryCache[$key] = $result }
  $result
}

function Add-ParameterIssue {
  param($Param, $Result, [string]$Tab, [string]$Scenario)
  $status = if ($Result.Skipped) { 'Skipped (aguarda seleção)' } else { 'FAILED' }
  if ($Result.Skipped) { Write-Host "  parameter $($Param.name): $status - $($Result.Unresolved)" }
  else { Write-Warning "Parameter $($Param.name) failed: $($Result.Error)" }
  $results.Add([pscustomobject]@{
    Scenario = $Scenario; Tab = $Tab; Item = $Param.name; Kind = 'Parameter'
    QueryChars = $Param.query.Length; Status = $status; Rows = $null; Truncated = $false
    DurationMs = 0; N429 = $Result.N429; Retries = $Result.Retries; Unresolved = [string]$Result.Unresolved; Error = $Result.Error
  })
}

function Resolve-QueryParameter {
  param([hashtable]$Override = @{}, [string[]]$Subs)
  $P = @{}
  $P['Language'] = $Language
  foreach ($k in $Override.Keys) { $P[$k] = [string]$Override[$k] }
  $options = @{}     # param name -> all option values (for filter combos)
  foreach ($pi in (Get-Flat -Items $wb.items | Where-Object { $_.Item.type -eq 9 -and (Test-Visible -Item $_.Item -P $P -IgnoreParameterNames 'SelectedTab') })) {
    foreach ($prm in $pi.Item.content.parameters) {
      $name = $prm.name
      if ($Override.ContainsKey($name)) { continue }
      if ($prm.type -eq 6) { $P[$name] = ($Subs -join ','); continue }
      if ($name -eq 'Language') { continue }
      if ($prm.query -and -not $DryRun) {
        if ($pi.Tab -ne 'Always') { continue }                      # lazy parameters resolve inside their tab
        $res = Invoke-ParameterQuery -Param $prm -P $P -Subs $Subs -AllowSelectionSkip
        if (-not $res.Ok) { Add-ParameterIssue -Param $prm -Result $res -Tab $pi.Tab -Scenario 'parameters'; continue }
        $rows = @($res.Value)
        $first = if ($rows.Count) { ($rows[0].PSObject.Properties | Select-Object -First 1).Name } else { $null }
        $vals = @(if ($first) { $rows | ForEach-Object { [string]$_.$first } })
        Write-Host ('  parameter {0}: {1} value(s)' -f $name, $vals.Count)
        if ($prm.type -eq 2) { $options[$name] = $vals }
        $P[$name] = Get-QueryParameterValue -Param $prm -Rows $rows
      } elseif ($prm.type -eq 2 -and $prm.jsonData) {
        $opts = @($prm.jsonData | ConvertFrom-Json) | ForEach-Object { if ($_.PSObject.Properties['value']) { [string]$_.value } else { [string]$_ } }
        $options[$name] = $opts
        $cur = @($prm.value)
        if ($cur -contains 'value::all') {
          $P[$name] = if ($prm.typeSettings.selectAllValue) { Format-ParamValue -Param $prm -Values @([string]$prm.typeSettings.selectAllValue) } else { Format-ParamValue -Param $prm -Values $opts }
        } else { $P[$name] = Format-ParamValue -Param $prm -Values ($cur | ForEach-Object { [string]$_ }) }
      } else {
        $v = if ($null -ne $prm.value) { @($prm.value) } else { @() }
        if ($v -contains 'value::all' -and $prm.typeSettings.selectAllValue) {
          # Query-backed params fall here during -DryRun (their query is never run offline); resolve the same
          # "select all" marker the live path would, instead of leaking the literal 'value::all' into the query.
          $P[$name] = Format-ParamValue -Param $prm -Values @([string]$prm.typeSettings.selectAllValue)
        } else {
          $P[$name] = ($v | ForEach-Object { [string]$_ }) -join ','
        }
      }
    }
  }
  [pscustomobject]@{ P = $P; Options = $options }
}

function Invoke-OneItem {
  param($Tab, $Item, [hashtable]$P, [string[]]$Subs, [string]$Scenario)
  $c = $Item.content; $name = $Item.name
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  $isArm = ($c.queryType -eq 12)
  $q = Expand-Token -Text $c.query -P $P
  $unresolved = [regex]::Matches($q, '\{([A-Za-z][A-Za-z0-9_]*)\}') | ForEach-Object { $_.Value } | Select-Object -Unique
  $rec = [ordered]@{ Scenario = $Scenario; Tab = $Tab; Item = $name; Kind = $(if ($isArm) { 'ARM' } else { 'ARG' }); QueryChars = $q.Length
                     Status = 'Skipped'; Rows = $null; Truncated = $false; DurationMs = 0; N429 = 0; Retries = 0; CacheHit = $false; Unresolved = ($unresolved -join ' '); Error = '' }
  if (-not $isArm) {
    $limitError = Get-ArgOperatorLimitError -Query $q
    if ($limitError) {
      $rec.Status = 'FAILED'; $rec.Error = $limitError
      $results.Add([pscustomobject]$rec); return
    }
  }
  if ($unresolved) { $rec.Status = 'UnresolvedTokens'; $results.Add([pscustomobject]$rec); return }
  if ($DryRun) {
    if ($isArm) {
      # DryRun never calls Azure, but an ARM query is still just JSON text after token expansion; a malformed
      # definition (or a substitution that broke the JSON) must not be reported as DryRunOK.
      try { $null = $q | ConvertFrom-Json -Depth 50 -ErrorAction Stop }
      catch { $rec.Status = 'FAILED'; $rec.Error = "invalid ARM query JSON: $($_.Exception.Message)"; $results.Add([pscustomobject]$rec); return }
    }
    $rec.Status = 'DryRunOK'; $results.Add([pscustomobject]$rec); return
  }
  $key = "$isArm|$($Subs -join ',')|$q"
  if ($CacheQueries -and $queryCache.ContainsKey($key)) { $res = $queryCache[$key]; $rec.CacheHit = $true }
  else {
    $res = Invoke-WorkbookQuery -Text $q -IsArm $isArm -Subs $Subs -MaxRetries $MaxRetries
    if ($CacheQueries -and $res.Ok) { $queryCache[$key] = $res }
  }
  $sw.Stop(); $rec.DurationMs = [int]$sw.ElapsedMilliseconds; $rec.N429 = $res.N429; $rec.Retries = $res.Retries
  if ($res.Ok) {
    if ($isArm) { $rec.Rows = @($res.Value).Count } else { $rec.Rows = @($res.Value.Rows).Count; $rec.Truncated = $res.Value.Truncated }
    $rec.Status = 'OK'
    if ($res.N429 -gt 0) { $rec.Status = 'OK_AFTER_429' }
    if ($rec.Truncated) { $rec.Status = 'INCOMPLETE'; $rec.Error = 'ARG returned a partial result; completeness is not verified.' }
  } else {
    $rec.Status = 'FAILED'
    $errorText = $res.Error -replace '\s+', ' '
    $rec.Error = $errorText.Substring(0, [math]::Min(400, $errorText.Length))
  }
  $results.Add([pscustomobject]$rec)
  Write-Host ('  [{0}] {1,-28} {2,-12} rows={3,-6} {4,6} ms  429={5} retries={6}' -f $Tab, $name, $rec.Status, $rec.Rows, $rec.DurationMs, $rec.N429, $rec.Retries)
  return $res
}

function Invoke-Tab {
  param([string]$Tab, $Flat, [hashtable]$P, [string[]]$Subs, [string]$Scenario)
  $P['SelectedTab'] = $Tab
  # lazy (in-tab) parameters
  foreach ($pi in ($Flat | Where-Object { $Tab -ne 'Always' -and $_.Tab -eq $Tab -and $_.Item.type -eq 9 -and (Test-Visible -Item $_.Item -P $P) })) {
    foreach ($prm in $pi.Item.content.parameters) {
      if ($DryRun -or -not $prm.query -or $SetParam.ContainsKey($prm.name)) { continue }
      $res = Invoke-ParameterQuery -Param $prm -P $P -Subs $Subs -AllowSelectionSkip
      if ($res.Ok) { $P[$prm.name] = Get-QueryParameterValue -Param $prm -Rows @($res.Value) }
      else { $P.Remove($prm.name); Add-ParameterIssue -Param $prm -Result $res -Tab $Tab -Scenario $Scenario }
    }
  }
  $queue = @($Flat | Where-Object { ($_.Tab -eq 'Always' -or $_.Tab -eq $Tab) -and $_.Item.type -eq 3 -and (Test-Visible -Item $_.Item -P $P) })
  if ($Burst -and -not $DryRun) {
    $items = @(
      foreach ($q in $queue) {
        $text = Expand-Token -Text $q.Item.content.query -P $P
        $isArm = $q.Item.content.queryType -eq 12
        if ($text -match '\{([A-Za-z][A-Za-z0-9_]*)\}' -or (-not $isArm -and (Get-ArgOperatorLimitError -Query $text))) {
          [void](Invoke-OneItem -Tab $Tab -Item $q.Item -P $P -Subs $Subs -Scenario ($Scenario + '|burst'))
        } else {
          [pscustomobject]@{ Name = $q.Item.name; IsArm = $isArm; Text = $text }
        }
      }
    )
    if (-not $items.Count) { return }
    $tok = if ($UseAzCli) { Get-AzCliToken } else { (Get-AzAccessToken -ResourceUrl 'https://management.azure.com').Token }
    if ($tok -is [securestring]) { $tok = [System.Net.NetworkCredential]::new('', $tok).Password }
    Write-Host ("  burst on tab {0}: {1} queries at the same time" -f $Tab, $items.Count)
    $definitions = foreach ($name in 'Invoke-ArmQuery','Invoke-WorkbookQuery') {
      "function $name { $((Get-Item "function:$name").Definition) }"
    }
    $definitions = $definitions -join "`n"
    $out = $items | ForEach-Object -ThrottleLimit $ThrottleLimit -Parallel {
      $it = $_; $token = $using:tok; $subs = $using:Subs; $MaxRetries = $using:MaxRetries
      . $using:querySupportPath
      . ([scriptblock]::Create($using:definitions))
      function Invoke-AzRestMethod {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Mock must accept -ErrorAction to match real Invoke-AzRestMethod call sites, even though this mock body does not need its value.')]
        param($Method, $Path, $Payload, $ErrorAction)
        $arguments = @{
          Uri = 'https://management.azure.com' + $Path
          Headers = @{ Authorization = "Bearer $token" }
          Method = $Method; SkipHttpErrorCheck = $true; ErrorAction = 'Stop'
        }
        if ($Payload) { $arguments.Body = $Payload; $arguments.ContentType = 'application/json' }
        $response = Invoke-WebRequest @arguments
        [pscustomobject]@{ StatusCode = [int]$response.StatusCode; Content = [string]$response.Content; Headers = $response.Headers }
      }
      $sw = [Diagnostics.Stopwatch]::StartNew()
      $res = Invoke-WorkbookQuery -Text $it.Text -IsArm $it.IsArm -Subs $subs -MaxRetries $MaxRetries
      $status = 'FAILED'; $rows = $null; $truncated = $false; $err = $res.Error
      if ($res.Ok) {
        $rows = if ($it.IsArm) { @($res.Value).Count } else { @($res.Value.Rows).Count }
        $truncated = -not $it.IsArm -and $res.Value.Truncated
        $status = if ($truncated) { 'INCOMPLETE' } elseif ($res.N429) { 'OK_AFTER_429' } else { 'OK' }
        if ($truncated) { $err = 'ARG returned a partial result; completeness is not verified.' }
      }
      [pscustomobject]@{ Item = $it.Name; Kind = $(if ($it.IsArm) { 'ARM' } else { 'ARG' }); Chars = $it.Text.Length; Status = $status; Rows = $rows; Truncated = $truncated; Ms = [int]$sw.ElapsedMilliseconds; N429 = $res.N429; Retries = $res.Retries; Error = $err }
    }
    foreach ($o in @($out)) {
      $results.Add([pscustomobject]@{ Scenario = ($Scenario + '|burst'); Tab = $Tab; Item = $o.Item; Kind = $o.Kind; QueryChars = $o.Chars; Status = $o.Status; Rows = $o.Rows; Truncated = $o.Truncated; DurationMs = $o.Ms; N429 = $o.N429; Retries = $o.Retries; CacheHit = $false; Unresolved = ''; Error = $o.Error })
      Write-Host ('  [{0}] {1,-28} {2,-12} rows={3,-6} {4,6} ms  429={5} retries={6}' -f $Tab, $o.Item, $o.Status, $o.Rows, $o.Ms, $o.N429, $o.Retries)
    }
  } else {
    foreach ($q in $queue) { [void](Invoke-OneItem -Tab $Tab -Item $q.Item -P $P -Subs $Subs -Scenario $Scenario) }
  }
}

# ---------- main ----------
if ($UseAzCli -and -not $DryRun) {
  # Uses the signed-in Azure CLI session (useful when Az PowerShell is signed in to another tenant).
  function Get-AzCliToken {
    $t = (& az account get-access-token --resource https://management.azure.com --query accessToken -o tsv) | Select-Object -First 1
    if (-not $t) { throw 'Run az login first.' }
    $t
  }
  function Invoke-AzRestMethod {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Mock must accept -ErrorAction to match real Invoke-AzRestMethod call sites, even though this mock body does not need its value.')]
    param($Method, $Path, $Payload, $ErrorAction)
    $arguments = @{
      Uri = 'https://management.azure.com' + $Path
      Headers = @{ Authorization = "Bearer $(Get-AzCliToken)" }
      Method = $Method; SkipHttpErrorCheck = $true; ErrorAction = 'Stop'
    }
    if ($Payload) { $arguments.Body = $Payload; $arguments.ContentType = 'application/json' }
    $response = Invoke-WebRequest @arguments
    [pscustomobject]@{ StatusCode = [int]$response.StatusCode; Content = [string]$response.Content; Headers = $response.Headers }
  }
  if (-not $Subscriptions) { $Subscriptions = @(& az account list --query "[?state=='Enabled'].id" -o tsv) }
} elseif (-not $DryRun) {
  if (-not (Get-AzContext)) { throw 'Run Connect-AzAccount first.' }
  if (-not $Subscriptions) { $Subscriptions = @(Get-AzSubscription | Where-Object State -eq 'Enabled' | ForEach-Object Id) }
} else { if (-not $Subscriptions) { $Subscriptions = @('00000000-0000-0000-0000-000000000000') } }

$flat = @(Get-Flat -Items $wb.items)
if ($DryRun) {
  foreach ($parameterItem in ($flat | Where-Object { $_.Item.type -eq 9 })) {
    foreach ($prm in $parameterItem.Item.content.parameters) {
      if (-not $prm.query -or $prm.queryType -eq 12 -or $SetParam.ContainsKey($prm.name)) { continue }
      $limitError = Get-ArgOperatorLimitError -Query $prm.query
      if ($limitError) {
        $failure = [pscustomobject]@{ N429 = 0; Retries = 0; Error = $limitError }
        Add-ParameterIssue -Param $prm -Result $failure -Tab $parameterItem.Tab -Scenario 'parameters'
      }
    }
  }
}
$selectionParameters = @{}
foreach ($query in ($flat | Where-Object { $_.Item.type -eq 3 })) {
  $content = $query.Item.content
  foreach ($export in $content.exportedParameters) {
    if ($export.fieldName -and $export.parameterName) { $selectionParameters[$export.parameterName] = $true }
  }
  if ($content.exportFieldName -and $content.exportParameterName) { $selectionParameters[$content.exportParameterName] = $true }
}
$tabs = @($flat | Where-Object { $_.Tab -ne 'Always' } | Select-Object -ExpandProperty Tab -Unique)
if (-not $tabs) { $tabs = @('Always') }
if ($DryRun) {
  foreach ($block in ($flat | Where-Object { $_.Item.type -eq 9 })) {
    foreach ($prm in ($block.Item.content.parameters | Where-Object { $_.query -and $_.queryType -eq 1 })) {
      $issue = Get-ArgOperatorLimitError -Query $prm.query
      if ($issue) { Add-ParameterIssue -Param $prm -Result @{ Error = $issue } -Tab $block.Tab -Scenario 'dry-parameters' }
    }
  }
}
$base = Resolve-QueryParameter -Override $SetParam -Subs $Subscriptions
Write-Host "Workbook: $WorkbookPath | tabs: $($tabs -join ', ') | language: $($base.P['Language']) | subscriptions: $($Subscriptions.Count)"

foreach ($t in $tabs) { Invoke-Tab -Tab $t -Flat $flat -P ($base.P.Clone()) -Subs $Subscriptions -Scenario 'default' }

# parameter combinations (multi-select filters)
if ($FilterCombos -ne 'None') {
  $filters = @('OsFilter','StatusFilter','SupportFilter','AutoUpgradeFilter') | Where-Object { $base.Options.ContainsKey($_) }
  function Invoke-FilterCombo {
    param([hashtable]$Combo)
    $P = $base.P.Clone(); $label = ($Combo.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ';'
    foreach ($k in $Combo.Keys) {
      $definition = $flat | Where-Object { $_.Item.type -eq 9 } | ForEach-Object { $_.Item.content.parameters } | Where-Object name -eq $k | Select-Object -First 1
      $P[$k] = Format-ParamValue -Param $definition -Values @($Combo[$k])
    }
    # Recompute 'Always'-tab query-backed parameters that read one of the filters just overridden (e.g.
    # LatestSummary reads {OsFilter}/{StatusFilter}/...), so dependents do not keep the base ("All") result.
    if (-not $DryRun) {
      $changed = @{}; foreach ($k in $Combo.Keys) { $changed[$k] = $true }
      foreach ($pi in ($flat | Where-Object { $_.Item.type -eq 9 -and $_.Tab -eq 'Always' -and (Test-Visible -Item $_.Item -P $P) })) {
        foreach ($prm in $pi.Item.content.parameters) {
          if (-not $prm.query -or $SetParam.ContainsKey($prm.name) -or $Combo.ContainsKey($prm.name) -or
              -not @($changed.Keys | Where-Object { $prm.query -like "*{$_}*" }).Count) { continue }
          $res = Invoke-ParameterQuery -Param $prm -P $P -Subs $Subscriptions -AllowSelectionSkip
          if ($res.Ok) { $P[$prm.name] = Get-QueryParameterValue -Param $prm -Rows @($res.Value) }
          else { $P.Remove($prm.name); Add-ParameterIssue -Param $prm -Result $res -Tab 'Always' -Scenario "combo:$label" }
          $changed[$prm.name] = $true
        }
      }
    }
    foreach ($t in $tabs) { Invoke-Tab -Tab $t -Flat $flat -P $P.Clone() -Subs $Subscriptions -Scenario "combo:$label" }
  }
  if ($FilterCombos -eq 'OneFactor') {
    foreach ($f in $filters) { foreach ($v in $base.Options[$f]) { Invoke-FilterCombo -Combo @{ $f = $v } } }
  } else {
    $selectionsByFilter = @(foreach ($f in $filters) {
      $values = @($base.Options[$f] | Select-Object -Unique)
      $selections = @(@('All'))
      if ($FilterCombos -eq 'Subsets') {
        if ($values.Count -gt 16) { throw "Too many options for exhaustive subsets: $f ($($values.Count))." }
        for ($mask = 1; $mask -lt [math]::Pow(2, $values.Count); $mask++) {
          $subset = @(for ($bit = 0; $bit -lt $values.Count; $bit++) { if ($mask -band (1 -shl $bit)) { $values[$bit] } })
          $selections += ,$subset
        }
      } else { foreach ($v in $values) { $selections += ,@($v) } }
      [pscustomobject]@{ Filter = $f; Selections = $selections }
    })
    $total = 1
    foreach ($s in $selectionsByFilter) { $total *= $s.Selections.Count }
    $comboCap = 2000
    if ($total -gt $comboCap) {
      throw "Filter combination product is $total scenarios across $($filters.Count) filter(s) (limit $comboCap); narrow -FilterCombos scope or test fewer filters together."
    }
    # Generate each combination on demand from a mixed-radix index instead of materializing the full cartesian
    # product up front - four filters with 16 options each would otherwise build ~2^64 hashtables in memory.
    for ($idx = 0; $idx -lt $total; $idx++) {
      $combo = @{}
      $rem = $idx
      foreach ($s in $selectionsByFilter) {
        $count = $s.Selections.Count
        $combo[$s.Filter] = $s.Selections[$rem % $count]
        $rem = [math]::Floor($rem / $count)
      }
      Invoke-FilterCombo -Combo $combo
    }
  }
}

# extension drill-down (agent workbook)
if ($ExtensionDrill -gt 0 -and -not $DryRun) {
  $extItem = ($flat | Where-Object { $_.Item.name -eq 'extensions' } | Select-Object -First 1).Item
  if ($extItem) {
    $extensionParams = @($flat | Where-Object { $_.Item.type -eq 9 } | ForEach-Object { $_.Item.content.parameters } |
      Where-Object name -in 'ExtAvailable', 'ExtAvailableJson', 'ExtLatestPublished', 'ExtLatestInstalled', 'ExtCatalogMinimum')
    if (-not ($extensionParams | Where-Object name -in 'ExtAvailable', 'ExtAvailableJson')) { throw 'Extension drill requires an extension catalog parameter in the workbook.' }
    $drillQuery = Expand-Token -Text $extItem.content.query -P $base.P
    $limitError = Get-ArgOperatorLimitError -Query $drillQuery
    if ($limitError) { throw $limitError }
    $drillResult = Invoke-ArcGraphQuery -Query $drillQuery -Subs $Subscriptions -RowLimit 10000 -MaxRetries $MaxRetries
    if ($drillResult.Truncated) { throw 'Incomplete extension selection list.' }
    $rows = $drillResult.Rows | Select-Object -First $ExtensionDrill
    foreach ($r in $rows) {
      $P = $base.P.Clone(); $P['SelectedTab'] = 'Extensions'
      $P['ExtPublisher'] = [string]$r.Publisher; $P['ExtType'] = [string]$r.ExtensionType; $P['ExtLocation'] = [string]$r.Location; $P['ExtTargetVersion'] = 'latest'
      $P['ExtSubscription'] = [string]$r.CatalogSubscription
      if ($r.PSObject.Properties['CatalogMinInstalledRank']) { $P['ExtMinInstalledRank'] = [string]$r.CatalogMinInstalledRank }
      foreach ($pdef in $extensionParams) {
        $n = $pdef.name
        if ($SetParam.ContainsKey($n)) { continue }
        $x = Invoke-ParameterQuery -Param $pdef -P $P -Subs $Subscriptions
        if ($x.Ok) {
          $P[$n] = if ($n -eq 'ExtAvailable') { (@($x.Value | ForEach-Object { $_.value; $_.v }) | Where-Object { $_ }) -join ',' }
          else { Get-QueryParameterValue -Param $pdef -Rows @($x.Value) }
        }
        else { $P.Remove($n); Add-ParameterIssue -Param $pdef -Result $x -Tab 'Extensions' -Scenario "drill:$($P['ExtType'])" }
      }
      $targets = @()
      foreach ($q in ($flat | Where-Object { $_.Tab -eq 'Extensions' -and $_.Item.type -eq 3 -and (Test-Visible -Item $_.Item -P $P) })) {
        $selectionResult = Invoke-OneItem -Tab 'Extensions' -Item $q.Item -P $P -Subs $Subscriptions -Scenario "drill:$($P['ExtLocation']):$($P['ExtType'])"
        if ($AllExtensionTargets -and $q.Item.name -eq 'ext-available' -and $selectionResult.Ok) {
          $targets = @($selectionResult.Value.Rows | ForEach-Object Version | Where-Object { $_ -match '^\d+(?:\.\d+)*$' } | Select-Object -Unique)
        }
      }
      foreach ($target in $targets) {
        $P['ExtTargetVersion'] = [string]$target
        foreach ($q in ($flat | Where-Object { $_.Item.name -in 'ext-target-summary', 'ext-detail' -and (Test-Visible -Item $_.Item -P $P) })) {
          [void](Invoke-OneItem -Tab 'Extensions' -Item $q.Item -P $P -Subs $Subscriptions -Scenario "target:$($P['ExtLocation']):$($P['ExtType']):$target")
        }
      }
    }
  }
}

# ---------- report ----------
$all = @($results.ToArray())
# Include the process ID so two concurrent runs (e.g. different tabs/products tested in parallel) that happen to
# start in the same millisecond never race to write the same results file.
$csv = Join-Path $OutDir "results_${stamp}_$PID.csv"
$all | Export-Csv -NoTypeInformation -Path $csv -Encoding utf8
Write-Host "`nResults: $csv"
$all | Group-Object Status | Select-Object Name, Count | Format-Table -AutoSize
Write-Host '--- Per tab (default scenario) ---'
$all | Where-Object { $_.Scenario -like 'default*' } | Group-Object Tab | ForEach-Object {
  [pscustomobject]@{ Tab = $_.Name; Queries = $_.Count; Failed = ($_.Group | Where-Object Status -eq 'FAILED').Count
                     Got429 = ($_.Group | Where-Object { $_.N429 -gt 0 }).Count; MaxMs = ($_.Group | Measure-Object DurationMs -Maximum).Maximum
                     Empty = ($_.Group | Where-Object { $_.Status -like 'OK*' -and $_.Rows -eq 0 }).Count; Truncated = ($_.Group | Where-Object Truncated).Count }
} | Format-Table -AutoSize
$waiting = @($all | Where-Object Status -eq 'Skipped (aguarda seleção)')
if ($waiting.Count) {
  Write-Host '--- Awaiting row selection / Aguarda seleção ---'
  Write-Host ($waiting | Select-Object Scenario, Tab, Item, Status, Unresolved | Format-Table -AutoSize | Out-String)
}
$bad = @($all | Where-Object { $_.Status -in 'FAILED','UnresolvedTokens','INCOMPLETE' })
if ($bad.Count) {
  Write-Host 'PROBLEMS:' -ForegroundColor Red
  Write-Host ($bad | Select-Object Scenario, Tab, Kind, Item, Status, Unresolved, Error | Format-List | Out-String) -ForegroundColor Red
} else { Write-Host 'No failed queries or parameter failures.' -ForegroundColor Green }
$t429 = ($all | Measure-Object N429 -Sum).Sum
$tRetries = ($all | Measure-Object Retries -Sum).Sum
Write-Host "Total 429 responses in report rows: $t429  (includes any cache hits; reduce concurrency if throttled)"
Write-Host "Total other transient retries (408/500/502/503/504) in report rows: $tRetries"
if ($bad.Count) { exit 1 }
exit 0
