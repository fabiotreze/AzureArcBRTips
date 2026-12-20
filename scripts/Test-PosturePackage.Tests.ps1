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
  guide language. Console output uses ASCII markers only.
.EXAMPLE
  pwsh -NoProfile -File .\scripts\Test-PosturePackage.Tests.ps1
#>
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

# Text as stored in Git (LF). The exporter hashes the bytes of the file it reads; the reviewed hashes are of the
# LF form, so CRLF from a checkout with core.autocrlf=true is normalized here.
function Get-LfText([string]$Path) { [IO.File]::ReadAllText($Path, $utf8).Replace("`r`n", "`n") }
function Get-Sha256Hex([byte[]]$Bytes) { [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($Bytes)).ToLowerInvariant() }
function Test-Bom([string]$Path) {
  $b = [IO.File]::ReadAllBytes($Path)
  $b.Length -ge 3 -and $b[0] -eq 239 -and $b[1] -eq 187 -and $b[2] -eq 191
}
function Get-WorkbookItems($Items) {
  foreach ($item in $Items) {
    $item
    if ($item['type'] -eq 12 -and $item['content']) { Get-WorkbookItems $item['content']['items'] }
  }
}
function Get-NewestVersioned([string]$Dir, [string]$Pattern) {
  @(Get-ChildItem -LiteralPath $Dir -File | ForEach-Object {
      if ($_.Name -match $Pattern) { [pscustomobject]@{ Version = [version]$Matches[1]; Name = $_.Name; Path = $_.FullName } }
    } | Sort-Object Version -Descending)
}

$wbPattern = '^azure-security-posture-and-exposure-workbook-v(\d+\.\d+\.\d+)-compact-(?:en-us|pt-br)\.json$'
$workbooks = @(Get-NewestVersioned (Join-Path $root 'workbooks') $wbPattern)
if ($workbooks.Count -eq 0) { Write-Host 'FAIL no versioned Posture compact workbook found in workbooks/'; Write-Host '0 passed, 1 failed.'; exit 1 }
$version = $workbooks[0].Version.ToString()
Write-Host "Posture version from file names: $version"
$older = @($workbooks | Where-Object { $_.Version.ToString() -ne $version } | ForEach-Object Name)
if ($older) { Write-Host "WARN older versioned workbook files still present: $($older -join ', ')" }

$exporter = (Get-NewestVersioned (Join-Path $root 'scripts') '^Export-AzureWorkbookData-v(\d+\.\d+\.\d+)\.ps1$') | Select-Object -First 1
Assert-True ($null -ne $exporter) 'exporter script found in scripts/'
$exporterText = if ($exporter) { [IO.File]::ReadAllText($exporter.Path, $utf8) } else { '' }
if ($exporter) {
  Assert-True ($exporter.Version.ToString() -eq $version) "exporter file version is $version" $exporter.Name
  $release = [regex]::Match($exporterText, '\[string\]\$Release\s*=\s*''([0-9.]+)''')
  Assert-True ($release.Success -and $release.Groups[1].Value -eq $version) "exporter -Release defaults to $version" $release.Groups[1].Value
}
$allowlist = @{}
foreach ($m in [regex]::Matches($exporterText, '(?m)^\s*''(azure-security-posture-and-exposure-workbook-v[0-9.]+-compact-(?:en-us|pt-br)\.json)''\s*=\s*@\(([^)]*)\)')) {
  $allowlist[$m.Groups[1].Value] = @([regex]::Matches($m.Groups[2].Value, '[0-9a-f]{64}') | ForEach-Object Value)
}

$changelogPath = Join-Path $projectDir 'CHANGELOG.md'
$topHeading = @(Get-Content -LiteralPath $changelogPath -Encoding utf8 | Where-Object { $_ -like '## *' }) | Select-Object -First 1
$heading = [regex]::Match([string]$topHeading, '^## (\d+\.\d+\.\d+) \u2014 \d{4}-\d{2}-\d{2}\s*$')
Assert-True ($heading.Success -and $heading.Groups[1].Value -eq $version) "CHANGELOG top heading is '## $version - <yyyy-mm-dd>' (em dash)" ([string]$topHeading)

$bomFiles = @($changelogPath)
if ($exporter) { $bomFiles += $exporter.Path }

