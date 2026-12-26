#Requires -Version 7.0

<#
.SYNOPSIS
  Contract check: compares what the workbook queries use against Microsoft public metadata.
  Verificacao de contrato: compara o que as queries usam com os metadados publicos da Microsoft.

.DESCRIPTION
  Layer 1 - Resource contract (offline of your tenant; needs internet)
    Every properties.* path used in an ARG query must exist in the public ARM REST API specs
    (Azure/azure-rest-api-specs) of the resource type the query reads:
      Microsoft.HybridCompute  (machines, machines/extensions)
      Microsoft.AzureArcData   (sqlServerInstances, databases, availabilityGroups, sqlServerLicenses, sqlServerEsuLicenses)
    Free-form paths are FREEFORM unless supported by a separate first-party source (DOCUMENTED, not a typed schema).
    String literals compared with a property are checked against the spec enum (heuristic).
    Known missing-value sentinels are DEFENSIVE, not API enum values. Other mismatches are WARN.
  Layer 2 - Azure Resource Graph contract
    The ARG table and every resource type literal must be listed in the Learn page "Resource Graph supported tables and resource types"
    (MicrosoftDocs/azure-docs, supported-tables-resources.md).
  Layer 3 - ARM calls
    Paths of ARM-backed queries (queryType 12) must exist as GET operations in the spec of the api-version the workbook uses.
  Live (optional, -Live; read-only ARG)
    Counts non-null property values per resource type in the selected scope.

  What this proves: that the workbook reads documented properties of documented resources and tables.
  What it does not prove: that heuristics (supported, on track, needs action) match Microsoft policy.

  Exit code 1 on FAIL or an unsuccessful or incomplete live query. WARN/UNVERIFIED do not fail.
  The report prints spec versions and the run date. Use a fresh -CacheDir to refresh public metadata.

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
  ./Test-ArcWorkbookContract.ps1
  ./Test-ArcWorkbookContract.ps1 -WorkbookPath ./workbooks/arc-sql-payg-readiness-workbook.json -Live -ReportPath ./contract-report.md
#>
[CmdletBinding()]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'CacheDir is used inside a separate function via implicit script scope, not passed as a formal parameter -- a known PSScriptAnalyzer false positive for this pattern.')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Interactive CLI tool: Write-Host is used deliberately for status/progress output to the operator, never for a function''s return value.')]
param(
  [string[]]$WorkbookPath,
  [string]$HybridComputeVersion = '2026-09-01',
  [string[]]$ArcDataVersions = @('2026-01-01', '2026-03-01-preview'),
  [string]$SqlVirtualMachineVersion = '2023-10-01',
  [string]$CacheDir = (Join-Path ([IO.Path]::GetTempPath()) 'arc-contract-cache'),
  [switch]$Live,
  [string[]]$Subscriptions,
  [string]$ReportPath
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ArcQuerySupport.ps1')

$script:SpecRoot = @{
  hybridcompute = 'specification/hybridcompute/resource-manager/Microsoft.HybridCompute/HybridCompute'
  azurearcdata  = 'specification/azurearcdata/resource-manager/Microsoft.AzureArcData/AzureArcData'
  sqlvirtualmachine = 'specification/sqlvirtualmachine/resource-manager/Microsoft.SqlVirtualMachine/SqlVirtualMachine'
}
$script:ArgDocUrl = 'https://raw.githubusercontent.com/MicrosoftDocs/azure-docs/main/articles/governance/resource-graph/reference/supported-tables-resources.md'

$script:DefensiveLiterals = @(
  'properties.sqlImageSku=Unknown'
  'properties.sqlServerLicenseType=NotSet'
)

# Properties outside the compared REST specs whose existence is documented by Microsoft (verified 2026-11-12). Reported as DOCUMENTED, never as OK.
$script:DocumentedSources = @(
  @{ Type = 'microsoft.advisor/'; Source = 'Learn Resource Graph samples (Advisor, FinOps) and Advisor REST spec 2025-01-01'
     Paths = @('properties.category', 'properties.impact', 'properties.impactedField', 'properties.lastUpdated', 'properties.recommendationTypeId', 'properties.resourceMetadata.resourceId', 'properties.shortDescription.problem', 'properties.shortDescription.solution') }
  @{ Type = 'microsoft.policyinsights/'; Source = 'Learn Resource Graph samples (Policy)'
     Paths = @('properties.complianceState', 'properties.policyAssignmentName', 'properties.policyDefinitionId', 'properties.policyDefinitionReferenceId', 'properties.resourceId', 'properties.resourceType') }
  @{ Type = 'microsoft.resources/subscriptions'; Source = 'Subscriptions REST spec 2022-12-01 (SubscriptionPolicies.quotaId)'
     Paths = @('properties.subscriptionPolicies.quotaId') }
  @{ Type = 'microsoft.compute/virtualmachines'; Source = 'Azure Policy alias Microsoft.Compute/virtualMachines/hardwareProfile.vmSize (Get-AzPolicyAlias, 2026-11-12)'
     Paths = @('properties.hardwareProfile.vmSize') }
  @{ Type = 'resourcechanges'; Source = 'Learn "Get resource changes" (Resource Graph change history)'
     Paths = @('properties.targetResourceId', 'properties.targetResourceType', 'properties.changeType', 'properties.changes', 'properties.changeAttributes.changedBy', 'properties.changeAttributes.clientType', 'properties.changeAttributes.timestamp') }
  @{ Type = 'microsoft.hybridcompute/machines/extensions'; Source = 'Free-form SQL extension setting shown in https://learn.microsoft.com/sql/sql-server/azure-arc/manage-configuration#query-the-sql-server-configuration'
     Paths = @('properties.settings.LicenseType', 'properties.settings.UsePhysicalCoreLicense.IsApplied', 'properties.settings.enableExtendedSecurityUpdates') }
  @{ Type = 'microsoft.hybridcompute/machines/extensions'; Source = 'Free-form SQL extension setting in the first-party sample linked from https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition#recurring-billing-consent'
     Paths = @('properties.settings.ConsentToRecurringPAYG.Consented') }
)

function Get-SourceNote {
  param([string]$PathText, [string[]]$Types)
  foreach ($e in $script:DocumentedSources) {
    if (@($Types | Where-Object { $_ -like "$($e.Type)*" }) -and $e.Paths -ccontains $PathText) { return $e.Source }
  }
}

# ARG type -> (service, resource definition name in the spec)
$script:TypeMap = @{
  'microsoft.hybridcompute/machines'                          = @('hybridcompute', 'Machine')
  'microsoft.hybridcompute/machines/extensions'               = @('hybridcompute', 'MachineExtension')
  'microsoft.azurearcdata/sqlserverinstances'                 = @('azurearcdata', 'SqlServerInstance')
  'microsoft.azurearcdata/sqlserverinstances/databases'       = @('azurearcdata', 'SqlServerDatabaseResource')
  'microsoft.azurearcdata/sqlserverinstances/availabilitygroups' = @('azurearcdata', 'SqlServerAvailabilityGroupResource')
  'microsoft.azurearcdata/sqlserverlicenses'                  = @('azurearcdata', 'SqlServerLicense')
  'microsoft.azurearcdata/sqlserveresulicenses'               = @('azurearcdata', 'SqlServerEsuLicense')
  'microsoft.sqlvirtualmachine/sqlvirtualmachines'            = @('sqlvirtualmachine', 'SqlVirtualMachine')
}

# ---------- download with cache ----------
function Get-HttpText {
  param([string]$Url)
  New-Item -ItemType Directory -Force -Path $CacheDir | Out-Null
  $sha = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($Url)))
  $file = Join-Path $CacheDir "$sha.txt"
  if (Test-Path $file) { return Get-Content -Raw -Encoding utf8 $file }
  $headers = @{ 'User-Agent' = 'AzureArcBRTips-contract-check' }
  if ($env:GITHUB_TOKEN -and ([uri]$Url).Authority -eq 'api.github.com') { $headers.Authorization = "Bearer $env:GITHUB_TOKEN" }
  $text = (Invoke-WebRequest -Uri $Url -Headers $headers -UseBasicParsing).Content
  if ($text -is [byte[]]) { $text = [Text.Encoding]::UTF8.GetString($text) }
  # Write to a unique temp file and rename into place: a concurrent run (or -Live alongside a cache refresh)
  # must never observe a partially written cache entry at the final $file path.
  $tempFile = Join-Path $CacheDir "$sha.$([guid]::NewGuid().ToString('N')).tmp"
  [IO.File]::WriteAllText($tempFile, $text, [Text.UTF8Encoding]::new($false))
  Move-Item -LiteralPath $tempFile -Destination $file -Force
  $text
}

