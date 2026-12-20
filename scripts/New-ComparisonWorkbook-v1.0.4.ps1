#Requires -Version 7.0
<#
.SYNOPSIS
    Builds a comparison workbook from two -PrepareExcel workbooks (A = previous collection, B = current collection).

.DESCRIPTION
    Optional local helper for the "Compare with the previous collection" step (not an exporter parameter).
    Copies workbook B to a new comparacao-<timestamp>.xlsx next to B and appends the three source sheets of A
    (Origem_Execucao, Origem_Evidencias, Origem_Resumo) as Anterior_Execucao, Anterior_Evidencias and Anterior_Resumo.
    A and B are never modified (A is opened read-only; B is only copied). Local files only; nothing is sent to Azure.
    Requires Windows with desktop Excel. The new file is saved in automatic calculation mode.

.PARAMETER ExcelA
    workbook-export-origens.xlsx of the previous collection (A).

.PARAMETER ExcelB
    workbook-export-origens.xlsx of the current collection (B).

.PARAMETER OutputPath
    Optional path of the new file. Default: comparacao-<yyyyMMdd-HHmmss>.xlsx in the folder of B. Must not exist.

.EXAMPLE
    ./scripts/New-ComparisonWorkbook-v1.0.4.ps1 -ExcelA .\coleta-A\workbook-export-origens.xlsx -ExcelB .\coleta-B\workbook-export-origens.xlsx
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$ExcelA,
    [Parameter(Mandatory)][string]$ExcelB,
    [Alias('Saida')][string]$OutputPath
)
$ErrorActionPreference = 'Stop'
$sourceSheets = @('Origem_Execucao', 'Origem_Evidencias', 'Origem_Resumo')

if (-not $IsWindows) { throw 'PT: requer Windows com Excel desktop. / EN: requires Windows with desktop Excel.' }
$ExcelA = (Resolve-Path -LiteralPath $ExcelA).ProviderPath
$ExcelB = (Resolve-Path -LiteralPath $ExcelB).ProviderPath
if ($ExcelA -eq $ExcelB) { throw 'PT: A e B sao o mesmo arquivo. / EN: A and B are the same file.' }
foreach ($f in $ExcelA, $ExcelB) {
    if ([System.IO.Path]::GetExtension($f) -ne '.xlsx') { throw "PT: esperado um .xlsx gerado por -PrepareExcel / EN: expected an .xlsx created by -PrepareExcel: $f" }
}
if (-not $OutputPath) { $OutputPath = Join-Path (Split-Path -Parent $ExcelB) ('comparacao-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.xlsx') }
$OutputPath = [System.IO.Path]::GetFullPath($OutputPath)
if ($OutputPath -in @($ExcelA, $ExcelB)) { throw 'PT: a saida nao pode ser A nem B. / EN: the output cannot be A or B.' }
if (Test-Path -LiteralPath $OutputPath) { throw "PT: ja existe / EN: already exists: $OutputPath" }

Copy-Item -LiteralPath $ExcelB -Destination $OutputPath
$xl = $null; $wbB = $null; $wbA = $null; $ok = $false
try {
    try { $xl = New-Object -ComObject Excel.Application } catch { throw 'PT: Excel desktop (COM) indisponivel. / EN: desktop Excel (COM) is not available.' }
    $xl.Visible = $false
    $xl.DisplayAlerts = $false
    $xl.AskToUpdateLinks = $false
    $xl.AutomationSecurity = 3
    $wbB = $xl.Workbooks.Open($OutputPath)
    $wbA = $xl.Workbooks.Open($ExcelA, 0, $true)
    $namesA = @(foreach ($ws in $wbA.Worksheets) { $ws.Name })
    $namesB = @(foreach ($ws in $wbB.Worksheets) { $ws.Name })
    $missing = @($sourceSheets | Where-Object { $_ -notin $namesA -or $_ -notin $namesB })
    if ($missing.Count) { throw ('PT: planilhas ausentes em A ou B / EN: sheets missing in A or B: ' + ($missing -join ', ')) }
    if (@($namesB | Where-Object { $_ -like 'Anterior_*' }).Count) { throw 'PT: B ja tem planilhas Anterior_* / EN: B already has Anterior_* sheets.' }
    foreach ($n in $sourceSheets) {
        $wbA.Worksheets.Item($n).Copy([Type]::Missing, $wbB.Worksheets.Item($wbB.Worksheets.Count))
        $wbB.Worksheets.Item($wbB.Worksheets.Count).Name = ($n -replace '^Origem_', 'Anterior_')
    }
    $wbA.Close($false); $wbA = $null
    $wbB.Worksheets.Item(1).Activate()
    # Excel stores the calculation mode in the file; save in automatic mode.
    $xl.Calculation = -4105
    $wbB.Save()
    $wbB.Close($false); $wbB = $null
    $ok = $true
}
finally {
    if ($null -ne $wbA) { try { $wbA.Close($false) } catch { } }
    if ($null -ne $wbB) { try { $wbB.Close($false) } catch { } }
    if ($null -ne $xl) { try { $xl.Quit() } catch { }; [void][System.Runtime.InteropServices.Marshal]::FinalReleaseComObject($xl) }
    $wbA = $null; $wbB = $null; $xl = $null
    [GC]::Collect(); [GC]::WaitForPendingFinalizers()
    if (-not $ok -and (Test-Path -LiteralPath $OutputPath)) { Remove-Item -LiteralPath $OutputPath -Force -ErrorAction SilentlyContinue }
}
foreach ($f in $ExcelA, $ExcelB) { Write-Host ('PT: origem inalterada / EN: source unchanged: {0}' -f $f) }
Write-Host "PT: arquivo de comparacao / EN: comparison file: $OutputPath"
Write-Host 'PT: Origem_* = coleta atual (B); Anterior_* = coleta anterior (A). Salve no OneDrive antes de usar o Copilot no Excel.'
Write-Host 'EN: Origem_* = current collection (B); Anterior_* = previous collection (A). Save to OneDrive before using Copilot in Excel.'
