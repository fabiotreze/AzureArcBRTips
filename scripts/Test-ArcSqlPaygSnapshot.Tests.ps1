#Requires -Version 7.0
<#
.SYNOPSIS
  Offline tests for Export-ArcSqlPaygSnapshot.ps1 and Compare-ArcSqlPaygSnapshot.ps1 (no Azure connection, no Pester).
  Testes offline do Export e do Compare (sem conexao ao Azure, sem Pester). Comparacoes usam ASCII.
.EXAMPLE
  pwsh -NoProfile -File .\scripts\Test-ArcSqlPaygSnapshot.Tests.ps1
#>
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Console test runner and mocked cmdlets: Write-Host is used deliberately for status output, never for a function''s return value.')]
param()
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Export-ArcSqlPaygSnapshot.ps1')
. (Join-Path $PSScriptRoot 'Compare-ArcSqlPaygSnapshot.ps1')

$script:fail = 0; $script:pass = 0
function Assert-Equal {
  param($Actual, $Expected, [string]$Name)
  if ([string]$Actual -ceq [string]$Expected) { $script:pass++; Write-Host "PASS $Name" }
  else { $script:fail++; Write-Host "FAIL $Name : expected '$Expected' got '$Actual'" }
}

function Assert-Failure {
  param([scriptblock]$Action, [string]$Pattern, [string]$Name)
  $failure = $null
  try { $null = & $Action } catch { $failure = $_ }
  Assert-Equal -Actual ($failure.Exception.Message -match $Pattern) -Expected $true -Name $Name
}

$sub = '00000000-0000-0000-0000-000000000001'
function Hid([string]$n) { "/subscriptions/$sub/resourcegroups/rg/providers/microsoft.hybridcompute/machines/$n" }
function Inst($n, $ed, $ver, $lic = '') { [pscustomobject]@{ HostId = (Hid -n $n); Edition = $ed; Version = $ver; InstanceLicenseType = $lic; LastInstanceInventory = '2026-11-01T00:00:00Z' } }
function Mach($n, $status = 'Connected', $cores = 8) { [pscustomobject]@{ HostId = (Hid -n $n); MachineName = $n; SubscriptionId = $sub; ResourceGroup = 'rg'; ArcStatus = $status; OsType = 'windows'; SqlDiscovered = 'true'; LogicalCores = $cores; PhysicalCores = $null; Manufacturer = 'VMware, Inc.'; Model = 'VMware Virtual Platform' } }
function Ext($n, $lic, $pcore = 'false', $esu = '', $state = 'Succeeded') { [pscustomobject]@{ HostId = (Hid -n $n); ExtensionState = $state; ExtensionVersion = '1.1'; LicenseType = $lic; UsePcore = $pcore; EnableESU = $esu; Consent = '' } }

$instances = @(
  (Inst -n 'direct' -ed 'Enterprise Edition' -ver 'SQL Server 2019'),
  (Inst -n 'pcoreok' -ed 'Enterprise Edition' -ver 'SQL Server 2022'),
  (Inst -n 'pcoremismatch' -ed 'Enterprise Edition' -ver 'SQL Server 2022'),
  (Inst -n 'paid2016' -ed 'Enterprise Edition' -ver 'SQL Server 2016'),
  (Inst -n 'nomachine' -ed 'Standard Edition' -ver 'SQL Server 2019'),
  (Inst -n 'free' -ed 'Express Edition' -ver 'SQL Server 2022'),
  (Inst -n 'std' -ed 'Standard Edition' -ver 'SQL Server 2019'),
  (Inst -n 'direct' -ed 'Enterprise Edition' -ver 'SQL Server 2019' -lic 'HADR')
)
$machines = @((Mach -n 'direct'), (Mach -n 'pcoreok'), (Mach -n 'pcoremismatch'), (Mach -n 'paid2016' -status 'Disconnected'), (Mach -n 'free'), (Mach -n 'std' -status 'Connected' -cores 64))
$exts = @((Ext -n 'direct' -lic 'PAYG'), (Ext -n 'pcoreok' -lic 'PAYG' -pcore 'true'), (Ext -n 'pcoremismatch' -lic 'PAYG' -pcore 'true'), (Ext -n 'paid2016' -lic 'Paid'), (Ext -n 'free' -lic 'Paid'), (Ext -n 'std' -lic 'Paid'))
$lic = @([pscustomobject]@{ LicenseSubscriptionId = $sub; BillingPlan = 'PAYG'; ActivationState = 'Activated'; ScopeType = 'Subscription'; LicenseCores = 64 })