$script:SpecCache = @{}
function Get-SpecSet {
  param([string]$Service, [string]$Version)
  $key = "$Service|$Version"
  if ($script:SpecCache.ContainsKey($key)) { return $script:SpecCache[$key] }
  $result = $null
  foreach ($track in 'stable', 'preview') {
    $dir = "$($script:SpecRoot[$Service])/$track/$Version"
    try { $listing = Get-HttpText -Url "https://api.github.com/repos/Azure/azure-rest-api-specs/contents/$dir" | ConvertFrom-Json }
    catch [Microsoft.PowerShell.Commands.HttpResponseException] {
      if ([int]$_.Exception.Response.StatusCode -eq 404) { continue }
      throw
    }
    $files = @{}
    foreach ($entry in @($listing | Where-Object { $_.type -eq 'file' -and $_.name -like '*.json' })) {
      $files[$entry.name] = Get-HttpText -Url $entry.download_url | ConvertFrom-Json -AsHashtable -Depth 100
    }
    if ($files.Count) { $result = [pscustomobject]@{ Service = $Service; Version = $Version; Track = $track; Files = $files }; break }
  }
  $script:SpecCache[$key] = $result
  $result
}

# ---------- schema walking ----------
function Resolve-SpecRef {
  param([string]$Ref, [string]$File, $Spec)
  $filePart, $pointer = $Ref -split '#', 2
  if ($null -eq $pointer) { $pointer = '' } # no '#' at all: a bare file reference means the whole document is the schema.
  $target = $File
  if ($filePart) {
    $leaf = ($filePart -split '[\\/]')[-1]
    if (-not $Spec.Files.ContainsKey($leaf)) { return $null }
    $target = $leaf
  }
  $node = $Spec.Files[$target]
  foreach ($seg in ($pointer.TrimStart('/') -split '/')) {
    if ($seg -eq '') { continue }
    $seg = $seg.Replace('~1', '/').Replace('~0', '~')
    if ($node -isnot [System.Collections.IDictionary] -or -not $node.Contains($seg)) { return $null }
    $node = $node[$seg]
  }
  @{ Schema = $node; File = $target }
}

