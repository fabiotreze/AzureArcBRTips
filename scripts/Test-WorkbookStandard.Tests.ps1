#Requires -Version 7.0
<#
.SYNOPSIS
  Offline checks of the visual and text standard for the four workbooks (no Azure, no network, no Pester).
  Verificacoes offline do padrao visual e de texto dos quatro workbooks (sem Azure, sem rede, sem Pester).
.DESCRIPTION
  Applies the "Visual and text standard" of .github/copilot-instructions.md to the three Arc projects
  (one workbook JSON and ARM template per edition) and to the newest Azure Security Posture and Exposure
  pair (one JSON and one template per language):
  - no own priority scale (red/orange/green circle emoji, PriorityNum);
  - icon rules use official icon names only (no numeric 1-4 icons, no Sev* on our own labels);
  - non-blue palettes only where scripts/WorkbookStandard.Allowlist.json lists them;
  - the selection marker column on every grid that exports a parameter;
  - no "EN / PT" titles, tab labels, parameter labels or no-data messages;
  - always-visible header with the single name and footer with the independence sentence and the AI notice;
  - formatters bound to columns the query emits (best effort: final project clause, identifier present in the query);
  - guides: H1 with the single name, AI notice and independence sentence at the top, "Current version" line;
    CHANGELOG H1 and top heading "## X.Y.Z - YYYY-MM-DD" (em dash); in-workbook history row;
  - templates: single name, contentVersion X.Y.Z.0, below 2,000,000 bytes, serializedData equal to the corresponding workbook JSON;
  - UTF-8 without BOM, LF; no Learn /en-us/ links in Portuguese artifacts; no retired names outside CHANGELOG history.
  Accented and non-ASCII text is written with \u escapes so the result does not depend on the console encoding.
.EXAMPLE
  pwsh -NoProfile -File .\scripts\Test-WorkbookStandard.Tests.ps1
#>
$ErrorActionPreference = 'Stop'

$script:pass = 0; $script:fail = 0
function Assert-True([bool]$Condition, [string]$Name, [string]$Detail = '') {
  if ($Condition) { $script:pass++; Write-Host "PASS $Name" }
  else { $script:fail++; Write-Host ("FAIL $Name" + $(if ($Detail) { " : $Detail" } else { '' })) }
}
function U([string]$Text) { [regex]::Unescape($Text) }

$root = Split-Path -Parent $PSScriptRoot
$utf8 = [Text.UTF8Encoding]::new($false, $true)
function Get-LfText([string]$Path) { [IO.File]::ReadAllText($Path, $utf8).Replace("`r`n", "`n") }
function Test-Bom([string]$Path) {
  $b = [IO.File]::ReadAllBytes($Path)
  $b.Length -ge 3 -and $b[0] -eq 239 -and $b[1] -eq 187 -and $b[2] -eq 191
}

$notice = @{
  AiEN       = 'Created with AI assistance; AI-generated content may be inaccurate. Review the results before you share or use them. Whoever uses the results is responsible for analyzing them and for where and how they are used.'
  AiPT       = U 'Conte\u00fado criado com assist\u00eancia de IA; o conte\u00fado gerado por IA pode conter imprecis\u00f5es. Revise os resultados antes de compartilhar ou usar. A an\u00e1lise dos resultados, o destino e a forma de uso s\u00e3o responsabilidade de quem os utiliza.'
  IndEN      = 'Independent project, not affiliated with or endorsed by Microsoft.'
  IndPT      = U 'Projeto independente, n\u00e3o afiliado nem endossado pela Microsoft.'
  IdealEN    = 'Ideal = initial reference for review; confirm in the Microsoft Learn documentation before deciding.'
  IdealPT    = U 'Ideal = refer\u00eancia inicial para revis\u00e3o; confirme na documenta\u00e7\u00e3o do Microsoft Learn antes de decidir.'
  ReadOnlyEN = 'read-only queries'
  ReadOnlyPT = 'consultas somente leitura'
}
$emDash = U '\u2014'
$marker = U '\u25b8'
$ownScale = @(0x1F534, 0x1F7E0, 0x1F7E2 | ForEach-Object { [char]::ConvertFromUtf32($_) }) + 'PriorityNum'
$iconNames = @('success', 'warning', 'info', 'critical', 'error', 'unknown', 'pending', 'Blank', 'transparent')
$retiredNames = @('Arc Agent Support Workbook', 'Agent Version Compliance', 'PAYG Readiness Workbook', 'SQL Server enabled by Azure Arc - PAYG Readiness',
  'Azure Arc SQL - Resource Reconciliation', (U 'Azure \u2014 Security Posture and Exposure'), (U 'Azure \u2014 Postura de seguran\u00e7a e exposi\u00e7\u00e3o'),
  (U 'Azure \u2014 Postura de Seguran\u00e7a e Exposi\u00e7\u00e3o'))