foreach ($language in $guides.Keys) {
  $wbName = "azure-security-posture-and-exposure-workbook-v$version-compact-$language.json"
  $tplName = "azure-security-posture-and-exposure-v$version-$language-azuredeploy.json"
  $wbPath = Join-Path $root "workbooks/$wbName"
  $tplPath = Join-Path $root "templates/$tplName"
  $guidePath = Join-Path $projectDir $guides[$language]
  $haveWb = Test-Path -LiteralPath $wbPath
  $haveTpl = Test-Path -LiteralPath $tplPath
  Assert-True $haveWb "compact workbook exists: $wbName"
  Assert-True $haveTpl "template exists: $tplName"
  $bomFiles += @($wbPath, $tplPath, $guidePath) | Where-Object { Test-Path -LiteralPath $_ }
  if (-not ($haveWb -and $haveTpl)) { continue }

  $wbText = Get-LfText $wbPath
  $tplText = Get-LfText $tplPath
  $template = $tplText | ConvertFrom-Json -AsHashtable -Depth 200
  $resource = @($template['resources'] | Where-Object { [string]$_['type'] -ieq 'microsoft.insights/workbooks' }) | Select-Object -First 1
  $serialized = if ($resource) { [string]$resource['properties']['serializedData'] } else { $null }
  Assert-True ($null -ne $serialized -and $serialized.Replace("`r`n", "`n") -ceq $wbText) "$language template serializedData equals the compact workbook"

  $tplBytes = [Text.Encoding]::UTF8.GetByteCount($tplText)
  Assert-True ($tplBytes -lt 2000000) "$language template is below 2,000,000 bytes" "$tplBytes bytes"

  Assert-True ([string]$template['contentVersion'] -ceq "$version.0") "$language template contentVersion is $version.0" ([string]$template['contentVersion'])

  $workbook = $wbText | ConvertFrom-Json -AsHashtable -Depth 200
  $parameters = @(Get-WorkbookItems $workbook['items'] | Where-Object { $_['type'] -eq 9 } | ForEach-Object { $_['content']['parameters'] })
  $badge = @($parameters | Where-Object { $_['name'] -ceq 'VersaoWorkbook' }) | Select-Object -First 1
  $history = @($parameters | Where-Object { $_['name'] -ceq 'ChangeLog' }) | Select-Object -First 1
  Assert-True ($badge -and [string]$badge['value'] -ceq $version) "$language in-workbook version (VersaoWorkbook) is $version" $(if ($badge) { [string]$badge['value'] })
  Assert-True ($history -and [string]$history['value'] -match "^VERS(?:ION|\u00c3O) $([regex]::Escape($version))\b") "$language in-workbook history (ChangeLog) starts with VERSION/VERSAO $version"

  $sha = Get-Sha256Hex ([Text.Encoding]::UTF8.GetBytes($wbText))
  Assert-True ($allowlist.ContainsKey($wbName) -and $allowlist[$wbName] -ccontains $sha) "$language compact workbook SHA-256 is in the exporter allowlist" $sha

  $head = (Get-Content -LiteralPath $guidePath -Encoding utf8 -TotalCount 12) -join "`n"
  $m = [regex]::Match($head, '\*\*(?:Current version|Vers\u00e3o atual):?\*{0,2}\s*(\d+\.\d+\.\d+)')
  Assert-True ($m.Success -and $m.Groups[1].Value -eq $version) "$($guides[$language]) header version is $version" $m.Groups[1].Value

  $guideText = Get-LfText $guidePath
  $buttons = @([regex]::Matches($guideText, '\(https://portal\.azure\.com/#create/Microsoft\.Template/uri/([^)\s]+)\)') | ForEach-Object { $_.Groups[1].Value })
  $targets = @(foreach ($encoded in $buttons) { [Uri]::UnescapeDataString($encoded) })
  Assert-True ($buttons.Count -gt 0) "$($guides[$language]) has a Deploy to Azure button"
  $badButtons = @(for ($i = 0; $i -lt $buttons.Count; $i++) {
      $target = $targets[$i]
      $relative = if ($target.StartsWith($rawBase, [StringComparison]::Ordinal)) { $target.Substring($rawBase.Length) } else { $null }
      if ([Uri]::EscapeDataString($target) -cne $buttons[$i] -or -not $relative -or -not (Test-Path -LiteralPath (Join-Path $root $relative))) { $target }
    })
  Assert-True ($badButtons.Count -eq 0) "$($guides[$language]) Deploy buttons are URL-encoded raw URLs of existing files" ($badButtons -join ', ')
  Assert-True ($targets -ccontains ($rawBase + "templates/$tplName")) "$($guides[$language]) Deploy button points to $tplName"
}

foreach ($file in $bomFiles | Select-Object -Unique) {
  Assert-True (-not (Test-Bom $file)) "no UTF-8 BOM: $([IO.Path]::GetRelativePath($root, $file))"
}

Write-Host "$script:pass passed, $script:fail failed."
if ($script:fail -gt 0) { exit 1 }
exit 0