function Expand-Schema {
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseLiteralInitializerForHashtable', '', Justification = 'Props must stay case-sensitive (not the @{} literal default) so a schema property like "status" and a query path like "Status" are distinct keys -- Find-SchemaPath relies on this to report CaseOnly instead of a false Found; verified by the case-mismatch regression tests in Test-ArcWorkbookContract.Tests.ps1.')]
  param($Schema, [string]$File, $Spec, [int]$Depth = 0)
  $out = [pscustomobject]@{ Props = [Collections.Hashtable]::new(); Free = $false; Unknown = $false; Schema = $Schema; File = $File }
  if ($Depth -gt 14 -or $null -eq $Schema) { $out.Unknown = $true; return $out }
  if ($Schema.Contains('$ref')) {
    $r = Resolve-SpecRef -Ref $Schema['$ref'] -File $File -Spec $Spec
    if (-not $r) { $out.Unknown = $true; return $out }
    return Expand-Schema -Schema $r.Schema -File $r.File -Spec $Spec -Depth ($Depth + 1)
  }
  if ($Schema['type'] -eq 'array' -and $Schema.Contains('items')) {
    return Expand-Schema -Schema $Schema['items'] -File $File -Spec $Spec -Depth ($Depth + 1)
  }
  foreach ($part in @($Schema['allOf'])) {
    if (-not $part) { continue }
    $e = Expand-Schema -Schema $part -File $File -Spec $Spec -Depth ($Depth + 1)
    foreach ($k in $e.Props.Keys) { $out.Props[$k] = $e.Props[$k] }
    if ($e.Free) { $out.Free = $true }
    if ($e.Unknown) { $out.Unknown = $true }
  }
  if ($Schema.Contains('properties')) {
    foreach ($k in $Schema['properties'].Keys) { $out.Props[$k] = @{ Schema = $Schema['properties'][$k]; File = $File } }
  }
  if ($Schema.Contains('additionalProperties') -and $Schema['additionalProperties']) { $out.Free = $true }
  $isObject = (-not $Schema.Contains('type')) -or $Schema['type'] -eq 'object'
  if ($isObject -and -not $Schema.Contains('properties') -and -not $Schema.Contains('allOf')) { $out.Free = $true }
  if ($Schema.Contains('enum') -or $Schema.Contains('x-ms-enum')) { $out.Free = $false }
  $out
}

function Find-SchemaPath {
  # Status: Found | CaseOnly | Freeform | Unknown | Missing
  param($Root, [string]$File, $Spec, [string[]]$Segments)
  $cur = Expand-Schema -Schema $Root -File $File -Spec $Spec
  $status = 'Found'
  foreach ($seg in $Segments) {
    $next = $null
    if ($cur.Props.ContainsKey($seg)) { $next = $cur.Props[$seg] }
    else {
      $ci = @($cur.Props.Keys | Where-Object { $_ -ieq $seg })
      if ($ci.Count -ge 1) { $next = $cur.Props[$ci[0]]; $status = 'CaseOnly' }
    }
    if ($null -eq $next) {
      if ($cur.Free) { return [pscustomobject]@{ Status = 'Freeform'; Leaf = $null } }
      if ($cur.Unknown) { return [pscustomobject]@{ Status = 'Unknown'; Leaf = $null } }
      return [pscustomobject]@{ Status = 'Missing'; Leaf = $null }
    }
    $cur = Expand-Schema -Schema $next.Schema -File $next.File -Spec $Spec
  }
  # The last segment's own name was found, but its schema may still be an unresolved $ref (Expand-Schema already
  # tried to follow it); without this, that silently reported as "Found" instead of "we can't verify this".
  if ($status -eq 'Found' -and $cur.Unknown) { $status = 'Unknown' }
  [pscustomobject]@{ Status = $status; Leaf = $cur }
}

function Get-EnumValues {
  param($Leaf)
  if ($Leaf -and $Leaf.Schema -and $Leaf.Schema.Contains('enum')) { return @($Leaf.Schema['enum'] | ForEach-Object { [string]$_ }) }
  @()
}

function Find-Definition {
  param($Spec, [string]$Name)
  foreach ($f in $Spec.Files.Keys) {
    $d = $Spec.Files[$f]['definitions']
    if ($d -and $d.Contains($Name)) { return @{ Schema = $d[$Name]; File = $f } }
  }
  $null
}

# ---------- workbook parsing ----------
function Get-WorkbookQueries {
  param([string]$Path)
  $wb = Get-Content -LiteralPath $Path -Raw -Encoding utf8 | ConvertFrom-Json -AsHashtable -Depth 100
  $queries = [Collections.Generic.List[object]]::new()
  $params = [Collections.Generic.List[object]]::new()
  $walk = $null
  $walk = {
    param($node, $name)
    if ($node -is [System.Collections.IDictionary]) {
      if ($node.Contains('name') -and $node['name'] -is [string]) { $name = $node['name'] }
      if ($node.Contains('query') -and $node['query'] -is [string]) { $queries.Add([pscustomobject]@{ Name = $name; Query = $node['query'] }) }
      if ($node.Contains('name') -and $node.Contains('type') -and $node['name'] -is [string] -and ($node.Contains('value') -or $node.Contains('query'))) {
        $params.Add([pscustomobject]@{ Name = $node['name']; Value = [string]$node['value'] })
      }
      foreach ($v in @($node.Values)) { & $walk $v $name }
    } elseif ($node -is [System.Collections.IEnumerable] -and $node -isnot [string]) {
      foreach ($v in $node) { & $walk $v $name }
    }
  }
  & $walk $wb ''
  [pscustomobject]@{ Queries = $queries; Params = $params }
}