$rows = @(New-HostRecord -Instances $instances -Machines $machines -Extensions $exts -Licenses $lic -SnapshotLabel 'T' -CapturedAt '2026-11-10T00:00:00')
function Row($n) { $rows | Where-Object { $_.HostId -eq (Hid -n $n) } }

Assert-Equal -Actual $rows.Count -Expected 7 -Name 'one row per host'
Assert-Equal -Actual (Row -n 'direct').Scenario -Expected 'DirectPAYG' -Name 'direct PAYG scenario'
Assert-Equal -Actual (Row -n 'direct').Check -Expected 'OK' -Name 'direct PAYG check ok'
Assert-Equal -Actual (Row -n 'direct').Instances -Expected 2 -Name 'instances grouped by host'
Assert-Equal -Actual (Row -n 'direct').CoreEstimateNotBilling -Expected 8 -Name 'direct cores'
Assert-Equal -Actual (Row -n 'pcoreok').Scenario -Expected 'PhysicalCoreLicense' -Name 'pcore scenario'
Assert-Equal -Actual (Row -n 'pcoreok').Check -Expected 'OK' -Name 'pcore with matching plan ok'
Assert-Equal -Actual (Row -n 'pcoremismatch').Check -Expected 'OK' -Name 'pcore plan PAYG matches LicenseType PAYG'

$licPaid = @([pscustomobject]@{ LicenseSubscriptionId = $sub; BillingPlan = 'Paid'; ActivationState = 'Activated'; ScopeType = 'Subscription'; LicenseCores = 64 })
$rows2 = @(New-HostRecord -Instances $instances -Machines $machines -Extensions $exts -Licenses $licPaid -SnapshotLabel 'T' -CapturedAt 'x')
Assert-Equal -Actual (($rows2 | Where-Object { $_.HostId -eq (Hid -n 'pcoremismatch') }).Findings -like '*PCORE_PLAN_MISMATCH*') -Expected 'True' -Name 'pcore plan mismatch when license is Paid'
$rows3 = @(New-HostRecord -Instances $instances -Machines $machines -Extensions $exts -Licenses @() -SnapshotLabel 'T' -CapturedAt 'x')
Assert-Equal -Actual (($rows3 | Where-Object { $_.HostId -eq (Hid -n 'pcoreok') }).Findings -like '*PCORE_NO_LICENSE_VISIBLE*') -Expected 'True' -Name 'pcore without visible license'
$legacyState = [pscustomobject]@{ LicenseSubscriptionId = $sub; BillingPlan = 'PAYG'; ActivationState = 'Active'; ScopeType = 'Subscription' }
$rows4 = @(New-HostRecord -Instances $instances -Machines $machines -Extensions $exts -Licenses @($legacyState) -SnapshotLabel 'T' -CapturedAt 'x')
Assert-Equal -Actual (($rows4 | Where-Object { $_.HostId -eq (Hid -n 'pcoreok') }).Findings -like '*PCORE_NO_LICENSE_VISIBLE*') -Expected 'True' -Name 'undocumented Active is not an activated SQLServerLicense'