$allow = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'WorkbookStandard.Allowlist.json') -Raw -Encoding utf8 | ConvertFrom-Json
$allowedPalettes = @{}
foreach ($entry in $allow.palettes) { $allowedPalettes["$($entry.project)|$($entry.item)|$($entry.column)|$($entry.palette)"] = $true }
function Test-PaletteFlagged([string]$Palette, [string]$Key) {
  $Palette -and $Palette -ne 'blue' -and -not $allowedPalettes.ContainsKey($Key)
}
Assert-True (Test-PaletteFlagged 'green' 'synthetic-project|synthetic-item|synthetic-column|green') 'a non-blue, non-allowlisted palette (e.g. green) is flagged even though its name has no red/orange/yellow substring'
Assert-True (-not (Test-PaletteFlagged 'blue' 'synthetic-project|synthetic-item|synthetic-column|blue')) 'blue is never flagged'
Assert-True (-not (Test-PaletteFlagged '' 'synthetic-project|synthetic-item|synthetic-column|')) 'a formatter with no palette set is not flagged'
$bilingualAllowed = @($allow.bilingualLabels)
$changelogExceptions = @($allow.changelogBilingualExceptions)

function Get-Items($Items, [object[]]$Conditions = @(), [bool]$Top = $true) {
  foreach ($item in $Items) {
    $own = @(if ($item.conditionalVisibilities) { $item.conditionalVisibilities } elseif ($item.conditionalVisibility) { $item.conditionalVisibility })
    $all = @($Conditions) + $own
    [pscustomobject]@{ Item = $item; Conditions = $all; Top = $Top }
    if ($item.type -eq 12) { Get-Items $item.content.items $all $false }
  }
}
function Get-Formatters($Item) {
  foreach ($f in @($Item.content.gridSettings.formatters)) { if ($f) { [pscustomobject]@{ Column = [string]$f.columnMatch; Formatter = $f } } }
  foreach ($key in 'titleContent', 'leftContent', 'rightContent', 'subtitleContent', 'secondaryContent') {
    $t = $Item.content.tileSettings.$key
    if ($t) { [pscustomobject]@{ Column = $(if ($t.columnMatch) { [string]$t.columnMatch } else { "tile-$key" }); Formatter = $t } }
  }
}
function Test-Bilingual([string]$Text) {
  if (-not $Text -or $bilingualAllowed -ccontains $Text) { return $false }
  $parts = $Text -split ' / '
  if ($parts.Count -ne 2) { return $false }
  $left = $parts[0].TrimEnd(); $right = $parts[1].TrimStart()
  if ($left.EndsWith('}') -or $right.StartsWith('{')) { return $false }
  if ([regex]::Matches($left, '\(').Count -gt [regex]::Matches($left, '\)').Count) { return $false }
  ($left -cmatch '\p{L}$') -and ($right -cmatch '^\p{L}')
}
function Split-TopLevel([string]$Body) {
  $out = [Collections.Generic.List[string]]::new(); $depth = 0; $current = [Text.StringBuilder]::new()
  foreach ($ch in $Body.ToCharArray()) {
    if ('([{'.Contains($ch)) { $depth++ } elseif (')]}'.Contains($ch)) { $depth-- }
    if ($ch -eq ',' -and $depth -eq 0) { $out.Add($current.ToString()); [void]$current.Clear() } else { [void]$current.Append($ch) }
  }
  $out.Add($current.ToString())
  , $out
}
# Best effort: columns of the last "project" when only row filters, ordering, extend, project-away or project-rename follow it.
function Get-ProjectedColumns([string]$Query) {
  if ($Query.TrimStart().StartsWith('{')) { return $null }
  $bare = [regex]::Replace($Query, '''(?:\\.|[^''\\])*''|"(?:\\.|[^"\\])*"', "''")
  $parts = [regex]::Split($bare, '\n\s*\|')
  $last = -1
  for ($i = 0; $i -lt $parts.Count; $i++) { if ($parts[$i] -cmatch '^\s*project\s') { $last = $i } }
  if ($last -lt 0) { return $null }
  $namePattern = '^\[?["'']?([A-Za-z_]\w*)["'']?\]?\s*(=|$)'
  $names = [Collections.Generic.List[string]]::new()
  foreach ($column in (Split-TopLevel ($parts[$last] -creplace '^\s*project\s', ''))) {
    $m = [regex]::Match($column.Trim(), $namePattern)
    if (-not $m.Success) { return $null }
    $names.Add($m.Groups[1].Value)
  }
  for ($i = $last + 1; $i -lt $parts.Count; $i++) {
    if ($parts[$i] -cmatch '^\s*(order|sort|top|take|limit|where)\b') { continue }
    $m = [regex]::Match($parts[$i], '^\s*(extend|project-away|project-rename)\s(.*)$', 'Singleline')
    if (-not $m.Success) { return $null }
    foreach ($column in (Split-TopLevel $m.Groups[2].Value)) {
      $column = $column.Trim()
      if ($m.Groups[1].Value -ceq 'project-away') {
        if ($column -cnotmatch '^[A-Za-z_]\w*$') { return $null }
        [void]$names.Remove($column)
      } else {
        $n = [regex]::Match($column, $namePattern)
        if (-not $n.Success -or $n.Groups[2].Value -ne '=') { return $null }
        if ($m.Groups[1].Value -ceq 'project-rename') { [void]$names.Remove($column.Split('=', 2)[1].Trim()) }
        if (-not $names.Contains($n.Groups[1].Value)) { $names.Add($n.Groups[1].Value) }
      }
    }
  }
  , $names
}

function Test-Workbook([string]$Project, [string]$Name, [string]$Path, [string[]]$Languages, [string]$Version) {
  $label = Split-Path -Leaf $Path
  $raw = Get-LfText $Path
  $workbook = $raw | ConvertFrom-Json -Depth 200
  $entries = @(Get-Items $workbook.items)

  $scale = @($ownScale | Where-Object { $raw.Contains($_) })
  Assert-True ($scale.Count -eq 0) "${label}: no own priority scale (circle emoji, PriorityNum)" ($scale -join ', ')

  $badIcons = @(); $badPalettes = @(); $noMarker = @(); $bilingual = @(); $unbound = @()
  foreach ($entry in $entries) {
    $item = $entry.Item; $content = $item.content
    foreach ($f in @(Get-Formatters $item)) {
      $options = $f.Formatter.formatOptions
      if ($options.thresholdsOptions -eq 'icons') {
        foreach ($rule in @($options.thresholdsGrid)) {
          if ($rule -and [string]$rule.representation -cnotin $iconNames) { $badIcons += "$($item.name)/$($f.Column)=$($rule.representation)" }
        }
      }
      $palette = [string]$options.palette
      if (Test-PaletteFlagged $palette "$Project|$($item.name)|$($f.Column)|$palette") {
        $badPalettes += "$($item.name)/$($f.Column)=$palette"
      }
    }
    if ($item.type -eq 3 -and ($content.exportParameterName -or $content.exportedParameters) -and
        (-not $content.visualization -or $content.visualization -eq 'table')) {
      $hasMarker = @(@($content.gridSettings.formatters) | Where-Object { $_ } | ForEach-Object { @($_.formatOptions.thresholdsGrid) } |
        Where-Object { $_ -and ([string]$_.text).Contains($marker) }).Count
      if (-not $hasMarker) { $noMarker += $item.name }
    }
    $labels = @($content.title, $content.noDataMessage, $content.gridSettings.noDataMessage) +
      @(@($content.links) | Where-Object { $_ } | ForEach-Object { $_.linkLabel }) +
      @(@($content.parameters) | Where-Object { $_ } | ForEach-Object { $_.label })
    foreach ($text in $labels) { if (Test-Bilingual ([string]$text)) { $bilingual += [string]$text } }
    if ($item.type -eq 3 -and $content.query -and $content.queryType -in @($null, 0, 1)) {
      $query = [string]$content.query
      $columns = Get-ProjectedColumns $query
      $plain = -not ($query.TrimStart().StartsWith('{') -or $query -cmatch 'bag_unpack|evaluate|pivot')
      foreach ($f in @($content.gridSettings.formatters)) {
        if (-not $f) { continue }
        $column = [string]$f.columnMatch
        if ($column -cmatch '^[A-Za-z_]\w*$') {
          if (($null -ne $columns -and -not $columns.Contains($column)) -or
              ($plain -and $query -cnotmatch ('(?<![\w$])' + [regex]::Escape($column) + '(?!\w)'))) { $unbound += "$($item.name)/$column" }
        } elseif ($null -ne $columns -and $column) {
          try { $rx = [regex]::new($column) } catch { continue }
          if (-not @($columns | Where-Object { $rx.IsMatch($_) }).Count) { $unbound += "$($item.name)/$column" }
        }
      }
    }
  }
  Assert-True ($badIcons.Count -eq 0) "${label}: icon rules use official icon names only" (($badIcons | Select-Object -First 10) -join '; ')
  Assert-True ($badPalettes.Count -eq 0) "${label}: non-blue palettes only where the allowlist lists them" (($badPalettes | Select-Object -First 10) -join '; ')
  Assert-True ($noMarker.Count -eq 0) "${label}: every grid that exports a parameter has the selection marker column" ($noMarker -join ', ')
  Assert-True ($bilingual.Count -eq 0) "${label}: no 'EN / PT' titles, tab labels, parameter labels or no-data messages" (($bilingual | Select-Object -First 5) -join ' | ')
  Assert-True ($unbound.Count -eq 0) "${label}: formatters bind to columns the query emits (best effort)" (($unbound | Select-Object -First 10) -join ', ')

  foreach ($language in $Languages) {
    $visible = @($entries | Where-Object {
        $_.Top -and $_.Item.type -eq 1 -and -not @($_.Conditions | Where-Object { $_.parameterName -ne 'Language' -or $_.value -ne $language }).Count })
    $footer = @($visible | Where-Object { $_.Item.content.json.Contains($notice["Ai$language"]) -and $_.Item.content.json.Contains($notice["Ind$language"]) })
    Assert-True ($footer.Count -ge 1) "${label} ($language): always-visible footer with the independence sentence and the AI notice"
    $header = @($visible | Where-Object { $_.Item.content.json.Contains($Name) -and $_.Item.content.json.Contains($notice["ReadOnly$language"]) })
    Assert-True ($header.Count -ge 1) "${label} ($language): always-visible header with '$Name' and '$($notice["ReadOnly$language"])'"
    if ($raw.Contains('(ideal:')) {
      Assert-True ($raw.Contains($notice["Ideal$language"])) "${label} ($language): '(ideal: ...)' columns come with the ideal sentence"
    }
  }
  if ($Project -ne 'azure-security-posture-and-exposure') {
    $row = "(?m)^\|\s*v?$([regex]::Escape($Version))\s*\|"
    Assert-True (@($entries | Where-Object { $_.Item.type -eq 1 -and $_.Item.content.json -match $row }).Count -ge 1) "${label}: in-workbook history has a row for $Version"
    Assert-True (-not $raw.Contains('learn.microsoft.com/en-us/')) "${label}: Learn links without /en-us/"
  }
  , $raw
}

function Test-Template([string]$Path, [string]$Name, [string]$Version, [string]$Expected) {
  $label = Split-Path -Leaf $Path
  $text = Get-LfText $Path
  $template = $text | ConvertFrom-Json -Depth 200
  $resource = @($template.resources | Where-Object { [string]$_.type -ieq 'microsoft.insights/workbooks' }) | Select-Object -First 1
  Assert-True ([string]$template.parameters.workbookDisplayName.defaultValue -ceq $Name) "${label}: workbookDisplayName is '$Name'" ([string]$template.parameters.workbookDisplayName.defaultValue)
  Assert-True ([string]$template.contentVersion -ceq "$Version.0") "${label}: contentVersion is $Version.0" ([string]$template.contentVersion)
  $size = ([IO.FileInfo]$Path).Length
  Assert-True ($size -lt 2000000) "${label}: below 2,000,000 bytes" "$size bytes"
  $serialized = if ($resource) { ([string]$resource.properties.serializedData).Replace("`r`n", "`n") } else { '' }
  Assert-True ($serialized -ceq $Expected) "${label}: serializedData equals the workbook JSON"
}

function Test-Docs([string]$Folder, [string]$Name, [string]$Version) {
  $dir = Join-Path $root "workbooks/$Folder"
  foreach ($guide in @(@{ File = 'README.md'; Lang = 'EN'; Line = 'Current version' }, @{ File = 'README.pt-BR.md'; Lang = 'PT'; Line = (U 'Vers\u00e3o atual') })) {
    $path = Join-Path $dir $guide.File
    $text = Get-LfText $path
    $lines = $text.Split("`n")
    $head = ($lines | Select-Object -First 12) -join "`n"
    Assert-True ($lines[0] -ceq "# $Name") "$Folder/$($guide.File): H1 is the single name" $lines[0]
    Assert-True ($head.Contains($notice["Ai$($guide.Lang)"]) -and $head.Contains($notice["Ind$($guide.Lang)"])) "$Folder/$($guide.File): AI notice and independence sentence at the top"
    $m = [regex]::Match($head, "\*\*$([regex]::Escape($guide.Line)):?\*{0,2}\s*(\d+\.\d+\.\d+)")
    Assert-True ($m.Success -and $m.Groups[1].Value -eq $Version) "$Folder/$($guide.File): '$($guide.Line)' line is $Version" $m.Groups[1].Value
    if ($text.Contains('(ideal')) {
      Assert-True ($text.Replace('**', '').Contains($notice["Ideal$($guide.Lang)"])) "$Folder/$($guide.File): ideal sentence present"
    }
    if ($guide.Lang -eq 'PT') { Assert-True (-not $text.Contains('learn.microsoft.com/en-us/')) "$Folder/$($guide.File): Learn links without /en-us/" }
    Assert-True (-not (Test-Bom $path) -and -not [IO.File]::ReadAllText($path).Contains("`r")) "$Folder/$($guide.File): UTF-8 without BOM, LF"
    $words = [regex]::Matches($text, '\S+').Count
    Assert-True ($words -le 1500) "$Folder/$($guide.File): at most 1,500 words" "$words whitespace-delimited tokens"
  }
  $changelog = Join-Path $dir 'CHANGELOG.md'
  $lines = (Get-LfText $changelog).Split("`n")
  Assert-True ($lines[0] -ceq "# Changelog $emDash $Name") "$Folder/CHANGELOG.md: H1 is '# Changelog - $Name' (em dash)" $lines[0]
  $top = @($lines | Select-Object -First 8 | Where-Object { $_ -like '## *' }) | Select-Object -First 1
  Assert-True ([string]$top -cmatch "^## $([regex]::Escape($Version)) $emDash \d{4}-\d{2}-\d{2}$") "$Folder/CHANGELOG.md: top heading is '## $Version - YYYY-MM-DD' within 8 lines" ([string]$top)
  Test-ChangelogBilingual $Folder $changelog
  foreach ($ref in @(@{ File = 'REFERENCES.md'; Lang = 'EN' }, @{ File = 'REFERENCES.pt-BR.md'; Lang = 'PT' })) {
    $refPath = Join-Path $dir $ref.File
    if (Test-Path -LiteralPath $refPath) {
      $refText = Get-LfText $refPath
      if ($ref.Lang -eq 'PT') { Assert-True (-not $refText.Contains('learn.microsoft.com/en-us/')) "$Folder/$($ref.File): Learn links without /en-us/" }
      Assert-True (-not (Test-Bom $refPath) -and -not [IO.File]::ReadAllText($refPath).Contains("`r")) "$Folder/$($ref.File): UTF-8 without BOM, LF"
    }
  }
}

function Test-ChangelogBilingual([string]$Folder, [string]$ChangelogPath) {
  $text = Get-LfText $ChangelogPath
  $sections = [regex]::Split($text, '(?m)^## ') | Select-Object -Skip 1
  $missing = @()
  foreach ($section in $sections) {
    $version = ($section -split '\s', 2)[0]
    if (-not $section.Contains((U 'Portugu\u00eas'))) {
      $isException = @($changelogExceptions | Where-Object { $_.project -eq $Folder -and $_.version -eq $version }).Count -gt 0
      if (-not $isException) { $missing += "$Folder $version" }
    }
  }
  Assert-True ($missing.Count -eq 0) "$Folder/CHANGELOG.md: every non-grandfathered entry has Portuguese text" (($missing | Select-Object -First 5) -join '; ')
}

# ---------- Arc workbooks (independent workbook and template per edition) ----------
$arc = [ordered]@{
  'arc-agent-support'               = 'Azure Arc Connected Machine Agent Versions'
  'arc-sql-payg-readiness'          = 'Azure Arc SQL Server PAYG Readiness'
  'arc-sql-resource-reconciliation' = 'Azure Arc SQL Resource Reconciliation'
}
$checked = @()
foreach ($project in $arc.Keys) {
  $name = $arc[$project]
  $workbookPath = Join-Path $root "workbooks/$project-workbook.json"
  $ptWorkbookPath = Join-Path $root "workbooks/$project-workbook-pt-br.json"
  $enTemplate = Join-Path $root "templates/$project-azuredeploy.json"
  $ptTemplate = Join-Path $root "templates/$project-pt-br-azuredeploy.json"
  Assert-True ((Test-Path -LiteralPath $enTemplate) -and (Test-Path -LiteralPath $ptTemplate)) "${project}: templates $project-azuredeploy.json and $project-pt-br-azuredeploy.json exist"
  $version = [string](Get-Content -LiteralPath $enTemplate -Raw -Encoding utf8 | ConvertFrom-Json -Depth 200).contentVersion -replace '\.0$', ''
  $raw = Test-Workbook $project $name $workbookPath @('EN') $version
  $ptRaw = Test-Workbook $project $name $ptWorkbookPath @('PT') $version
  Test-Template $enTemplate $name $version $raw
  Test-Template $ptTemplate $name $version $ptRaw
  Test-Docs $project $name $version
  $checked += $workbookPath, $ptWorkbookPath, $enTemplate, $ptTemplate
}

# ---------- Azure Security Posture and Exposure (one JSON and one template per language, versioned names) ----------
$postureName = 'Azure Security Posture and Exposure'
$versions = @(Get-ChildItem -LiteralPath (Join-Path $root 'workbooks') -File | ForEach-Object {
    if ($_.Name -match '^azure-security-posture-and-exposure-workbook-v(\d+\.\d+\.\d+)-compact-(?:en-us|pt-br)\.json$') { [version]$Matches[1] } } |
  Sort-Object -Descending -Unique)
Assert-True ($versions.Count -ge 1) 'posture: versioned compact workbooks found'
if ($versions.Count) {
  $postureVersion = $versions[0].ToString()
  foreach ($pair in @(@{ Locale = 'en-us'; Lang = 'EN' }, @{ Locale = 'pt-br'; Lang = 'PT' })) {
    $workbookPath = Join-Path $root "workbooks/azure-security-posture-and-exposure-workbook-v$postureVersion-compact-$($pair.Locale).json"
    $templatePath = Join-Path $root "templates/azure-security-posture-and-exposure-v$postureVersion-$($pair.Locale)-azuredeploy.json"
    Assert-True ((Test-Path -LiteralPath $workbookPath) -and (Test-Path -LiteralPath $templatePath)) "posture $($pair.Locale): workbook and template v$postureVersion exist"
    if (-not ((Test-Path -LiteralPath $workbookPath) -and (Test-Path -LiteralPath $templatePath))) { continue }
    $raw = Test-Workbook 'azure-security-posture-and-exposure' $postureName $workbookPath @($pair.Lang) $postureVersion
    if ($pair.Lang -eq 'PT') { Assert-True (-not $raw.Contains('learn.microsoft.com/en-us/')) 'posture pt-br: Learn links without /en-us/' }
    Test-Template $templatePath $postureName $postureVersion $raw
    $checked += $workbookPath, $templatePath
  }
  Test-Docs 'azure-security-posture-and-exposure' $postureName $postureVersion
}

foreach ($file in $checked) {
  Assert-True (-not (Test-Bom $file) -and -not [IO.File]::ReadAllText($file).Contains("`r")) "UTF-8 without BOM, LF: $([IO.Path]::GetRelativePath($root, $file))"
}

# ---------- Root documents: AI notice, independence sentence, retired names, Portuguese Learn links ----------
$rootPt = Get-LfText (Join-Path $root 'README.md')
$rootEn = Get-LfText (Join-Path $root 'README.en-US.md')
$disclaimer = Get-LfText (Join-Path $root 'DISCLAIMER.md')
Assert-True ($rootPt.Contains($notice.AiPT) -and $rootPt.Contains($notice.IndPT)) 'README.md: AI notice and independence sentence (PT)'
Assert-True ($rootEn.Contains($notice.AiEN) -and $rootEn.Contains($notice.IndEN)) 'README.en-US.md: AI notice and independence sentence (EN)'
Assert-True ($disclaimer.Contains($notice.AiEN) -and $disclaimer.Contains($notice.AiPT) -and $disclaimer.Contains($notice.IndEN) -and $disclaimer.Contains($notice.IndPT)) 'DISCLAIMER.md: AI notice and independence sentence (EN and PT)'
Assert-True (-not $rootPt.Contains('learn.microsoft.com/en-us/')) 'README.md: Learn links without /en-us/'
foreach ($name in @($arc.Values) + $postureName) {
  Assert-True ($rootPt.Contains("[$name](") -and $rootEn.Contains("[$name](")) "catalogs list '$name'"
}
$catalogPattern = '(?m)^\|[^\r\n]+\]\(workbooks/(?<project>[^/]+)/README(?:\.pt-BR)?\.md\)[^\r\n]+?\| (?<created>\d{4}-\d{2}-\d{2}) \| \[(?<review>\d{4}-\d{2}-\d{2})\]\(workbooks/\k<project>/CHANGELOG\.md\) \|$'
$catalogs = @{}
foreach ($edition in @(@{ Lang = 'PT'; Text = $rootPt }, @{ Lang = 'EN'; Text = $rootEn })) {
  $catalogs[$edition.Lang] = @(foreach ($match in [regex]::Matches($edition.Text, $catalogPattern)) {
    $project = $match.Groups['project'].Value
    $logHead = [regex]::Match((Get-LfText (Join-Path $root "workbooks/$project/CHANGELOG.md")), '(?m)^## \d+\.\d+\.\d+ \u2014 (\d{4}-\d{2}-\d{2})$')
    $revision = $match.Groups['review'].Value
    Assert-True ($logHead.Success -and $revision -ceq $logHead.Groups[1].Value) "$($edition.Lang) catalog revision matches $project changelog"
    [pscustomobject]@{ Project = $project; Created = $match.Groups['created'].Value; Revision = $revision }
  })
  $rows = $catalogs[$edition.Lang]
  $expected = @($rows.Revision | Sort-Object -Descending)
  Assert-True ($rows.Count -eq ($arc.Count + 1) -and ($rows.Revision -join ',') -eq ($expected -join ',')) "$($edition.Lang) catalog dates are newest first"
}
Assert-True ((ConvertTo-Json -InputObject $catalogs.PT -Compress) -ceq (ConvertTo-Json -InputObject $catalogs.EN -Compress)) 'root catalogs agree on order and dates'
$current = @(Get-ChildItem -Path (Join-Path $root 'workbooks') -Recurse -File -Include '*.json', '*.md' | Where-Object Name -ne 'CHANGELOG.md') +
  @(Get-ChildItem -LiteralPath (Join-Path $root 'templates') -File -Filter '*.json') +
  @(Get-Item -LiteralPath (Join-Path $root 'README.md'), (Join-Path $root 'README.en-US.md'), (Join-Path $root 'DISCLAIMER.md'))
$stale = @(foreach ($file in $current) {
    $text = [IO.File]::ReadAllText($file.FullName, $utf8)
    foreach ($old in $retiredNames) { if ($text.Contains($old)) { "$([IO.Path]::GetRelativePath($root, $file.FullName)): $old" } }
  })
Assert-True ($stale.Count -eq 0) 'no retired project names outside CHANGELOG history' (($stale | Select-Object -First 10) -join '; ')

Write-Host "$script:pass passed, $script:fail failed."
if ($script:fail -gt 0) { exit 1 }
exit 0