function Expand-QueryPropertyAliases {
  param([string]$Query)
  $aliases = @([regex]::Matches($Query, "(?<![\w.])([A-Za-z_]\w*)\s*=\s*properties\b(?![.\[])") |
    ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
  foreach ($alias in $aliases) {
    $Query = [regex]::Replace($Query, "(?<![\w.])$([regex]::Escape($alias))(?=\.|\[')", 'properties')
  }
  $Query
}

function Get-QueryNonCodeSpans {
  # Start/end character spans of KQL string literals and line comments. A match that STARTS inside one of
  # these spans is text, e.g. the literal 'properties.inexistente' - not a code reference - while a bracket
  # accessor like properties['agentVersion'] stays code, because "properties" itself is not inside any span.
  param([string]$Query)
  $nonCode = @'
(?x) ```[\s\S]*?``` | ~~~[\s\S]*?~~~ | @'(?:''|[^'])*' | @"(?:""|[^"])*"
    | '(?:\\[\s\S]|[^'\\])*' | "(?:\\[\s\S]|[^"\\])*" | //[^\r\n]*
'@
  @([regex]::Matches($Query, $nonCode) | ForEach-Object { [pscustomobject]@{ Start = $_.Index; End = $_.Index + $_.Length } })
}

function Test-InNonCodeSpan {
  param([int]$Index, $Spans)
  foreach ($s in $Spans) { if ($Index -ge $s.Start -and $Index -lt $s.End) { return $true } }
  $false
}

function Get-QueryPropertyPaths {
  param([string]$Query)
  $Query = Expand-QueryPropertyAliases -Query $Query
  $spans = Get-QueryNonCodeSpans -Query $Query
  $paths = [Collections.Generic.List[object]]::new()
  $segment = @'
\.([A-Za-z_]\w*)|\[(?:'([^']+)'|"([^"]+)")\]
'@
  foreach ($m in [regex]::Matches($Query, "(?<![\w])properties((?:$segment)+)")) {
    $segs = @('properties') + @([regex]::Matches($m.Groups[1].Value, $segment) | ForEach-Object {
      foreach ($g in $_.Groups | Select-Object -Skip 1) { if ($g.Success) { $g.Value; break } }
    })
    # A trailing unquoted bracket (e.g. the numeric/variable index in properties.lista[0].inexistente) is not a
    # segment form we parse; flag it rather than silently truncating the path to what matched so far.
    $end = $m.Index + $m.Length
    $unparsed = $end -lt $Query.Length -and $Query[$end] -eq '['
    $inLiteral = Test-InNonCodeSpan -Index $m.Index -Spans $spans
    $paths.Add([pscustomobject]@{ Text = ($segs -join '.'); Segments = $segs; Unparsed = $unparsed; InLiteral = $inLiteral })
  }
  $paths
}

function Get-QueryTypes {
  param([string]$Query)
  @([regex]::Matches($Query, "'(microsoft\.[a-z0-9\.]+/[a-z0-9/]+)'", 'IgnoreCase') | ForEach-Object { $_.Groups[1].Value.ToLowerInvariant() } | Select-Object -Unique)
}

function Get-ChangeMapKeyLiterals {
  param([string]$Query)
  foreach ($column in [regex]::Matches($Query, '(?i)\|\s*mv-expand\s+(\w+)\s*=\s*bag_keys\(\s*properties\.changes\s*\)')) {
    $name = $column.Groups[1].Value
    foreach ($comparison in [regex]::Matches($Query, "(?i)\b$name\s*(?:==|=~|in~?)\s*(\([^)]*\)|'[^']*')")) {
      foreach ($key in [regex]::Matches($comparison.Groups[1].Value, "'(properties\.settings\.[\w.]+)'")) {
        $key.Groups[1].Value
      }
    }
  }
}

function Get-QueryEnumChecks {
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseLiteralInitializerForHashtable', '', Justification = 'Must stay case-sensitive (not the @{} literal default) so properties.Status and properties.status are tracked as distinct keys -- detecting that exact case mismatch is this function''s purpose; verified by the case-mismatch regression tests in Test-ArcWorkbookContract.Tests.ps1.')]
  # Heuristic: literals compared directly with a property (or with an alias assigned from it).
  param([string]$Query)
  $Query = Expand-QueryPropertyAliases -Query $Query
  $spans = Get-QueryNonCodeSpans -Query $Query
  $checks = [Collections.Generic.List[object]]::new()
  $keys = [Collections.Hashtable]::new()
  foreach ($m in [regex]::Matches($Query, "(?<![\w])properties(?:\.[A-Za-z_]\w*)+")) {
    if (-not (Test-InNonCodeSpan -Index $m.Index -Spans $spans)) { $keys[$m.Value] = $m.Value }
  }
  foreach ($m in [regex]::Matches($Query, "([A-Za-z_]\w*)\s*=\s*(?:tostring|tolower|toupper)?\(?\s*(properties(?:\.[A-Za-z_]\w*)+)")) {
    if (-not $keys.ContainsKey($m.Groups[1].Value) -and -not (Test-InNonCodeSpan -Index $m.Index -Spans $spans)) { $keys[$m.Groups[1].Value] = $m.Groups[2].Value }
  }
  foreach ($k in $keys.Keys) {
    $pat = "(?<![\w\.])(?<fn>tostring\(|tolower\(|toupper\()?$([regex]::Escape($k))\)?\s*(?<op>==|=~|!=|!~|in~|in)\s*(?<lits>\([^)]*\)|'[^']*')"
    foreach ($m in [regex]::Matches($Query, $pat)) {
      if (Test-InNonCodeSpan -Index $m.Index -Spans $spans) { continue }
      # KQL == / != / bare "in" are case-sensitive; =~ / !~ / "in~" and any tolower()/toupper() wrapper are not.
      $caseSensitive = $m.Groups['op'].Value -notmatch '~' -and $m.Groups['fn'].Value -notmatch 'tolower|toupper'
      foreach ($lit in [regex]::Matches($m.Groups['lits'].Value, "'([^']*)'")) {
        $checks.Add([pscustomobject]@{ Path = $keys[$k]; Literal = $lit.Groups[1].Value; CaseSensitive = $caseSensitive })
      }
    }
  }
  $checks
}