Assert-Equal -Actual (Row -n 'paid2016').Scenario -Expected 'NotPAYG' -Name 'paid is NotPAYG'
Assert-Equal -Actual ((Row -n 'paid2016').Findings -like '*ESU_MISSING*') -Expected 'True' -Name 'ESU missing for 2016'
Assert-Equal -Actual ((Row -n 'paid2016').Findings -like '*ARC_NOT_CONNECTED*') -Expected 'True' -Name 'disconnected flagged'
Assert-Equal -Actual (Row -n 'nomachine').Scenario -Expected 'Unknown' -Name 'no machine is Unknown'
Assert-Equal -Actual ((Row -n 'nomachine').Findings -like 'NO_MACHINE*') -Expected 'True' -Name 'no machine flagged'
Assert-Equal -Actual (Row -n 'free').CoreEstimateNotBilling -Expected 0 -Name 'free edition cores 0'
Assert-Equal -Actual ((Row -n 'free').Findings -like '*FREE_EDITIONS_ONLY*') -Expected 'True' -Name 'free editions info'
Assert-Equal -Actual (Row -n 'std').CoreEstimateNotBilling -Expected 24 -Name 'standard cores capped at 24'

$physical = Mach -n 'std' -status 'Connected' -cores 128
$physical.Manufacturer = 'Example Manufacturer'
$physical.Model = 'Bare metal'
$physical.PhysicalCores = 64
$physicalRows = @(New-HostRecord -Instances @((Inst -n 'std' -ed 'Standard Edition' -ver 'SQL Server 2019')) -Machines @($physical) -Extensions $exts -Licenses $lic -SnapshotLabel 'T' -CapturedAt 'x')
Assert-Equal -Actual $physicalRows[0].CoreEstimateNotBilling -Expected 24 -Name 'snapshot applies the workbook capacity estimate to physical Standard, not a billing cap'
$mixedRows = @(New-HostRecord -Instances @((Inst -n 'std' -ed 'Standard Edition' -ver 'SQL Server 2019'), (Inst -n 'std' -ed 'Express Edition' -ver 'SQL Server 2025')) -Machines @((Mach -n 'std' -status 'Connected' -cores 64)) -Extensions $exts -Licenses $lic -SnapshotLabel 'T' -CapturedAt 'x')
Assert-Equal -Actual $mixedRows[0].CoreEstimateNotBilling -Expected 24 -Name 'Express 2025 does not increase the Standard capacity estimate'
$mixedRows = @(New-HostRecord -Instances @(
    (Inst -n 'std' -ed 'Standard Edition' -ver 'SQL Server 2019'),
    (Inst -n 'std' -ed 'Standard Developer' -ver 'SQL Server 2025'),
    (Inst -n 'std' -ed 'Standard' -ver 'SQL Server 2025' -lic 'HADR'),
    (Inst -n 'std' -ed 'Web Edition' -ver 'SQL Server 2016')
  ) -Machines @((Mach -n 'std' -status 'Connected' -cores 64)) -Extensions $exts -Licenses $lic -SnapshotLabel 'T' -CapturedAt 'x')
Assert-Equal -Actual $mixedRows[0].CoreEstimateNotBilling -Expected 24 -Name 'Developer and HADR versions do not increase active Standard capacity'
Assert-Equal -Actual ($mixedRows[0].Findings -like '*ESU_MISSING*') -Expected $false -Name 'a Web 2016 instance on a mixed host does not open an ESU gap'
Assert-Equal -Actual (Row -n 'pcoreok').CoreEstimateNotBilling -Expected $null -Name 'pCore hosts are excluded from the direct core estimate'

$scopeHost = Mach -n 'pcoreok'
$scopeHost | Add-Member -NotePropertyName TenantId -NotePropertyValue 'tenant-test-a'
$scopeLicenses = @(
  [pscustomobject]@{ LicenseSubscriptionId = $sub; LicenseTenantId = 'tenant-test-b'; BillingPlan = 'PAYG'; ActivationState = 'Activated'; ScopeType = 'Tenant' },
  [pscustomobject]@{ LicenseSubscriptionId = $sub; LicenseResourceGroup = 'other-rg'; BillingPlan = 'PAYG'; ActivationState = 'Activated'; ScopeType = 'ResourceGroup' },
  [pscustomobject]@{ LicenseTenantId = 'TENANT-TEST-A'; BillingPlan = 'Paid'; ActivationState = 'Activated'; ScopeType = 'Tenant' }
)
$scopeRows = @(New-HostRecord -Instances $instances -Machines @($scopeHost) -Extensions $exts -Licenses $scopeLicenses -SnapshotLabel 'T' -CapturedAt 'x')
$scopeRow = $scopeRows | Where-Object HostId -eq (Hid -n 'pcoreok')
Assert-Equal -Actual $scopeRow.PhysicalCoreLicensePlans -Expected 'Paid' -Name 'wrong tenant and resource group do not supply a matching plan'
Assert-Equal -Actual ($scopeRow.Findings -like '*PCORE_PLAN_MISMATCH*') -Expected $true -Name 'wrong scope cannot clear a plan mismatch'

# Compare: host moves from NotPAYG to DirectPAYG; one planned host stays.
$snapBefore = @(New-HostRecord -Instances $instances -Machines $machines -Extensions @((Ext -n 'direct' -lic 'Paid'), (Ext -n 'paid2016' -lic 'Paid'), (Ext -n 'std' -lic 'Paid'), (Ext -n 'free' -lic 'Paid'), (Ext -n 'pcoreok' -lic 'Paid'), (Ext -n 'pcoremismatch' -lic 'Paid')) -Licenses $lic -SnapshotLabel 'Before' -CapturedAt 'b')
$ch = @(Compare-Snapshot -BeforeRows $snapBefore -AfterRows $rows)
Assert-Equal -Actual (@($ch | Where-Object { $_.Field -eq 'Scenario' -and $_.MachineName -eq 'direct' })[0].After) -Expected 'DirectPAYG' -Name 'compare sees scenario change'
Assert-Equal -Actual (@($ch | Where-Object { $_.Field -eq 'LicenseType' -and $_.MachineName -eq 'direct' })[0].Before) -Expected 'Paid' -Name 'compare sees license type before'
Assert-Equal -Actual @($ch | Where-Object { $_.MachineName -eq 'std' }).Count -Expected 0 -Name 'unchanged host has no changes'
$rowsMinus = @($rows | Where-Object { $_.MachineName -ne 'std' })
Assert-Equal -Actual (@(Compare-Snapshot -BeforeRows $snapBefore -AfterRows $rowsMinus | Where-Object Change -eq 'Removed').Count) -Expected 1 -Name 'removed host detected'

$planned = @([pscustomobject]@{ MachineName = 'direct' }, [pscustomobject]@{ MachineName = 'std' }, [pscustomobject]@{ MachineName = 'paid2016' }, [pscustomobject]@{ MachineName = 'ghost' })
$v = @(Get-PlannedVerdict -Planned $planned -AfterRows $rows)
Assert-Equal -Actual ($v | Where-Object Planned -eq 'direct').Verdict -Expected 'CONVERTED' -Name 'planned converted'
Assert-Equal -Actual ($v | Where-Object Planned -eq 'std').Verdict -Expected 'NOT_CONVERTED' -Name 'planned not converted'
Assert-Equal -Actual ($v | Where-Object Planned -eq 'ghost').Verdict -Expected 'NOT_FOUND_AFTER' -Name 'planned not found'
$paidPcore = [pscustomobject]@{ HostId = 'fake-a'; MachineName = 'duplicate'; Scenario = 'PhysicalCoreLicense'; LicenseType = 'Paid'; Check = 'OK'; PhysicalCoreLicensePlans = 'Paid' }
$paygPcore = [pscustomobject]@{ HostId = 'fake-b'; MachineName = 'duplicate'; Scenario = 'PhysicalCoreLicense'; LicenseType = 'PAYG'; Check = 'OK'; PhysicalCoreLicensePlans = 'PAYG' }
$planned = @([pscustomobject]@{ HostId = 'fake-a' }, [pscustomobject]@{ HostId = 'fake-b' }, [pscustomobject]@{ MachineName = 'duplicate' })
$v = @(Get-PlannedVerdict -Planned $planned -AfterRows @($paidPcore, $paygPcore))
Assert-Equal -Actual ($v | Where-Object Planned -eq 'fake-a').Verdict -Expected 'NOT_CONVERTED' -Name 'Paid pCore is not a PAYG conversion'
Assert-Equal -Actual ($v | Where-Object Planned -eq 'fake-b').Verdict -Expected 'CONVERTED' -Name 'configured PAYG pCore with a matching plan'
Assert-Equal -Actual ($v | Where-Object Planned -eq 'duplicate').Verdict -Expected 'AMBIGUOUS_AFTER' -Name 'duplicate display names require a full HostId'