function Get-ArgTableMap {
  $tables = @{}
  $current = $null
  foreach ($line in ((Get-HttpText -Url $script:ArgDocUrl) -split "`r?`n")) {
    if ($line -match '^##\s+([a-z0-9]+)\s*$') { $current = $Matches[1].ToLowerInvariant(); $tables[$current] = [Collections.Generic.HashSet[string]]::new(); continue }
    if ($current -and $line -match '^-\s+(microsoft\.[^\s]+)') { [void]$tables[$current].Add($Matches[1].ToLowerInvariant()) }
  }
  $tables
}

function Get-QueryFirstLine {
  # First non-blank, non-comment line of a query; shared so callers reason about the same "first code line" Get-QueryTable uses.
  param([string]$Query)
  @($Query -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('//') })[0]
}

function Get-QueryTable {
  param([string]$Query)
  $first = Get-QueryFirstLine -Query $Query
  if ($first -match '^([A-Za-z]+)\b') { return $Matches[1].ToLowerInvariant() }
  $null
}

function Test-ArmPathInSpec {
  param([string]$ArmPath, $Spec)
  $armLeaf = ($ArmPath -replace '\?.*$', '').TrimEnd('/')
  foreach ($f in $Spec.Files.Keys) {
    $paths = $Spec.Files[$f]['paths']
    if (-not $paths) { continue }
    foreach ($p in $paths.Keys) {
      $rx = '^' + ([regex]::Escape($p) -replace '\\\{[^}]+\}', '[^/]+') + '$'
      if ($armLeaf -match $rx -and $paths[$p].Contains('get')) { return $p }
    }
  }
  $null
}

function Get-AllSpecs {
  $specs = @{}
  $hc = Get-SpecSet -Service hybridcompute -Version $HybridComputeVersion
  if (-not $hc) { throw "HybridCompute spec $HybridComputeVersion not found." }
  $specs['hybridcompute'] = @($hc)
  $specs['azurearcdata'] = @(foreach ($version in $ArcDataVersions) {
    $arcData = Get-SpecSet -Service azurearcdata -Version $version
    if (-not $arcData) { throw "Arc data spec $version not found." }
    $arcData
  })
  $sqlvm = Get-SpecSet -Service sqlvirtualmachine -Version $SqlVirtualMachineVersion
  if (-not $sqlvm) { throw "SQL VM spec $SqlVirtualMachineVersion not found." }
  $specs['sqlvirtualmachine'] = @($sqlvm)
  $specs
}

function Test-TypePath {
  param([string]$Type, [string[]]$Segments, $Specs)
  $svc, $defName = $script:TypeMap[$Type]
  foreach ($spec in $Specs[$svc]) {
    $def = Find-Definition -Spec $spec -Name $defName
    if (-not $def) { continue }
    $r = Find-SchemaPath -Root $def.Schema -File $def.File -Spec $spec -Segments $Segments
    if ($r.Status -in 'Found', 'CaseOnly', 'Freeform') { return $r }
  }
  $null
}

function Invoke-ContractCheck {
  param([string[]]$Workbooks)
  $findings = [Collections.Generic.List[object]]::new()
  $add = { param($Layer, $Wb, $Item, $Status, $Detail) $findings.Add([pscustomobject]@{ Layer = $Layer; Workbook = $Wb; Item = $Item; Status = $Status; Detail = $Detail }) }

  $specs = Get-AllSpecs
  $argTables = Get-ArgTableMap

  foreach ($wbPath in $Workbooks) {
    $wbName = [IO.Path]::GetFileNameWithoutExtension($wbPath) -replace '-workbook$', ''
    $parsed = Get-WorkbookQueries -Path $wbPath

    foreach ($q in $parsed.Queries) {
      $text = $q.Query.Trim()
      if ($text.StartsWith('{')) {
        # Layer 3: ARM call
        try { $arm = $text | ConvertFrom-Json -AsHashtable -Depth 20 }
        catch { & $add 'ARM' $wbName $q.Name 'FAIL' "invalid ARM query JSON: $($_.Exception.Message)"; continue }
        if (-not $arm.Contains('path')) { & $add 'ARM' $wbName $q.Name 'FAIL' 'ARM query JSON has no path'; continue }
        $method = if ($arm.Contains('method')) { [string]$arm['method'] } else { '' }
        if ($method -notin 'GET', 'GETARRAY') { & $add 'ARM' $wbName $q.Name 'FAIL' "unsupported or non-read-only ARM method '$method' (only GET/GETARRAY are validated)"; continue }
        $path = [string]$arm['path']
        $verParam = @($arm['urlParams'] | Where-Object { $_.key -eq 'api-version' })[0]
        $ver = if ($verParam) { [string]$verParam.value } else { '' }
        if ($ver -match '^\{(\w+)\}$') { $pn = $Matches[1]; $ver = [string](@($parsed.Params | Where-Object { $_.Name -eq $pn })[0].Value) }
        if ($path -notmatch '(?i)/providers/Microsoft\.HybridCompute/') { & $add 'ARM' $wbName $q.Name 'UNVERIFIED' "service not covered: $path"; continue }
        $spec = Get-SpecSet -Service hybridcompute -Version $ver
        if (-not $spec) { & $add 'ARM' $wbName $q.Name 'FAIL' "api-version '$ver' not found in azure-rest-api-specs ($path)"; continue }
        $hit = Test-ArmPathInSpec -ArmPath $path -Spec $spec
        if ($hit) { & $add 'ARM' $wbName $q.Name 'OK' "$method $hit @ $ver ($($spec.Track))" }
        else { & $add 'ARM' $wbName $q.Name 'FAIL' "GET $path not in spec $ver" }
        continue
      }

      # ARG query
      $table = Get-QueryTable -Query $text
      if (-not $table -or -not $argTables.ContainsKey($table)) {
        if ($table -and (Get-QueryFirstLine -Query $text) -match '^[A-Za-z]+\s*(\||$)') { & $add 'ARG-table' $wbName $q.Name 'FAIL' "table '$table' is not in the Learn supported-tables list" }
        continue
      }
      $types = Get-QueryTypes -Query $text
      if ($table -eq 'resourcechanges') {
        # Type literals are the changed (target) resource types, and properties.* is the change record, not the target resource schema.
        foreach ($t in $types) {
          $listed = @($argTables.Keys | Where-Object { $argTables[$_].Contains($t) })
          if ($listed) { & $add 'ARG-type' $wbName "$($q.Name): $t" 'OK' "target type, listed under: $($listed -join ', ')" }
          else { & $add 'ARG-type' $wbName "$($q.Name): $t" 'FAIL' 'target type is not listed under any Learn table' }
        }
        $changeKeys = @(Get-ChangeMapKeyLiterals -Query $text)
        foreach ($pth in (Get-QueryPropertyPaths -Query $text | Where-Object { -not $_.InLiteral -or $_.Text -cin $changeKeys } | Sort-Object Text, Unparsed -Unique -CaseSensitive)) {
          $src = Get-SourceNote -PathText $pth.Text -Types @('resourcechanges')
          if (-not $src -and $pth.Text -cin $changeKeys) {
            $settingSource = Get-SourceNote -PathText $pth.Text -Types $types
            if ($settingSource) { $src = "$settingSource. Compared as a change-map key, not guaranteed to appear in history." }
          }
          if ($src) { & $add 'Property' $wbName "$($q.Name): $($pth.Text)" 'DOCUMENTED' $src }
          else { & $add 'Property' $wbName "$($q.Name): $($pth.Text)" 'UNVERIFIED' 'no matching public evidence for this change-record path or key' }
        }
        continue
      }
      $mentioned = @($argTables.Keys | Where-Object { $text -match "(?i)(?<![\w.])$_(?![\w.])" })
      foreach ($t in $types) {
        $listed = @($mentioned | Where-Object { $argTables[$_].Contains($t) })
        if ($listed) { & $add 'ARG-type' $wbName "$($q.Name): $t" 'OK' ($listed -join ', ') }
        else { & $add 'ARG-type' $wbName "$($q.Name): $t" 'FAIL' "not listed under: $($mentioned -join ', ')" }
      }

      $covered = @($types | Where-Object { $script:TypeMap.ContainsKey($_) })
      $uncovered = @($types | Where-Object { -not $script:TypeMap.ContainsKey($_) -and $_ -match 'microsoft\.(advisor|policyinsights|authorization|resources)/' })
      $other = @($types | Where-Object { -not $script:TypeMap.ContainsKey($_) -and $_ -notin $uncovered })
      $statusRank = @{ Found = 3; CaseOnly = 2; Freeform = 1 }
      foreach ($pth in (Get-QueryPropertyPaths -Query $text | Where-Object { -not $_.InLiteral } | Sort-Object Text, Unparsed -Unique -CaseSensitive)) {
        if ($pth.Unparsed) {
          & $add 'Property' $wbName "$($q.Name): $($pth.Text)" 'UNVERIFIED' 'syntax not analyzed beyond this point (e.g. a numeric/variable array index)'
          continue
        }
        $foundIn = [Collections.Generic.List[string]]::new(); $best = $null; $tracks = @(); $anyUnknown = $false
        foreach ($t in $covered) {
          $svc, $defName = $script:TypeMap[$t]
          foreach ($spec in $specs[$svc]) {
            $def = Find-Definition -Spec $spec -Name $defName
            if (-not $def) { continue }
            $r = Find-SchemaPath -Root $def.Schema -File $def.File -Spec $spec -Segments $pth.Segments
            if ($r.Status -in 'Found', 'CaseOnly', 'Freeform') {
              $foundIn.Add("$t@$($spec.Version)"); $tracks += $spec.Track
              if (-not $best -or $statusRank[$r.Status] -gt $statusRank[$best.Status]) { $best = $r }
            } elseif ($r.Status -eq 'Unknown') { $anyUnknown = $true }
          }
        }
        $src = Get-SourceNote -PathText $pth.Text -Types $types
        if ($foundIn.Count) {
          $st = switch ($best.Status) { 'Found' { 'OK' } 'CaseOnly' { 'WARN' } 'Freeform' { if ($src) { 'DOCUMENTED' } else { 'FREEFORM' } } }
          $note = if ($best.Status -eq 'CaseOnly') { 'case differs from spec; ' } else { '' }
          $uniqueTracks = @($tracks | Select-Object -Unique)
          if ($uniqueTracks -notcontains 'stable') { $note += 'only in preview spec; ' }
          if ($st -eq 'DOCUMENTED') { $note += "$src; " }
          $matchedTypes = @($foundIn | ForEach-Object { ($_ -split '@')[0] } | Select-Object -Unique)
          if ($covered.Count -gt 1 -and $matchedTypes.Count -lt $covered.Count -and $st -in 'OK', 'WARN') {
            # The query mixes multiple covered resource types (e.g. a join); this property only resolves against
            # some of them, so we cannot statically confirm which table/alias it actually came from.
            & $add 'Property' $wbName "$($q.Name): $($pth.Text)" 'UNVERIFIED' ("query covers multiple types ($($covered -join ', ')); only $($matchedTypes -join ', ') declare this property and its source cannot be confirmed statically; " + $note + (($foundIn | Select-Object -Unique) -join ', '))
          } else {
            & $add 'Property' $wbName "$($q.Name): $($pth.Text)" $st ($note + (($foundIn | Select-Object -Unique) -join ', '))
          }
        } elseif ($uncovered -or $other -or -not $covered) {
          if ($src) { & $add 'Property' $wbName "$($q.Name): $($pth.Text)" 'DOCUMENTED' $src }
          else {
            & $add 'Property' $wbName "$($q.Name): $($pth.Text)" 'UNVERIFIED' "type(s) not covered by the specs: $((@($uncovered) + @($other)) -join ', ')"
          }
        } elseif ($anyUnknown) {
          & $add 'Property' $wbName "$($q.Name): $($pth.Text)" 'UNVERIFIED' "a schema `$ref could not be resolved for $($covered -join ', '); existence cannot be confirmed"
        } else {
          & $add 'Property' $wbName "$($q.Name): $($pth.Text)" 'FAIL' "not found in spec for $($covered -join ', ')"
        }
      }

      foreach ($chk in (Get-QueryEnumChecks -Query $text | Sort-Object Path, Literal, CaseSensitive -Unique -CaseSensitive)) {
        $segs = $chk.Path -split '\.'
        $enum = @()
        $enumTypes = @()
        foreach ($t in $covered) {
          $svc, $defName = $script:TypeMap[$t]
          foreach ($spec in $specs[$svc]) {
            $def = Find-Definition -Spec $spec -Name $defName
            if (-not $def) { continue }
            $r = Find-SchemaPath -Root $def.Schema -File $def.File -Spec $spec -Segments $segs
            if ($r.Status -in 'Found', 'CaseOnly') {
              $values = @(Get-EnumValues -Leaf $r.Leaf)
              if ($values.Count) { $enum += $values; $enumTypes += $t }
            }
          }
        }
        $enum = @($enum | Select-Object -Unique)
        # A case-sensitive KQL comparison (==, !=, bare "in") must match the enum's exact case; a case-insensitive
        # one (=~, !~, in~, or tolower()/toupper() on the key) does not, so use case-sensitive membership only then.
        $literalMissing = if ($chk.CaseSensitive) { $chk.Literal -cnotin $enum } else { $chk.Literal -notin $enum }
        if ($enum.Count -and $literalMissing) {
          # Missing-value sentinels are not official enum members.
          if ("$($chk.Path)=$($chk.Literal)" -in $script:DefensiveLiterals) {
            & $add 'Value' $wbName "$($q.Name): $($chk.Path) = '$($chk.Literal)'" 'DEFENSIVE' "missing-value sentinel, not in spec enum: $($enum -join ', ')"
          } elseif ($chk.Path -eq 'properties.status' -and $chk.Literal -eq 'Expired' -and
                    @($enumTypes | Where-Object { $_ -ne 'microsoft.hybridcompute/machines' }).Count -eq 0) {
            & $add 'Value' $wbName "$($q.Name): $($chk.Path) = '$($chk.Literal)'" 'DOCUMENTED' 'Arc machine status used in ARG, outside the typed REST enum: https://learn.microsoft.com/azure/azure-arc/servers/resource-graph-samples#list-arc-enabled-servers-not-running-latest-released-agent-version'
          } else {
            & $add 'Value' $wbName "$($q.Name): $($chk.Path) = '$($chk.Literal)'" 'WARN' "not in spec enum (open enum or derived label): $($enum -join ', ')"
          }
        }
      }
    }
  }
  ,$findings
}