# CSV round trip keeps UTF-8 and values.
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("arcpayg_" + [guid]::NewGuid().ToString('N') + '.csv')
try {
  $rows | Export-Csv -Path $tmp -Encoding utf8NoBOM
  $back = @(Import-Csv -Path $tmp -Encoding utf8)
  Assert-Equal -Actual $back.Count -Expected 7 -Name 'csv round trip rows'
  Assert-Equal -Actual (@([IO.File]::ReadAllBytes($tmp) | Select-Object -First 3) -join ',') -Expected (@(0x22, 0x53, 0x6e) -join ',') -Name 'csv has no BOM'
} finally { Remove-Item $tmp -ErrorAction SilentlyContinue }

function Get-AzContext { [pscustomobject]@{ Mock = $true } }
function Invoke-AzRestMethod {
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Mock must accept -ErrorAction to match real Invoke-AzRestMethod call sites, even though this mock body does not need its value.')]
  param($Method, $Path, $Payload, $ErrorAction)
  $request = $Payload | ConvertFrom-Json
  if ($Method -ne 'POST' -or $Path -notlike '/providers/Microsoft.ResourceGraph/resources?*' -or
      -not $request.subscriptions.Count -or
      (-not $emptySnapshot -and ($request.subscriptions.Count -ne 1 -or $request.subscriptions[0] -ne $sub))) {
    throw 'Unexpected snapshot request'
  }
  $page = if ($emptySnapshot) { @{ data = @(); count = 0; totalRecords = 0; resultTruncated = 'false' } }
  else { @{ data = @($instances[0]); count = 1; totalRecords = 1001; resultTruncated = 'true' } }
  [pscustomobject]@{ StatusCode = 200; Content = ($page | ConvertTo-Json -Depth 10) }
}
$snapshotDir = Join-Path ([IO.Path]::GetTempPath()) "arc-snapshot-incomplete-$([guid]::NewGuid().ToString('N'))"
try {
  $failure = $null
  try { $null = & (Join-Path $PSScriptRoot 'Export-ArcSqlPaygSnapshot.ps1') -Subscriptions $sub -OutDir $snapshotDir 6>$null }
  catch { $failure = $_ }
  Assert-Equal -Actual ($failure.Exception.Message -match 'incomplete') -Expected $true -Name 'snapshot reports incomplete data without continuation'
  Assert-Equal -Actual (Test-Path -LiteralPath $snapshotDir) -Expected $false -Name 'snapshot publishes no output for incomplete data'
} finally {
  if (Test-Path -LiteralPath $snapshotDir) { Remove-Item -LiteralPath $snapshotDir -Recurse -Force }
}