function Get-PropertyAccessExpression {
  # Rebuilds a KQL property access from its segments, e.g. for properties['foo.bar'] the segment 'foo.bar' is a
  # single bracket-quoted key and must stay bracketed; re-joining segments with '.' would reconstruct the wrong
  # (nested) path. Only segments that are themselves valid bare identifiers use dot notation.
  param([string[]]$Segments)
  $expr = $Segments[0]
  for ($i = 1; $i -lt $Segments.Count; $i++) {
    $seg = $Segments[$i]
    if ($seg -match '^[A-Za-z_]\w*$') { $expr += ".$seg" }
    else { $expr += "['$($seg -replace "'", "''")']" }
  }
  $expr
}

function Invoke-LiveCheck {
  param([string[]]$Workbooks, [string[]]$Subs)
  $out = [Collections.Generic.List[object]]::new()
  $specs = Get-AllSpecs
  $byType = @{}
  foreach ($wbPath in $Workbooks) {
    foreach ($q in (Get-WorkbookQueries -Path $wbPath).Queries) {
      if ($q.Query.Trim().StartsWith('{')) { continue }
      $types = Get-QueryTypes -Query $q.Query | Where-Object { $script:TypeMap.ContainsKey($_) }
      $paths = Get-QueryPropertyPaths -Query $q.Query
      foreach ($t in $types) {
        foreach ($p in $paths) {
          if (-not $byType.ContainsKey($t)) { $byType[$t] = @{} }
          if (-not $byType[$t].ContainsKey($p.Text) -and (Test-TypePath -Type $t -Segments $p.Segments -Specs $specs)) { $byType[$t][$p.Text] = $p.Segments }
        }
      }
    }
  }
  foreach ($t in $byType.Keys) {
    $segList = @($byType[$t].Keys | Sort-Object)
    if (-not $segList) { continue }
    $cols = for ($i = 0; $i -lt $segList.Count; $i++) { "c$i=countif(isnotnull($(Get-PropertyAccessExpression -Segments $byType[$t][$segList[$i]])))" }
    $query = "resources | where type =~ '$t' | summarize total=count(), $($cols -join ', ')"
    $result = Invoke-ArcGraphQuery -Query $query -Subs $Subs -RowLimit 1
    if ($result.Truncated -or $result.Rows.Count -ne 1 -or $null -eq $result.Rows[0].total) {
      throw "Incomplete ARG field-population check for $t."
    }
    $row = $result.Rows[0]
    for ($i = 0; $i -lt $segList.Count; $i++) {
      $n = $row."c$i"
      if ($null -eq $n -or $n -lt 0 -or $n -gt $row.total) { throw "Missing or invalid population count for $t / $($segList[$i])." }
      $note = if ($row.total -gt 0 -and $n -eq 0) { 'never populated in this tenant' } else { '' }
      $out.Add([pscustomobject]@{ Type = $t; Path = $segList[$i]; Total = $row.total; Populated = $n; Note = $note })
    }
    Start-Sleep -Milliseconds 500
  }
  $out
}