$emptySnapshot = $true
function Get-Date {
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidOverwritingBuiltInCmdlets', '', Justification = 'Fixes the clock for the output name collision regression.')]
  param()
  [datetime]::new(2026, 1, 1, 0, 0, 0, [DateTimeKind]::Utc)
}
$ioRoot = Join-Path ([IO.Path]::GetTempPath()) "arc-snapshot-io-$([guid]::NewGuid().ToString('N'))"
$exporter = Join-Path $PSScriptRoot 'Export-ArcSqlPaygSnapshot.ps1'
$comparator = Join-Path $PSScriptRoot 'Compare-ArcSqlPaygSnapshot.ps1'
try {
  $emptyBefore = & $exporter -Label Before -Subscriptions 'scope-a', 'scope-b' -OutDir $ioRoot 3>$null 6>$null
  $emptyAfter = & $exporter -Label After -Subscriptions 'SCOPE-B', 'scope-a' -OutDir $ioRoot 3>$null 6>$null
  $otherScope = & $exporter -Label After -Subscriptions 'scope-a' -OutDir $ioRoot 3>$null 6>$null
  $diff = & $comparator -Before $emptyBefore -After $emptyAfter -OutDir $ioRoot -WarningAction Stop 6>$null
  $nextDiff = & $comparator -Before $emptyBefore -After $emptyAfter -OutDir $ioRoot -WarningAction Stop 6>$null
  Assert-Equal -Actual ((Get-Content -LiteralPath $emptyBefore) -match '^"Snapshot","CapturedAtUtc","HostId"') -Expected $true -Name 'empty snapshot preserves its CSV header'
  Assert-Equal -Actual (Get-Content -LiteralPath $diff -Raw).Trim() -Expected '"Change","HostId","MachineName","Field","Before","After"' -Name 'equal empty snapshots produce a header-only diff'
  Assert-Equal -Actual ($diff -ne $nextDiff -and (Test-Path -LiteralPath $diff)) -Expected $true -Name 'repeating comparison keeps both reports'
  Assert-Failure -Action { & $comparator -Before $emptyBefore -After $otherScope -OutDir $ioRoot } -Pattern 'scopes differ' -Name 'different requested scopes block comparison even with no visible hosts'

  $legacy = Join-Path $ioRoot 'legacy.csv'
  $rows | Export-Csv -LiteralPath $legacy -Encoding utf8NoBOM
  $legacyResult = & $comparator -Before $legacy -After $emptyAfter -OutDir $ioRoot -WarningVariable scopeWarnings 3>$null 6>$null
  Assert-Equal -Actual (("$scopeWarnings" -match 'scopes could not be verified') -and @(Import-Csv -LiteralPath $legacyResult | Where-Object Change -eq 'Removed').Count -eq $rows.Count) -Expected $true -Name 'legacy snapshot compares against empty snapshot with a scope warning'

  $invalid = Join-Path $ioRoot 'invalid.csv'
  $rows | Select-Object -Property * -ExcludeProperty LicenseType | Export-Csv -LiteralPath $invalid -Encoding utf8NoBOM
  Assert-Failure -Action { & $comparator -Before $legacy -After $invalid -OutDir $ioRoot } -Pattern 'missing required columns: LicenseType' -Name 'cropped snapshots cannot produce comparison verdicts'

  $plan = Join-Path $ioRoot 'plan.csv'
  Set-Content -LiteralPath $plan -Value @('WrongColumn', 'Example')
  Assert-Failure -Action { & $comparator -Before $emptyBefore -After $emptyAfter -PlannedHostsCsv $plan -OutDir $ioRoot } -Pattern 'needs a HostId or MachineName column' -Name 'planned CSV with the wrong header is refused before any verdict'
  Set-Content -LiteralPath $plan -Value @('HostId,MachineName', ',')
  Assert-Failure -Action { & $comparator -Before $emptyBefore -After $emptyAfter -PlannedHostsCsv $plan -OutDir $ioRoot } -Pattern 'needs a HostId or MachineName value' -Name 'planned row with both keys empty is refused'

  Copy-Item -LiteralPath "$otherScope.scope.json" -Destination "$legacy.scope.json"
  Assert-Failure -Action { & $comparator -Before $legacy -After $emptyAfter -OutDir $ioRoot } -Pattern 'CSV hash mismatch' -Name 'scope metadata cannot be silently reused for a different CSV'
} finally {
  if (Test-Path -LiteralPath $ioRoot) { Remove-Item -LiteralPath $ioRoot -Recurse -Force }
}

Write-Host "$script:pass passed, $script:fail failed."
if ($script:fail -gt 0) { exit 1 }