if ($MyInvocation.InvocationName -ne '.') {
  if (-not $WorkbookPath) {
    # Default scope: the Arc workbooks, English and Portuguese editions. azure-security-posture-and-exposure
    # uses a different naming scheme and its own validation pipeline (Test-PosturePackage.Tests.ps1,
    # Export-AzureWorkbookData self-test) - its ARM/ARG surface is not modeled by $script:TypeMap, so it is
    # intentionally out of scope here.
    $workbooksDir = Join-Path $PSScriptRoot '..\workbooks'
    $WorkbookPath = @(Get-ChildItem $workbooksDir -Filter '*-workbook.json' | ForEach-Object FullName) +
                    @(Get-ChildItem $workbooksDir -Filter '*-workbook-pt-br.json' | ForEach-Object FullName)
  }
  $findings = Invoke-ContractCheck -Workbooks $WorkbookPath
  $summary = $findings | Group-Object Layer, Status | Sort-Object Name | ForEach-Object { [pscustomobject]@{ Layer_Status = $_.Name; Count = $_.Count } }
  $summary | Format-Table -AutoSize | Out-String | Write-Host
  $bad = @($findings | Where-Object { $_.Status -in 'FAIL', 'WARN', 'UNVERIFIED' })
  foreach ($b in $bad) { Write-Host ("{0,-10} {1,-10} {2,-28} {3} | {4}" -f $b.Status, $b.Layer, $b.Workbook, $b.Item, $b.Detail) -ForegroundColor $(if ($b.Status -eq 'FAIL') { 'Red' } else { 'Yellow' }) }
  $liveRows = $null
  if ($Live) {
    $liveRows = Invoke-LiveCheck -Workbooks $WorkbookPath -Subs $Subscriptions
    foreach ($r in $liveRows) { Write-Host ("{0} | {1} | total={2} populated={3} {4}" -f $r.Type, $r.Path, $r.Total, $r.Populated, $r.Note) }
  }

  if ($ReportPath) {
    $md = [Collections.Generic.List[string]]::new()
    $md.Add('# Contract report'); $md.Add('')
    $md.Add("Run date: $(Get-Date -Format 'yyyy-MM-dd'). Specs: HybridCompute $HybridComputeVersion; AzureArcData $($ArcDataVersions -join ', '); SqlVirtualMachine $SqlVirtualMachineVersion; ARG tables: Learn supported-tables-resources."); $md.Add('')
    $md.Add('| Layer | Status | Count |'); $md.Add('| --- | --- | --- |')
    foreach ($g in ($findings | Group-Object Layer, Status | Sort-Object Name)) { $l, $s = $g.Name -split ', '; $md.Add("| $l | $s | $($g.Count) |") }
    $md.Add(''); $md.Add('| Status | Layer | Workbook | Item | Detail |'); $md.Add('| --- | --- | --- | --- | --- |')
    foreach ($f in ($findings | Sort-Object Status, Layer, Workbook, Item)) { $md.Add("| $($f.Status) | $($f.Layer) | $($f.Workbook) | $(($f.Item -replace '\|','/')) | $(($f.Detail -replace '\|','/')) |") }
    if ($liveRows) { $md.Add(''); $md.Add('| Type | Path | Total | Populated | Note |'); $md.Add('| --- | --- | --- | --- | --- |'); foreach ($l in $liveRows) { $md.Add("| $($l.Type) | $($l.Path) | $($l.Total) | $($l.Populated) | $($l.Note) |") } }
    [IO.File]::WriteAllText($ReportPath, (($md -join "`n") + "`n"), [Text.UTF8Encoding]::new($false))
    Write-Host "Report: $ReportPath"
  }
  $fails = @($findings | Where-Object Status -eq 'FAIL').Count
  Write-Host ("Contract check: {0} FAIL, {1} WARN, {2} UNVERIFIED, {3} DOCUMENTED, {4} OK/FREEFORM, {5} DEFENSIVE" -f $fails, @($findings | Where-Object Status -eq 'WARN').Count, @($findings | Where-Object Status -eq 'UNVERIFIED').Count, @($findings | Where-Object Status -eq 'DOCUMENTED').Count, @($findings | Where-Object { $_.Status -in 'OK', 'FREEFORM' }).Count, @($findings | Where-Object Status -eq 'DEFENSIVE').Count)
  if ($fails) { exit 1 }
}
