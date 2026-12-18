#Requires -Version 7.2
<#
.SYNOPSIS
    Template-driven, read-only exporter for the "Azure Security Posture and Exposure" workbook v1.0.2
    (compact EN-US and PT-BR templates), plus an offline step that
    prepares a text-only Excel workbook from a finalized export ZIP (-PrepareExcel).

.DESCRIPTION
    Reads a reviewed compact workbook template (v1.0.2, EN-US or PT-BR) and builds an
    inventory of every data unit: Resource Graph (ARG) grids, Log Analytics (Logs) grids, Azure Resource
    Manager (ARM) REST grids, Azure Monitor metrics items and the parameter queries. No query text is copied
    into this script: everything is taken from the template, whose SHA-256 must match the reviewed allowlist.
    The inventory has 368 query
    definitions (351 panel + 17 parameter) and 3 metrics items in both languages.

    Omitting -Execute plans offline: no Azure module, network or live data. It writes plan.json + inventory.csv.
    -Execute is opt-in and performs only read requests through one policy gate:
      * GET on https://management.azure.com inside the approved scope (allowlisted subscriptions, the
        explicit workspace resource ID, never the tenant root or other subscriptions);
      * POST only to these exact read-only targets:
          /providers/Microsoft.ResourceGraph/resources?api-version=2024-04-01 (body limited to the allowlisted subscriptions)
          /subscriptions/{allowlisted}/providers/Microsoft.CostManagement/query?api-version=2023-11-01
          /providers/Microsoft.Management/managementGroups/{-ManagementGroupId}/providers/Microsoft.CostManagement/query
              (only with -AllowManagementGroupScope, because it reads costs for the whole management group)
          https://api.loganalytics.io/v1/workspaces/{customerId of -WorkspaceResourceId}/query
      * no redirects, no custom headers from the template, no arbitrary URLs, no PUT/PATCH/DELETE.
    The current Az PowerShell context is used as is (no Connect/Set-AzContext, no prompts). The context
    tenant must equal -TenantId; every subscription must belong to that tenant and sit under
    -ManagementGroupId. The management group is a constraint, never a widening: ARG always runs against
    the explicit subscription list, also for template panels that use "All subscriptions".

    Authorization: execution is subscription-scoped. Reader on a resource group only is NOT sufficient and
    is NOT supported: ARG panels enumerate whole subscriptions, so an RG-only authorization cannot be
    honoured without reading outside it. Do not run where only RG-level reading is authorized.

    Logs run only against -WorkspaceResourceId (full resource ID). That is a separate scope: Logs do not
    inherit the subscription filter (same as the workbook), and the workspace may live elsewhere.

    All nine evidence-source branches (FontePlano) are evaluated by default, independently
    of other panels. To match one portal branch, use -Override @{ FontePlano='rede' }.
    This selects an existing template branch, never a scope. Other visibility conditions
    and the -IncludeOnDemand requirement are still enforced.

    Panels that need a grid/dropdown selection are reported as blocked unless
    (a) the value is supplied in -Override and passes validation, (b) the source rows fetched in the same
    run contain exactly one candidate (auto-unambiguous), or (c) -SelectionVariants N runs the first N
    candidates. Variants are labelled as such and are never presented as the user's workbook selection.

    Outputs stay local and private (directory created with owner-only permissions; UNC, OneDrive and
    Cloud Shell clouddrive paths are refused). Per unit: CSV + JSON; plus manifest.json and summary.csv
    with explicit states: ok, empty, partial, denied, error-*, blocked-*, skipped-*, needs-selection.
    "empty" means the request succeeded with zero rows; it is not proof of absence.
    "partial" means incomplete source results (e.g. a cap or a failed page); sampling
    is separately marked by clippedAfterFetch. Denied/error/blocked/skipped are not empty.
    To compare in the portal, use the same language, subscriptions, workspace, time
    window and selections; compare source/variant, row counts and request status first.
    Portal time grain, built-in query limits and data freshness can differ.

    Two-step workflow:
      1. -Execute -Full -Zip ... writes the private workbook-export.zip (unchanged behavior).
      2. -PrepareExcel -ZipPath <zip> runs offline (no Az module, sign-in, template lookup or network) and
         reads status.json, manifest.json, summary.csv and the manifest data files directly from the ZIP,
         which is opened read-only and never modified. It writes one new .xlsx with exactly three worksheets:
           Origem_Execucao   every summary.csv row and column as exported, including empty, blocked,
                             skipped and partial states (no filtering, ranking or prioritization);
           Origem_Evidencias every row of the nine Plano units (dados_configuracao, dados_rede,
                             dados_defender, dados_planos, dados_rbac, dados_policy, dados_isencoes,
                             dados_advisor, dados_guardrails) from the CSV files listed in the manifest, in
                             manifest order, duplicates preserved, with the stable union of their source
                             columns (first appearance order) plus ArquivoOrigem (the CSV path inside the ZIP);
           Origem_Resumo     every row of the Plano summary unit (resumo: rows per source counted
                             before the portal grid cap) plus ArquivoOrigem, so the evidence rows can
                             be compared with each source's total. Header only if that unit has no data.
         Before Excel is started it checks: completed Execute export from an accepted exporter version and
         a template in the reviewed SHA-256 allowlist; safe, unique ZIP member names and size limits;
         status/manifest entriesByState and requests; summary.csv schema and every row against the
         manifest entry (same order, ids and values); rowsWritten against every listed CSV; data file
         names against id/name/variant; Plano JSON unit, name, columns and row counts; repeated, empty or
         case-conflicting column names; Excel row, column and 32,767-character cell limits.
         All values are written as text with Windows desktop Excel (COM, hidden, macros disabled, manual
         calculation): every target cell is formatted as Text (@), values that start with = + - @ (also
         full-width) or an apostrophe get an apostrophe prefix so Excel stores the original text, and every
         cell is read back. The run fails, and saves nothing, if any formula is present (HasFormula, then
         no <f> element in the saved package) or any cell text differs from the source.
         The workbook is saved under a temporary name in the target folder, checked, then renamed; an
         existing file is never overwritten and the workbook is not opened for display.
      -PrepareExcel -ValidateOnly performs the same checks on any OS without Excel and creates no file.

.PARAMETER Full
    No exporter row cap, sampling, ARM page cap or metrics resource cap. Cannot be combined
    with -MaxRows or -SampleRows. Uses only official, policy-approved continuations.
    The workbook grid cap is removed: a final "| take 1000" in an ARG or Logs query (the
    portal display cap) is dropped, so ARG returns every row through $skipToken paging and
    Logs return up to the service limits; the entry notes record the removal. That is the
    only query change. Other row operators (top N by, take N for charts and tiles) keep their
    meaning, and metric split limits are unchanged. Logs have no continuation for this query
    API. No temporal partitioning or selection expansion. Without -MaxRequests, -Full uses a
    request budget of 5000.
    The request budget, throttling, scope and authorization checks still apply. Large
    result sets can require substantial local memory and disk.
    Metrics keep the existing requested grain: FULL for tables, PT1H for charts up to
    seven days, P1D for longer charts. The portal can choose a different grain.
.PARAMETER Zip
    Keep one final ZIP inside the private -OutputDirectory. Use with -Full for uncapped
    retrieval, or by itself for the existing capped export. Finalized runs include
    manifest.json, status.json, summary.csv (inventory.csv in Plan), and available data.
    If stopped before finalization, keep the private _recovery folder: status.json shows
    the last recorded phase, with append-only requests.jsonl and entries.jsonl and any
    finished data files. Ignore any torn last journal line or files not listed by a
    completed entry. A hard stop may leave the last phase as running and a .zip.partial;
    that is not a final archive. Recovery is for inspection, not automatic resume.
.PARAMETER PrepareExcel
    Offline step 2: build the text-only Excel workbook from a finalized export ZIP (see DESCRIPTION).
    Can be combined only with -ZipPath (required), -ExcelPath and -ValidateOnly.
.PARAMETER ZipPath
    Offline step 2 checks status, manifest and summary.csv field by field and every member path and
    file, but parses contents only of the nine manifest-listed Plano dados_* CSV and JSON files. Progress lines show stages, source
    numbers, counts and elapsed time only (never data).
    Local path of a finalized workbook-export.zip (status completed, mode Execute). UNC paths, links and
    unfinished archives (.zip.partial, _recovery folders) are refused. The ZIP is only read.
.PARAMETER ExcelPath
    Optional new .xlsx path. Default: <zip name>-origens.xlsx next to the ZIP (normally the private
    export folder under TEMP). The folder must exist; existing files, UNC, OneDrive and Cloud Shell
    clouddrive paths are refused. A folder you choose keeps its own permissions; prefer a private one.
.PARAMETER ValidateOnly
    With -PrepareExcel: run every ZIP and limit check without Excel and without writing any file.
.PARAMETER Execute
    Run read-only requests. Without it the script plans offline.
.PARAMETER SelfTest
    Offline tests with a mock transport (no Azure, no module needed). Exit code 1 on failure.
.PARAMETER Release
    1.0.2 (default and only value). Selects the reviewed v1.0.2 template for -Language: first in the script's own folder (standalone download), then in the sibling workbooks/ folder when the script is in scripts/.
.PARAMETER Language
    en-us or pt-br. Behavior and scope match; use the corresponding template for portal comparison.
.PARAMETER TemplatePath
    Explicit template path. Its SHA-256 must still be in the reviewed allowlist for -Execute.
    The reviewed files are azure-security-posture-and-exposure-workbook-v1.0.2-compact-en-us.json
    and azure-security-posture-and-exposure-workbook-v1.0.2-compact-pt-br.json. A renamed copy is recognized by SHA-256.
    Without -TemplatePath the template is looked up in the script's folder, then in ../workbooks/ (script in scripts/).
.PARAMETER TenantId
    Tenant GUID. Must equal the current Az context tenant.
.PARAMETER ManagementGroupId
    Management group name (ID). Used as a constraint and for the workbook {ManagementGroup} token.
.PARAMETER SubscriptionId
    Allowlist of subscription GUIDs (1..50). Comma-separated strings are accepted.
.PARAMETER Period
    Workbook Period (1d, 3d, 7d, 14d, 30d, 90d).
.PARAMETER WorkspaceResourceId
    One optional full Log Analytics workspace resource ID per run (not an array or a customer ID).
    Without it Logs panels are skipped-no-workspace. For multiple workspaces, run separately.
.PARAMETER Override
    Hashtable (or JSON object string) of validated per-run values for non-scope parameters, e.g.
    @{ FontePlano='rede'; KeyVaultSel='/subscriptions/.../vaults/kv1'; JanelaBase='14d'; Sel_tatica='Initial Access' }.
.PARAMETER SelectionVariants
    0..5. Max selection variants per selection-dependent panel when candidates are ambiguous.
.PARAMETER IncludeOnDemand
    Also run panels behind explicit "load"/toggle buttons in the workbook (DNS, BITS, ARM metadata...).
.PARAMETER AllowManagementGroupScope
    Allow the management-group-scoped Cost query (reads costs of the whole management group).
.PARAMETER SampleRows
    0 (default, no sampling) or 1..10. Write at most N rows per unit after applying -MaxRows.
.PARAMETER MaxRows
    1..5000, default 1000. ARG pages up to the cap; other sources are clipped after fetch.
    rowsReturned is the count received before local clipping, rowsFetched is retained for export,
    and rowsWritten is what reaches disk. Template-native and service limits remain in place.
.PARAMETER MaxRequests
    Request budget for the run, excluding bounded retries. Default 1500 (5000 with -Full).
    Resource Graph requests also respect the x-ms-user-quota-remaining and
    x-ms-user-quota-resets-after headers; HTTP 429/503 are retried up to 5 times, honoring
    Retry-After (at most 60 seconds per wait).
.PARAMETER Include
    Wildcard filter on unit names (data units only; parameter queries always run).
.PARAMETER Kind
    Filter by kind: ARG, Logs, ARM, Metrics.
.PARAMETER OutputDirectory
    New or empty local directory. Default ./wbexport-<release>-<mode>-<UTC timestamp>.
.PARAMETER AcknowledgeCloudShellStorage
    Required to execute inside Azure Cloud Shell, whose $HOME persists in an Azure file share.

.EXAMPLE
    ./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -SelfTest -Language en-us
    Offline self-test (mock transport) against the v1.0.2 EN-US template; use -Language pt-br for PT-BR.

.EXAMPLE
    ./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -Language pt-br -SubscriptionId 00000000-0000-0000-0000-000000000001 -WorkspaceResourceId '/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/ws'
    Offline plan of the v1.0.2 PT-BR template: inventory and predicted states, no Azure calls.

.EXAMPLE
    # In an already authenticated local PowerShell session with Az.Accounts:
    ./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -Execute -Full -Zip -IncludeOnDemand -Language pt-br -TenantId '<tenant-guid>' -ManagementGroupId '<mg-id>' -SubscriptionId '<approved-sub-guid>' -WorkspaceResourceId '<approved-full-workspace-resource-id>' -Period 7d -OutputDirectory './wbexport-run1'
    One private ZIP; no group-wide cost query. Inspect status and manifest for coverage.

.EXAMPLE
    ./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -PrepareExcel -ValidateOnly -ZipPath './wbexport-run1/workbook-export.zip'
    Offline check of the finalized ZIP on any OS (no Excel, no Azure, no file written).

.EXAMPLE
    # Windows with desktop Excel; no Azure sign-in needed:
    ./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -PrepareExcel -ZipPath './wbexport-run1/workbook-export.zip'
    Writes ./wbexport-run1/workbook-export-origens.xlsx next to the ZIP (fails if it already exists).

.EXAMPLE
    ./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -PrepareExcel -ZipPath "$env:TEMP\wbexport-run1\workbook-export.zip" -ExcelPath "$env:TEMP\wbexport-run1\origens-run1.xlsx"
    Same, with an explicit new output name in the private folder.
#>
[CmdletBinding()]
param(
    [switch]$Execute,
    [switch]$SelfTest,
    [switch]$Full,
    [switch]$Zip,
    [ValidateSet('1.0.2')][string]$Release = '1.0.2',
    [ValidateSet('en-us', 'pt-br')][string]$Language = 'en-us',
    [string]$TemplatePath,
    [string]$TenantId,
    [string]$ManagementGroupId,
    [string[]]$SubscriptionId,
    [string]$Period = '7d',
    [string]$WorkspaceResourceId,
    [object]$Override,
    [ValidateRange(0, 5)][int]$SelectionVariants = 0,
    [switch]$IncludeOnDemand,
    [switch]$AllowManagementGroupScope,
    [ValidateRange(0, 10)][int]$SampleRows = 0,
    [ValidateRange(1, 5000)][int]$MaxRows = 1000,
    [ValidateRange(1, 5000)][int]$MaxRequests = 1500,
    [ValidateRange(10, 600)][int]$TimeoutSec = 120,
    [string[]]$Include,
    [ValidateSet('ARG', 'Logs', 'ARM', 'Metrics')][string[]]$Kind,
    [string]$OutputDirectory,
    [switch]$AcknowledgeCloudShellStorage,
    [switch]$PrepareExcel,
    [string]$ZipPath,
    [string]$ExcelPath,
    [switch]$ValidateOnly
)

$ErrorActionPreference = 'Stop'
$script:ExporterVersion = '1.0.2'
$script:MaxRequestsBound = $PSBoundParameters.ContainsKey('MaxRequests')

# Reviewed compact templates (file name -> SHA-256).
$script:ReviewedTemplates = @{
    'azure-security-posture-and-exposure-workbook-v1.0.2-compact-en-us.json' = '23c02f2985b3c4740a024e71d8303b78cf0fdf516c57e30343a13903a5734ef1'
    'azure-security-posture-and-exposure-workbook-v1.0.2-compact-pt-br.json' = '8b901f4a08c3dd662e8ed8fa6332d041d0069a9e1ed235442b0ebc7ecd9abbb3'
}
# Static inventory of the reviewed compact templates (asserted by -SelfTest).
$script:ExpectedInventory = [ordered]@{ ARG = 271; Logs = 58; ARM = 22; Metrics = 3; ParamQuery = 17 }

$script:GuidRx = '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
$script:ArmCharsRx = '^/[A-Za-z0-9/._()\-]+$'
$script:UnsafeValueRx = '[''"\\`{}\r\n]'
$script:ArmHost = 'management.azure.com'
$script:LaHost = 'api.loganalytics.io'
$script:ScopeParams = @('ManagementGroup', 'Subscription', 'Workspace')
$script:UiParams = @('Aba', 'MostrarOrientacoes')
$script:EvidenceParam = 'FontePlano'
$script:ArmUrlParamKeys = @('api-version', '$filter', '$select', '$top', '$expand')
# Reviewed expected resource types for ARM-ID selection parameters.
$script:ExpectedIdType = @{
    KeyVaultSel = 'microsoft.keyvault/vaults'
    ContaStorage = 'microsoft.storage/storageaccounts'
    RegistroACR = 'microsoft.containerregistry/registries'
    ContaIA = 'microsoft.cognitiveservices/accounts'
    m6_4_ContaIA = 'microsoft.cognitiveservices/accounts'
    ContasIAConsumo = 'microsoft.cognitiveservices/accounts'
    IdentidadeUAMI = 'microsoft.managedidentity/userassignedidentities'
    SelSubGv = 'subscription'; m8_2_SelSubCont = 'subscription'; SelSubAtv = 'subscription'
    m1_4_SelSubPim = 'subscription'; SelSubDf = 'subscription'; SelSubIA = 'subscription'
    LockSubscriptionValidated = 'subscription'
    Workspace = 'microsoft.operationalinsights/workspaces'
}

#region ---------- generic helpers ----------
function New-WbList { return , ([System.Collections.Generic.List[object]]::new()) }

function Get-WbSha256Text([string]$Text) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
    $hash = [System.Security.Cryptography.SHA256]::HashData($bytes)
    return ([System.BitConverter]::ToString($hash) -replace '-', '').ToLowerInvariant()
}

function Get-WbKey($Dict, [string]$Key) {
    if ($null -eq $Dict) { return $null }
    if ($Dict -is [System.Collections.IDictionary]) { if ($Dict.Contains($Key)) { return $Dict[$Key] } ; return $null }
    return $null
}

function ConvertTo-WbScalarString($Value) {
    if ($null -eq $Value) { return '' }
    if ($Value -is [string]) { return $Value }
    if ($Value -is [System.Collections.IDictionary] -or ($Value -is [System.Collections.IList])) {
        return (ConvertTo-Json -InputObject $Value -Depth 20 -Compress)
    }
    if ($Value -is [datetime]) { return $Value.ToUniversalTime().ToString('o') }
    if ($Value -is [bool]) { return $Value.ToString().ToLowerInvariant() }
    return [System.Convert]::ToString($Value, [System.Globalization.CultureInfo]::InvariantCulture)
}

function Get-WbSafeName([string]$Name) { return ($Name -replace '[^A-Za-z0-9_\-]', '_') }
#endregion

#region ---------- JSONPath subset (workbook ARM transformers) ----------
function Split-WbJsonPath([string]$Path) {
    if ([string]::IsNullOrEmpty($Path) -or $Path[0] -ne '$') { throw "WB-JSONPATH unsupported path: $Path" }
    $steps = New-WbList
    $i = 1
    while ($i -lt $Path.Length) {
        $rest = $Path.Substring($i)
        if ($rest.StartsWith('..')) {
            $steps.Add(@{ T = 'desc' }); $i += 2
            if ($i -lt $Path.Length -and $Path[$i] -ne '[') {
                $m = [regex]::Match($Path.Substring($i), '^[A-Za-z0-9_@\-]+')
                if (-not $m.Success) { throw "WB-JSONPATH unsupported path: $Path" }
                $steps.Add(@{ T = 'name'; V = $m.Value }); $i += $m.Length
            }
            continue
        }
        if ($rest[0] -eq '.') {
            $i++
            if ($i -lt $Path.Length -and $Path[$i] -eq '*') { $steps.Add(@{ T = 'wild' }); $i++; continue }
            $m = [regex]::Match($Path.Substring($i), '^[A-Za-z0-9_@\-]+')
            if (-not $m.Success) { throw "WB-JSONPATH unsupported path: $Path" }
            $steps.Add(@{ T = 'name'; V = $m.Value }); $i += $m.Length
            continue
        }
        if ($rest[0] -eq '[') {
            $close = $Path.IndexOf(']', $i)
            if ($close -lt 0) { throw "WB-JSONPATH unsupported path: $Path" }
            $inner = $Path.Substring($i + 1, $close - $i - 1)
            $i = $close + 1
            if ($inner -eq '*') { $steps.Add(@{ T = 'wild' }) }
            elseif ($inner -match '^\d+$') { $steps.Add(@{ T = 'index'; V = [int]$inner }) }
            elseif ($inner -match "^'([^']+)'$") { $steps.Add(@{ T = 'name'; V = $Matches[1] }) }
            elseif ($inner -match '^\?\(@\.([A-Za-z0-9_]+)\)$') { $steps.Add(@{ T = 'has'; V = $Matches[1] }) }
            else { throw "WB-JSONPATH unsupported path: $Path" }
            continue
        }
        throw "WB-JSONPATH unsupported path: $Path"
    }
    return , $steps
}

function Get-WbChildren($Node) {
    $out = New-WbList
    if ($Node -is [System.Collections.IDictionary]) { foreach ($v in $Node.Values) { $out.Add($v) } }
    elseif ($Node -is [System.Collections.IList] -and $Node -isnot [string]) { foreach ($v in $Node) { $out.Add($v) } }
    return , $out
}

function Add-WbDescendants($Node, $Acc) {
    $Acc.Add($Node)
    foreach ($c in (Get-WbChildren $Node)) {
        if ($c -is [System.Collections.IDictionary] -or ($c -is [System.Collections.IList] -and $c -isnot [string])) { Add-WbDescendants $c $Acc }
    }
}

function Invoke-WbJsonPath($Root, [string]$Path) {
    $steps = Split-WbJsonPath $Path
    $nodes = New-WbList
    $nodes.Add($Root)
    foreach ($s in $steps) {
        $next = New-WbList
        foreach ($n in $nodes) {
            switch ($s.T) {
                'name' { if ($n -is [System.Collections.IDictionary] -and $n.Contains($s.V)) { $next.Add($n[$s.V]) } }
                'wild' { foreach ($c in (Get-WbChildren $n)) { $next.Add($c) } }
                'index' { if ($n -is [System.Collections.IList] -and $n -isnot [string] -and $s.V -lt $n.Count) { $next.Add($n[$s.V]) } }
                'desc' { Add-WbDescendants $n $next }
                'has' {
                    foreach ($c in (Get-WbChildren $n)) {
                        if ($c -is [System.Collections.IDictionary] -and $c.Contains($s.V) -and $null -ne $c[$s.V]) { $next.Add($c) }
                    }
                }
            }
        }
        $nodes = $next
    }
    return , $nodes
}

function Convert-WbJsonPathTable($Root, $Settings) {
    $rows = New-WbList
    $tablePath = [string](Get-WbKey $Settings 'tablePath')
    $cols = @(Get-WbKey $Settings 'columns')
    $items = Invoke-WbJsonPath $Root $tablePath
    foreach ($r in $items) {
        $row = [ordered]@{}
        if ($cols.Count -eq 0 -or $null -eq $cols[0]) {
            if ($r -is [System.Collections.IDictionary]) { foreach ($k in $r.Keys) { $row[[string]$k] = $r[$k] } } else { $row['value'] = $r }
        }
        else {
            foreach ($c in $cols) {
                $vals = Invoke-WbJsonPath $r ([string]$c['path'])
                $cid = [string]$c['columnid']
                if ($vals.Count -eq 0) { $row[$cid] = $null } elseif ($vals.Count -eq 1) { $row[$cid] = $vals[0] } else { $row[$cid] = $vals.ToArray() }
            }
        }
        $rows.Add($row)
    }
    return , $rows
}
#endregion

#region ---------- template model ----------
function Get-WbTemplate([string]$Path) {
    $full = (Resolve-Path -LiteralPath $Path).ProviderPath
    $bytes = [System.IO.File]::ReadAllBytes($full)
    $sha = [Convert]::ToHexString([System.Security.Cryptography.SHA256]::HashData($bytes)).ToLowerInvariant()
    $name = [System.IO.Path]::GetFileName($full)
    $reviewed = $script:ReviewedTemplates.ContainsKey($name) -and $script:ReviewedTemplates[$name] -eq $sha
    $anyReviewed = $script:ReviewedTemplates.Values -contains $sha
    $canonical = if ($anyReviewed) { @($script:ReviewedTemplates.Keys | Where-Object { $script:ReviewedTemplates[$_] -eq $sha } | Sort-Object)[0] }
    if ($anyReviewed -and -not $reviewed) { $name = $canonical + ' (renamed copy)' }
    $json = ConvertFrom-Json -InputObject ([System.Text.Encoding]::UTF8.GetString($bytes).TrimStart([char]0xFEFF)) -AsHashtable -Depth 200
    $identity = if ($anyReviewed -and $canonical -match '-workbook-v([0-9]+\.[0-9]+\.[0-9]+)-compact-(en-us|pt-br)\.json$') { @{ Release = $Matches[1]; Language = $Matches[2] } }
    return @{ Path = $full; Name = $name; Sha256 = $sha; Reviewed = $anyReviewed; Json = $json; Identity = $identity }
}

function Get-WbTokenNames([string]$Text, $Known) {
    $found = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $formatted = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    if ([string]::IsNullOrEmpty($Text)) { return @{ Names = @(); Formatted = @() } }
    foreach ($m in [regex]::Matches($Text, '\{([A-Za-z_][A-Za-z0-9_]*)(:[^{}]*)?\}')) {
        $n = $m.Groups[1].Value
        if ($Known.Contains($n)) {
            if ($m.Groups[2].Success) { [void]$formatted.Add($n) } else { [void]$found.Add($n) }
        }
    }
    return @{ Names = @($found); Formatted = @($formatted) }
}

function Add-WbNodes {
    param($Items, $Conds, [string[]]$Path, [bool]$Explicit, $Model)
    foreach ($it in $Items) {
        $Model.Seq++
        $all = New-WbList
        foreach ($c in $Conds) { $all.Add($c) }
        $cv = Get-WbKey $it 'conditionalVisibility'
        if ($cv) { $all.Add($cv) }
        $cvs = Get-WbKey $it 'conditionalVisibilities'
        if ($cvs) { foreach ($c in $cvs) { $all.Add($c) } }
        $type = [int](Get-WbKey $it 'type')
        $content = Get-WbKey $it 'content'
        $name = [string](Get-WbKey $it 'name')
        $node = @{ Seq = $Model.Seq; Name = $name; Type = $type; Item = $it; Content = $content; Conds = $all; Path = ($Path -join ' > '); Explicit = $Explicit; Kind = $null; Title = [string](Get-WbKey $content 'title') }
        switch ($type) {
            9 {
                $node.Kind = 'ParamItem'
                $node.Params = New-WbList
                foreach ($p in @(Get-WbKey $content 'parameters')) {
                    if ($null -eq $p) { continue }
                    $pd = @{ Name = [string]$p['name']; Type = [int]$p['type']; Def = $p; ItemName = $name; Seq = $Model.Seq; Conds = $all; Explicit = $Explicit
                        HasQuery = -not [string]::IsNullOrEmpty([string](Get-WbKey $p 'query')); Class = $null; Label = [string](Get-WbKey $p 'label') }
                    $node.Params.Add($pd)
                    $Model.Params[$pd.Name] = $pd
                }
            }
            3 {
                $qt = Get-WbKey $content 'queryType'
                $node.Kind = switch ($qt) { 0 { 'Logs' } 1 { 'ARG' } 12 { 'ARM' } default { 'Unsupported' } }
                $efn = Get-WbKey $content 'exportFieldName'
                $epn = Get-WbKey $content 'exportParameterName'
                if ($efn -and $epn) { $Model.Exports[[string]$epn] = @{ Name = [string]$epn; Source = $name; Field = [string]$efn; Default = (Get-WbKey $content 'exportDefaultValue'); Class = 'export' } }
                foreach ($ep in @(Get-WbKey $content 'exportedParameters')) {
                    if ($null -eq $ep) { continue }
                    $Model.Exports[[string]$ep['parameterName']] = @{ Name = [string]$ep['parameterName']; Source = $name; Field = [string]$ep['fieldName']; Default = (Get-WbKey $ep 'defaultValue'); Class = 'export' }
                }
            }
            10 { $node.Kind = 'Metrics' }
            11 {
                $node.Kind = 'Links'
                $links = @(Get-WbKey $content 'links' | Where-Object { $null -ne $_ -and [string]$_['linkTarget'] -eq 'parameter' -and -not [string]::IsNullOrEmpty([string]$_['cellValue']) })
                foreach ($pn in @($links | ForEach-Object { [string]$_['cellValue'] } | Select-Object -Unique)) {
                    if ($Model.Params.Contains($pn)) { continue }
                    $opts = @($links | Where-Object { [string]$_['cellValue'] -eq $pn } | ForEach-Object { @{ value = [string]$_['subTarget']; label = [string]$_['linkLabel'] } })
                    $def = @{ name = $pn; type = 11; value = $opts[0]['value']; jsonData = (ConvertTo-Json -InputObject @($opts) -Compress) }
                    $pd = @{ Name = $pn; Type = 11; Def = $def; ItemName = $name; Seq = $Model.Seq; Conds = $all; Explicit = $Explicit; HasQuery = $false; Class = $null; Label = '' }
                    $Model.Params[$pn] = $pd
                }
            }
            12 { $node.Kind = 'Group' }
            default { $node.Kind = 'Other' }
        }
        $Model.Nodes.Add($node)
        if ($type -eq 12) {
            $isExplicit = $Explicit -or ([string](Get-WbKey $content 'loadType') -eq 'explicit')
            Add-WbNodes -Items @(Get-WbKey $content 'items') -Conds $all -Path (@($Path) + $name) -Explicit $isExplicit -Model $Model
        }
    }
}

function Get-WbUnitText($Node) {
    if ($Node.Kind -eq 'Metrics') { return (ConvertTo-Json -InputObject @(Get-WbKey $Node.Content 'resourceIds') -Compress) }
    return [string](Get-WbKey $Node.Content 'query')
}

function Get-WbModel($Template) {
    $model = @{ Seq = 0; Nodes = (New-WbList); Params = [ordered]@{}; Exports = [ordered]@{}; Units = (New-WbList); Known = $null; SelectionDriven = $null; ArmIdParams = $null; Counts = [ordered]@{} }
    Add-WbNodes -Items @($Template.Json['items']) -Conds @() -Path @() -Explicit $false -Model $model
    $known = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($k in $model.Params.Keys) { [void]$known.Add($k) }
    foreach ($k in $model.Exports.Keys) { [void]$known.Add($k) }
    $model.Known = $known
    foreach ($pd in $model.Params.Values) {
        $def = $pd.Def
        $dv = Get-WbKey $def 'value'
        $pd.Class = if ($script:ScopeParams -contains $pd.Name) { 'scope' }
        elseif ($pd.Name -eq $script:EvidenceParam) { 'evidence-source' }
        elseif ($script:UiParams -contains $pd.Name -or $pd.Name -like 'Secao*') { 'ui' }
        elseif ($pd.Type -eq 10) { 'toggle' }
        elseif ($pd.HasQuery -and $pd.Type -eq 1) { 'derived' }
        elseif ($pd.HasQuery -and ($pd.Type -eq 2 -or $pd.Type -eq 5)) { if (@($dv) -contains 'value::all') { 'all' } else { 'selection' } }
        elseif ($pd.Type -eq 4) { 'timerange' }
        elseif ($pd.Type -eq 2) { 'dropdown' }
        else { 'text' }
        $pd.QueryTokens = if ($pd.HasQuery) { (Get-WbTokenNames ([string]$def['query']) $known).Names } else { @() }
    }
    # selection-driven closure (exports, selection params and derived params depending on them)
    $sel = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($k in $model.Exports.Keys) { [void]$sel.Add($k) }
    foreach ($pd in $model.Params.Values) { if ($pd.Class -eq 'selection') { [void]$sel.Add($pd.Name) } }
    do {
        $changed = $false
        foreach ($pd in $model.Params.Values) {
            if ($pd.Class -eq 'derived' -and -not $sel.Contains($pd.Name)) {
                foreach ($t in $pd.QueryTokens) { if ($sel.Contains($t)) { [void]$sel.Add($pd.Name); $changed = $true; break } }
            }
        }
    } while ($changed)
    $model.SelectionDriven = $sel
    $armIds = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $id = 0
    foreach ($n in $model.Nodes) {
        if ($n.Kind -in @('ARG', 'Logs', 'ARM', 'Metrics', 'Unsupported')) {
            $id++
            $tok = Get-WbTokenNames (Get-WbUnitText $n) $known
            $u = @{ Id = ('U{0:D3}' -f $id); Node = $n; Kind = $n.Kind; Name = $n.Name; Tokens = $tok.Names; Formatted = $tok.Formatted; IsParam = $false; Param = $null }
            $n.Unit = $u
            $model.Units.Add($u)
            if ($n.Kind -eq 'ARM') {
                try { $a = [string]$n.Content['query'] | ConvertFrom-Json -AsHashtable -Depth 50; if ([string]$a['path'] -match '^\{([A-Za-z0-9_]+)\}') { [void]$armIds.Add($Matches[1]) } } catch { }
            }
            if ($n.Kind -eq 'Metrics') { foreach ($r in @(Get-WbKey $n.Content 'resourceIds')) { if ([string]$r -match '^\{([A-Za-z0-9_]+)\}$') { [void]$armIds.Add($Matches[1]) } } }
        }
        elseif ($n.Kind -eq 'ParamItem') {
            foreach ($pd in $n.Params) {
                if ($pd.HasQuery) {
                    $id++
                    $tok = Get-WbTokenNames ([string]$pd.Def['query']) $known
                    $u = @{ Id = ('U{0:D3}' -f $id); Node = $n; Kind = 'ParamQuery'; Name = $pd.Name; Tokens = $tok.Names; Formatted = $tok.Formatted; IsParam = $true; Param = $pd }
                    $pd.Unit = $u
                    $model.Units.Add($u)
                }
            }
        }
    }
    $model.ArmIdParams = $armIds
    foreach ($k in @('ARG', 'Logs', 'ARM', 'Metrics', 'ParamQuery', 'Unsupported')) { $model.Counts[$k] = @($model.Units | Where-Object { $_.Kind -eq $k }).Count }
    $model.Counts['TextItems'] = @($model.Nodes | Where-Object { $_.Type -eq 1 }).Count
    $model.Counts['Groups'] = @($model.Nodes | Where-Object { $_.Type -eq 12 }).Count
    $model.Counts['ParamItems'] = @($model.Nodes | Where-Object { $_.Type -eq 9 }).Count
    $model.Counts['Parameters'] = $model.Params.Count
    $model.Counts['SelectionExports'] = $model.Exports.Count
    return $model
}

function Get-WbParamDef($Model, [string]$Name) {
    if ($Model.Params.Contains($Name)) { return $Model.Params[$Name] }
    if ($Model.Exports.Contains($Name)) { return $Model.Exports[$Name] }
    return $null
}

function Get-WbUnitClosure($Model, $Unit) {
    $set = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $queue = [System.Collections.Generic.Queue[string]]::new()
    foreach ($t in $Unit.Tokens) { $queue.Enqueue($t) }
    $conds = if ($Unit.IsParam) { $Unit.Param.Conds } else { $Unit.Node.Conds }
    foreach ($c in $conds) { $queue.Enqueue([string]$c['parameterName']) }
    while ($queue.Count -gt 0) {
        $n = $queue.Dequeue()
        if (-not $set.Add($n)) { continue }
        $pd = Get-WbParamDef $Model $n
        if ($pd -and $pd.Class -eq 'derived') { foreach ($t in $pd.QueryTokens) { $queue.Enqueue($t) } }
    }
    return , $set
}
#endregion

#region ---------- validation ----------
function Test-WbArmIdInScope([string]$Id, [string]$ExpectedType) {
    if ([string]::IsNullOrEmpty($Id)) { return 'empty value' }
    if ($Id.Length -gt 1024 -or $Id -notmatch $script:ArmCharsRx -or $Id.Contains('..') -or $Id.Contains('//')) { return 'not a safe ARM resource ID' }
    if ($ExpectedType -eq 'subscription') {
        if ($Id -notmatch '^/subscriptions/([0-9a-fA-F-]{36})$') { return 'expected /subscriptions/{guid}' }
        if (-not $script:Cfg.Subs.Contains($Matches[1].ToLowerInvariant())) { return 'subscription outside the allowlist' }
        return $null
    }
    if ($script:Cfg.WorkspaceId -and $Id.ToLowerInvariant() -eq $script:Cfg.WorkspaceId) { return $null }
    if ($Id -notmatch '^/subscriptions/([0-9a-fA-F-]{36})/resourceGroups/[^/]+/providers/([^/]+)/([^/]+)/[^/]+$') { return 'expected a top-level resource ID' }
    $sub = $Matches[1].ToLowerInvariant(); $rt = ('{0}/{1}' -f $Matches[2], $Matches[3]).ToLowerInvariant()
    if (-not $script:Cfg.Subs.Contains($sub)) { return 'resource outside the subscription allowlist' }
    if ($ExpectedType -and $rt -ne $ExpectedType) { return "unexpected resource type $rt" }
    return $null
}

function Test-WbSelectionValue($Model, [string]$Name, $Value) {
    $vals = @($Value)
    if ($vals.Count -gt 200) { return 'too many values' }
    foreach ($v in $vals) {
        $s = ConvertTo-WbScalarString $v
        if ($s.Length -gt 1024) { return 'value too long' }
        if ($s -match $script:UnsafeValueRx) { return 'value contains quote, backslash, brace, backtick or newline' }
        if ($Model.ArmIdParams.Contains($Name)) {
            $r = Test-WbArmIdInScope $s ($script:ExpectedIdType[$Name])
            if ($r) { return $r }
        }
    }
    return $null
}

function Get-WbJsonDataValues($Pd) {
    $jd = Get-WbKey $Pd.Def 'jsonData'
    if (-not $jd) { return @() }
    try { return @((ConvertFrom-Json -InputObject ([string]$jd) -AsHashtable) | ForEach-Object { [string]$_['value'] }) } catch { return @() }
}

function Test-WbOverride($Model, [string]$Name, $Value) {
    $pd = Get-WbParamDef $Model $Name
    if (-not $pd) { return "unknown parameter '$Name'" }
    switch ($pd.Class) {
        'scope' { return "scope parameter '$Name' must be set with -ManagementGroupId/-SubscriptionId/-WorkspaceResourceId" }
        'ui' { return "'$Name' is a UI selector (tabs/sections); all panels are exported regardless" }
        'toggle' { return "'$Name' is an on-demand toggle; use -IncludeOnDemand" }
        'derived' { return "'$Name' is computed by a template query and cannot be overridden" }
        'all' { return "'$Name' defaults to all values in scope and cannot be narrowed here" }
        'evidence-source' {
            if ($Value -isnot [string] -or (Get-WbJsonDataValues $pd) -cnotcontains $Value) { return "$Name must be one of: $((Get-WbJsonDataValues $pd) -join ', ')" }
            return $null
        }
        'dropdown' { $ok = Get-WbJsonDataValues $pd; if ($ok -notcontains [string]$Value) { return "'$Value' is not an allowed value for $Name ($($ok -join ', '))" }; return $null }
        'timerange' {
            $allowed = @(Get-WbKey (Get-WbKey $pd.Def 'typeSettings') 'selectableValues' | ForEach-Object { [long]$_['durationMs'] })
            if ($allowed -notcontains [long]$Value) { return "$Name must be one of (ms): $($allowed -join ', ')" }
            return $null
        }
        'text' {
            $dv = Get-WbKey $pd.Def 'value'
            if (-not [string]::IsNullOrEmpty([string]$dv)) { return "'$Name' is static template text" }
            if ([string]$Value -match $script:UnsafeValueRx -or ([string]$Value).Length -gt 512) { return "unsafe value for $Name" }
            return $null
        }
        default { return (Test-WbSelectionValue $Model $Name $Value) }
    }
}
#endregion

#region ---------- request policy gate and transport ----------
function Test-WbArmPathScope([string]$Path) {
    if ($Path -notmatch $script:ArmCharsRx -or $Path.Contains('..') -or $Path.Contains('//')) { return 'unsafe ARM path' }
    $lp = $Path.ToLowerInvariant()
    if ($script:Cfg.WorkspaceId -and ($lp -eq $script:Cfg.WorkspaceId -or $lp.StartsWith($script:Cfg.WorkspaceId + '/'))) { return $null }
    if ($Path -match '^/subscriptions/([0-9a-fA-F-]{36})(/|$)') {
        if ($script:Cfg.Subs.Contains($Matches[1].ToLowerInvariant())) { return $null }
        return 'subscription outside the allowlist'
    }
    return 'path outside the approved scope'
}

function Assert-WbRequestAllowed([string]$Method, [string]$Uri, [string]$Body) {
    $u = [uri]$Uri
    if ($u.Scheme -ne 'https' -or $u.UserInfo -or -not $u.IsDefaultPort) { throw "WB-POLICY scheme/port/userinfo refused" }
    $hostName = $u.Host.ToLowerInvariant(); $path = $u.AbsolutePath
    $qs = [System.Web.HttpUtility]::ParseQueryString($u.Query)
    $api = $qs['api-version']
    if ($Method -eq 'GET') {
        if ($hostName -ne $script:ArmHost) { throw "WB-POLICY GET host refused: $hostName" }
        if (-not $api) { throw 'WB-POLICY api-version required' }
        $r = Test-WbArmPathScope $path
        if ($r) { throw "WB-POLICY $r" }
        return 'arm-get'
    }
    if ($Method -ne 'POST') { throw "WB-POLICY method refused: $Method" }
    if ($hostName -eq $script:ArmHost -and $path -eq '/providers/Microsoft.ResourceGraph/resources' -and $api -eq '2024-04-01') {
        $b = ConvertFrom-Json -InputObject $Body -AsHashtable
        if ($b.Contains('managementGroups')) { throw 'WB-POLICY ARG managementGroups scope refused' }
        $subs = @($b['subscriptions'])
        if ($subs.Count -eq 0) { throw 'WB-POLICY ARG tenant-wide scope refused' }
        foreach ($s in $subs) { if (-not $script:Cfg.Subs.Contains(([string]$s).ToLowerInvariant())) { throw "WB-POLICY ARG subscription outside allowlist" } }
        return 'arg'
    }
    if ($hostName -eq $script:ArmHost -and $path -match '^/subscriptions/([0-9a-fA-F-]{36})/providers/Microsoft\.CostManagement/query$' -and $api -eq '2023-11-01') {
        if (-not $script:Cfg.Subs.Contains($Matches[1].ToLowerInvariant())) { throw 'WB-POLICY cost query outside allowlist' }
        return 'cost'
    }
    if ($hostName -eq $script:ArmHost -and $path -match '^/providers/Microsoft\.Management/managementGroups/([^/]+)/providers/Microsoft\.CostManagement/query$' -and $api -eq '2023-11-01') {
        if (-not $script:Cfg.AllowMg -or $Matches[1] -ne $script:Cfg.MG) { throw 'WB-POLICY management-group cost query refused' }
        return 'cost-mg'
    }
    if ($hostName -eq $script:LaHost -and $path -match '^/v1/workspaces/([0-9a-fA-F-]{36})/query$') {
        if (-not $script:Cfg.WorkspaceCustomerId -or $Matches[1].ToLowerInvariant() -ne $script:Cfg.WorkspaceCustomerId) { throw 'WB-POLICY Logs workspace not the verified workspace' }
        return 'logs'
    }
    throw "WB-POLICY POST target refused: $hostName$path"
}

function Get-WbToken([string]$Resource) {
    $c = $script:TokenCache[$Resource]
    if ($c -and $c.Expires -gt [datetime]::UtcNow.AddMinutes(5)) { return $c.Token }
    $t = Get-AzAccessToken -ResourceUrl $Resource -TenantId $script:Cfg.Tenant -ErrorAction Stop -WarningAction SilentlyContinue
    $tok = $t.Token
    if ($tok -is [securestring]) { $tok = ConvertFrom-SecureString -SecureString $tok -AsPlainText }
    $exp = [datetime]::UtcNow.AddMinutes(30)
    try { if ($t.ExpiresOn) { $exp = $t.ExpiresOn.UtcDateTime } } catch { }
    $script:TokenCache[$Resource] = @{ Token = $tok; Expires = $exp }
    return $tok
}

# Resource Graph returns the user quota in every response; wait for the reset instead of drawing a 429.
function Wait-WbArgQuota($Headers) {
    try {
        $left = @($Headers['x-ms-user-quota-remaining'])[0]
        $reset = @($Headers['x-ms-user-quota-resets-after'])[0]
        if ($null -eq $left -or [int]$left -gt 1) { return }
        $wait = 5
        $ts = [timespan]::Zero
        if ($reset -and [timespan]::TryParse([string]$reset, [ref]$ts)) { $wait = [math]::Ceiling($ts.TotalSeconds) }
        Start-Sleep -Seconds ([int][math]::Min(60, [math]::Max(1, $wait)))
    }
    catch { }
}

function Invoke-WbHttp([string]$Method, [string]$Uri, [string]$Body) {
    $target = Assert-WbRequestAllowed -Method $Method -Uri $Uri -Body $Body
    if ($script:RequestCount -ge $script:Cfg.MaxRequests) { throw 'WB-BUDGET request budget exhausted' }
    $script:RequestCount++
    $request = [ordered]@{ n = $script:RequestCount; method = $Method; target = $target; host = ([uri]$Uri).Host; path = ([uri]$Uri).AbsolutePath }
    $script:RequestLog.Add($request)
    if ($script:Cfg.Zip) {
        if ($script:ActiveUnit) { $request.unit = $script:ActiveUnit.id; $request.variant = $script:ActiveUnit.variant }
        Add-WbJournal 'requests' $request
    }
    if ($script:MockTransport) { return (& $script:MockTransport $Method $Uri $Body) }
    $resource = if (([uri]$Uri).Host -eq $script:LaHost) { 'https://api.loganalytics.io' } else { 'https://management.azure.com/' }
    $attempt = 0
    while ($true) {
        $attempt++
        $headers = @{ Authorization = 'Bearer ' + (Get-WbToken $resource) }
        $p = @{ Method = $Method; Uri = $Uri; Headers = $headers; MaximumRedirection = 0; SkipHttpErrorCheck = $true; TimeoutSec = $script:Cfg.TimeoutSec; ErrorAction = 'Stop' }
        if ($Method -eq 'POST') { $p.Body = [System.Text.Encoding]::UTF8.GetBytes($Body); $p.ContentType = 'application/json; charset=utf-8' }
        try { $resp = Invoke-WebRequest @p }
        catch [System.Management.Automation.PipelineStoppedException] { throw }
        catch {
            $msg = $_.Exception.Message
            if ($msg -match 'redirect') { return @{ Status = 399; Content = '{"error":{"code":"RedirectRefused"}}' } }
            if ($msg -match 'time(d)? ?out|canceled') { return @{ Status = 408; Content = '{"error":{"code":"ClientTimeout"}}' } }
            return @{ Status = 599; Content = (ConvertTo-Json @{ error = @{ code = 'TransportError'; message = $msg } } -Compress) }
        }
        $status = [int]$resp.StatusCode
        $content = $resp.Content
        if ($content -is [byte[]]) { $content = [System.Text.Encoding]::UTF8.GetString($content) }
        if ($status -ge 300 -and $status -lt 400) { return @{ Status = 399; Content = '{"error":{"code":"RedirectRefused"}}' } }
        if (($status -eq 429 -or $status -eq 503) -and $attempt -le 5) {
            $ra = [math]::Min(60, 5 * [math]::Pow(2, $attempt - 1))
            try { $h = $resp.Headers['Retry-After']; if ($h) { $ra = [math]::Min(60, [int](@($h)[0])) } } catch { }
            Start-Sleep -Seconds ([math]::Max(1, [int]$ra))
            continue
        }
        if ($status -eq 200 -and ([uri]$Uri).AbsolutePath -ceq '/providers/Microsoft.ResourceGraph/resources') { Wait-WbArgQuota $resp.Headers }
        return @{ Status = $status; Content = [string]$content }
    }
}

function Get-WbErrorState([int]$Status, [string]$Content) {
    $code = ''; $msg = ''
    try { $e = (ConvertFrom-Json -InputObject $Content -AsHashtable)['error']; $code = [string]$e['code']; $msg = [string]$e['message'] } catch { }
    if ($msg.Length -gt 300) { $msg = $msg.Substring(0, 300) }
    $state = switch ($Status) {
        { $_ -in 401, 403 } { 'denied'; break }
        404 { 'error-not-found'; break }
        399 { 'blocked-redirect'; break }
        408 { 'error-timeout'; break }
        429 { 'error-throttled'; break }
        { $_ -ge 500 } { 'error-service'; break }
        default { 'error-request' }
    }
    return @{ State = $state; Reason = ("HTTP {0} {1} {2}" -f $Status, $code, $msg).Trim() }
}
#endregion

#region ---------- parameter state ----------
function New-WbState { return @{ Values = @{}; Rows = @{}; RowsComplete = @{} } }

function Copy-WbState($State) {
    $n = New-WbState
    foreach ($k in $State.Values.Keys) { $n.Values[$k] = $State.Values[$k] }
    $n.Rows = $State.Rows; $n.RowsComplete = $State.RowsComplete
    return $n
}

function Set-WbValue($State, [string]$Name, $Raw, [string]$Status, [string]$Source) {
    $State.Values[$Name] = @{ Raw = $Raw; Status = $Status; Source = $Source }
}

function Format-WbParamValue($Pd, $V) {
    $raw = $V.Raw
    if ($raw -is [System.Collections.IList] -and $raw -isnot [string]) {
        $q = [string](Get-WbKey $Pd.Def 'quote'); if (-not (Get-WbKey $Pd.Def 'quote') -and -not ($Pd.Def -is [System.Collections.IDictionary] -and $Pd.Def.Contains('quote'))) { $q = "'" }
        $d = [string](Get-WbKey $Pd.Def 'delimiter'); if ([string]::IsNullOrEmpty($d)) { $d = ',' }
        return (@($raw | ForEach-Object { $q + (ConvertTo-WbScalarString $_) + $q }) -join $d)
    }
    if ($raw -is [System.Collections.IDictionary]) { return [string](Get-WbKey $raw 'durationMs') }
    return (ConvertTo-WbScalarString $raw)
}

function Initialize-WbStaticValue($Model, $State, $Pd) {
    $def = $Pd.Def
    $dv = Get-WbKey $def 'value'
    if ($null -eq $dv) {
        $jd = Get-WbKey $def 'jsonData'
        if ($jd) {
            $opts = @(ConvertFrom-Json -InputObject ([string]$jd) -AsHashtable)
            $selOpt = @($opts | Where-Object { $_['selected'] })
            if ($selOpt.Count -gt 0) { $dv = [string]$selOpt[0]['value'] } elseif ($opts.Count -gt 0) { $dv = [string]$opts[0]['value'] }
        }
    }
    if ($null -eq $dv) { $dv = '' }
    $src = 'default'
    if ($script:Cfg.Overrides.ContainsKey($Pd.Name)) { $dv = $script:Cfg.Overrides[$Pd.Name]; $src = 'override' }
    if ($Pd.Class -eq 'timerange' -and $dv -isnot [System.Collections.IDictionary]) { $dv = @{ durationMs = [long]$dv } }
    Set-WbValue $State $Pd.Name $dv 'resolved' $src
}
#endregion

#region ---------- unit resolution ----------
function Test-WbCondition($Cond, [string]$Actual) {
    $exp = [string](Get-WbKey $Cond 'value')
    switch ([string](Get-WbKey $Cond 'comparison')) {
        'isEqualTo' { return @{ Ok = $true; Result = ($Actual -eq $exp) } }
        'isNotEqualTo' { return @{ Ok = $true; Result = ($Actual -ne $exp) } }
        default { return @{ Ok = $false; Result = $false } }
    }
}

function Resolve-WbUnit($Model, $State, $Unit) {
    $r = @{ State = $null; Reason = $null; NeedsSelection = (New-WbList); Values = @{}; OnDemand = [bool]$Unit.Node.Explicit; EvidenceSource = $null }
    $conds = if ($Unit.IsParam) { $Unit.Param.Conds } else { $Unit.Node.Conds }
    $hidden = New-WbList; $runtime = New-WbList; $failed = New-WbList; $unsupported = New-WbList
    $branches = @($conds | Where-Object { $_['parameterName'] -eq $script:EvidenceParam })
    if ($branches.Count) {
        $pd = Get-WbParamDef $Model $script:EvidenceParam
        $source = [string]$branches[0]['value']
        $scope = @(Get-WbKey $Unit.Node.Content 'crossComponentResources')
        if ($branches.Count -ne 1 -or $branches[0]['comparison'] -ne 'isEqualTo' -or
            $Unit.Kind -ne 'ARG' -or $scope.Count -ne 1 -or $scope[0] -ne '{Subscription}' -or
            $Unit.Tokens -contains $script:EvidenceParam -or $Unit.Formatted -contains $script:EvidenceParam -or
            -not $pd -or (Get-WbJsonDataValues $pd) -cnotcontains $source) {
            $r.State = 'blocked-unsupported'; $r.Reason = 'unsupported evidence-source branch definition'; return $r
        }
        $r.EvidenceSource = $source
    }
    foreach ($c in $conds) {
        $p = [string](Get-WbKey $c 'parameterName')
        $pd = Get-WbParamDef $Model $p
        if ($pd -and $pd.Class -eq 'ui') { continue }
        $v = $State.Values[$p]
        if ($p -eq $script:EvidenceParam -and -not $script:Cfg.Overrides.ContainsKey($p)) {
            $v = @{ Raw = $r.EvidenceSource; Status = 'resolved'; Source = 'template-branch' }
        }
        if ($pd -and $pd.Class -eq 'toggle') {
            $actual = if ($v) { [string](Format-WbParamValue $pd $v) } else { '' }
            $t = Test-WbCondition $c $actual
            if (-not $t.Ok) { $unsupported.Add($p) } elseif (-not $t.Result) { $r.OnDemand = $true }
            continue
        }
        if (-not $v) { if ($Model.SelectionDriven.Contains($p)) { $r.NeedsSelection.Add($p) } else { $runtime.Add($p) }; continue }
        if ($v.Status -eq 'plan-unknown') { if ($Model.SelectionDriven.Contains($p)) { $r.NeedsSelection.Add($p) } else { $runtime.Add($p) }; continue }
        if ($v.Status -ne 'resolved') { $failed.Add($p); continue }
        $t = Test-WbCondition $c (Format-WbParamValue $pd $v)
        if (-not $t.Ok) { $unsupported.Add($p); continue }
        if (-not $t.Result) {
            if ($Model.SelectionDriven.Contains($p)) { $r.NeedsSelection.Add($p) }
            else { $hidden.Add(('{0} {1} "{2}"' -f $p, $c['comparison'], $c['value'])) }
        }
    }
    $unresolved = New-WbList
    foreach ($t in $Unit.Formatted) { $unsupported.Add('{' + $t + ':format}') }
    foreach ($t in $Unit.Tokens) {
        $pd = Get-WbParamDef $Model $t
        $v = $State.Values[$t]
        if (-not $v) { if ($Model.SelectionDriven.Contains($t)) { $r.NeedsSelection.Add($t) } else { $unresolved.Add($t) }; continue }
        if ($v.Status -eq 'plan-unknown') { if ($Model.SelectionDriven.Contains($t)) { $r.NeedsSelection.Add($t) } else { $runtime.Add($t) }; continue }
        if ($v.Status -ne 'resolved') { $failed.Add($t); continue }
        if ($Model.SelectionDriven.Contains($t) -and [string]::IsNullOrEmpty((Format-WbParamValue $pd $v))) { $r.NeedsSelection.Add($t); continue }
        if ($v.Source -in @('override', 'variant', 'auto') -or $Model.SelectionDriven.Contains($t)) {
            $bad = Test-WbSelectionValue $Model $t $v.Raw
            if ($bad) { $r.State = 'blocked-invalid-value'; $r.Reason = "$t : $bad"; return $r }
        }
        $r.Values[$t] = Format-WbParamValue $pd $v
    }
    if ($unsupported.Count) { $r.State = 'blocked-unsupported'; $r.Reason = 'unsupported condition/token: ' + ($unsupported -join ', '); return $r }
    if ($hidden.Count) {
        $r.State = if (@($hidden | Where-Object { $_ -like 'Workspace isNotEqualTo*' }).Count) { 'skipped-no-workspace' } else { 'skipped-hidden-in-this-state' }
        $r.Reason = 'workbook hides this panel when: ' + ($hidden -join '; '); return $r
    }
    if (($Unit.Kind -eq 'Logs' -or $Unit.Tokens -contains 'Workspace') -and -not $script:Cfg.WorkspaceId) { $r.State = 'skipped-no-workspace'; $r.Reason = 'no -WorkspaceResourceId'; return $r }
    if ($r.OnDemand -and -not $script:Cfg.IncludeOnDemand) { $r.State = 'skipped-on-demand'; $r.Reason = 'behind an explicit load button/toggle in the workbook; use -IncludeOnDemand'; return $r }
    if ($failed.Count) { $r.State = 'blocked-dependency'; $r.Reason = 'parameter(s) not resolved: ' + (@($failed | Select-Object -Unique) -join ', '); return $r }
    if ($r.NeedsSelection.Count) { $r.State = 'needs-selection'; $r.Reason = 'requires selection: ' + (@($r.NeedsSelection | Select-Object -Unique) -join ', '); return $r }
    if ($unresolved.Count) { $r.State = 'blocked-unresolved-token'; $r.Reason = 'unresolved: ' + ($unresolved -join ', '); return $r }
    if ($runtime.Count) { $r.State = 'planned-runtime-dependent'; $r.Reason = 'depends on runtime parameter(s): ' + (@($runtime | Select-Object -Unique) -join ', '); return $r }
    $r.State = 'resolved'
    return $r
}

function Expand-WbText([string]$Text, $Values) {
    return [regex]::Replace($Text, '\{([A-Za-z_][A-Za-z0-9_]*)\}', {
            param($m)
            $n = $m.Groups[1].Value
            if ($Values.ContainsKey($n)) { return [string]$Values[$n] }
            return $m.Value
        })
}
#endregion

#region ---------- request builders and executors ----------
function Get-WbScopeSubs($Ccr) {
    $c = @($Ccr | ForEach-Object { [string]$_ })
    if ($c -contains '{Subscription}') { return @{ Subs = $script:Cfg.SubList; Note = $null } }
    if ($c -contains 'value::all') { return @{ Subs = $script:Cfg.SubList; Note = 'template scope is all visible subscriptions; ran against the explicit allowlist only (scoped variant, not portal parity)' } }
    return $null
}

# The workbook grids end with "| take 1000" (portal display cap). Under -Full that final operator is the
# only query change: it is dropped so the export is not capped. Any other row operator is kept.
$script:TemplateRowCap = 1000
function Remove-WbTemplateRowCap([string]$Query) {
    $m = [regex]::Match($Query, '(?s)^(.*\S)\s*\|\s*take\s+' + $script:TemplateRowCap + '\s*$')
    if ($m.Success) { return @{ Query = $m.Groups[1].Value; Removed = $true } }
    return @{ Query = $Query; Removed = $false }
}

function Build-WbRequest($Model, $Unit, $Resolved) {
    $content = if ($Unit.IsParam) { $Unit.Param.Def } else { $Unit.Node.Content }
    switch ($Unit.Kind) {
        { $_ -in 'ARG', 'ParamQuery' } {
            if ($Unit.Kind -eq 'ParamQuery' -and [int](Get-WbKey $content 'queryType') -ne 1) { return @{ Error = 'blocked-unsupported'; Reason = 'parameter query type not supported' } }
            $sc = Get-WbScopeSubs (Get-WbKey $content 'crossComponentResources')
            if (-not $sc) { return @{ Error = 'blocked-unsupported-scope'; Reason = 'crossComponentResources not {Subscription}/value::all' } }
            $q = Expand-WbText ([string]$content['query']) $Resolved.Values
            $capRemoved = $false
            if ($script:Cfg.Full) { $cap = Remove-WbTemplateRowCap $q; $q = $cap.Query; $capRemoved = $cap.Removed }
            return @{ Type = 'ARG'; Query = $q; Subs = $sc.Subs; Note = $sc.Note; CapRemoved = $capRemoved; Hash = (Get-WbSha256Text $q) }
        }
        'Logs' {
            $c = @(Get-WbKey $content 'crossComponentResources' | ForEach-Object { [string]$_ })
            if ($c.Count -ne 1 -or $c[0] -ne '{Workspace}') { return @{ Error = 'blocked-unsupported-scope'; Reason = 'Logs scope is not exactly {Workspace}' } }
            if (-not $script:Cfg.WorkspaceCustomerId) { return @{ Error = 'blocked-workspace-unverified'; Reason = 'workspace was not verified by ARM GET' } }
            $q = Expand-WbText ([string]$content['query']) $Resolved.Values
            if ($q -match '(?i)\b(workspace|app|adx|arg|cluster|externaldata|external_table)\s*\(') { return @{ Error = 'blocked-cross-scope'; Reason = "query uses $($Matches[1])() which can widen scope" } }
            $capRemoved = $false
            if ($script:Cfg.Full) { $cap = Remove-WbTemplateRowCap $q; $q = $cap.Query; $capRemoved = $cap.Removed }
            return @{ Type = 'Logs'; Query = $q; CapRemoved = $capRemoved; Hash = (Get-WbSha256Text $q) }
        }
        'ARM' {
            try { $a = [string]$content['query'] | ConvertFrom-Json -AsHashtable -Depth 50 } catch { return @{ Error = 'blocked-unsupported'; Reason = 'ARM definition is not JSON' } }
            if ([string]$a['version'] -ne 'ARMEndpoint/1.0') { return @{ Error = 'blocked-unsupported'; Reason = 'ARM endpoint version' } }
            if (@($a['headers'] | Where-Object { $_ }).Count -gt 0) { return @{ Error = 'blocked-unsafe'; Reason = 'template defines custom headers' } }
            $method = [string]$a['method']
            if ($method -notin @('GET', 'GETARRAY', 'POST')) { return @{ Error = 'blocked-unsafe'; Reason = "method $method" } }
            $path = Expand-WbText ([string]$a['path']) $Resolved.Values
            if ($path -match '[{}]') { return @{ Error = 'blocked-unresolved-token'; Reason = 'path still has tokens' } }
            $scopeErr = $null
            if ($method -eq 'POST' -and $path -match '^/providers/Microsoft\.Management/managementGroups/([^/]+)/providers/Microsoft\.CostManagement/query$') {
                if (-not $script:Cfg.AllowMg) { return @{ Error = 'blocked-scope-widening'; Reason = 'management-group cost query reads the whole management group; use -AllowManagementGroupScope only if that is authorized' } }
                if ($Matches[1] -ne $script:Cfg.MG) { return @{ Error = 'blocked-scope'; Reason = 'management group differs from -ManagementGroupId' } }
            }
            else { $scopeErr = Test-WbArmPathScope $path }
            if ($scopeErr) { return @{ Error = 'blocked-scope'; Reason = $scopeErr } }
            $pairs = New-WbList; $api = $null
            foreach ($kv in @($a['urlParams'])) {
                if ($null -eq $kv) { continue }
                $k = [string]$kv['key']; $v = Expand-WbText ([string]$kv['value']) $Resolved.Values
                if ($script:ArmUrlParamKeys -notcontains $k) { return @{ Error = 'blocked-unsafe'; Reason = "URL parameter $k" } }
                if ($v -match '[{}]') { return @{ Error = 'blocked-unresolved-token'; Reason = "URL parameter $k still has tokens" } }
                if ($k -eq 'api-version') { if ($v -notmatch '^\d{4}-\d{2}-\d{2}(-preview)?$') { return @{ Error = 'blocked-unsafe'; Reason = 'api-version' } }; $api = $v }
                $pairs.Add(([uri]::EscapeDataString($k) + '=' + [uri]::EscapeDataString($v)))
            }
            if (-not $api) { return @{ Error = 'blocked-unsafe'; Reason = 'no api-version' } }
            $body = $null
            if ($method -eq 'POST') {
                if ($path -notmatch '/providers/Microsoft\.CostManagement/query$' -or $api -ne '2023-11-01') { return @{ Error = 'blocked-unsafe'; Reason = 'POST target is not an exact known read-only target' } }
                $body = Expand-WbText ([string]$a['data']) $Resolved.Values
                if ($body -match '\{[A-Za-z_][A-Za-z0-9_]*\}') { return @{ Error = 'blocked-unresolved-token'; Reason = 'body still has tokens' } }
                try { $body = ConvertFrom-Json -InputObject $body -AsHashtable -Depth 50 | ConvertTo-Json -Depth 50 -Compress } catch { return @{ Error = 'blocked-unsupported'; Reason = 'body is not JSON' } }
            }
            $tr = @($a['transformers'] | Where-Object { $_ })
            if ($tr.Count -gt 1 -or ($tr.Count -eq 1 -and [string]$tr[0]['type'] -ne 'jsonpath')) { return @{ Error = 'blocked-unsupported'; Reason = 'transformer not supported' } }
            try { if ($tr.Count -eq 1) { [void](Split-WbJsonPath ([string]$tr[0]['settings']['tablePath'])); foreach ($c in @($tr[0]['settings']['columns'])) { if ($c) { [void](Split-WbJsonPath ([string]$c['path'])) } } } }
            catch { return @{ Error = 'blocked-unsupported'; Reason = $_.Exception.Message } }
            $uri = 'https://' + $script:ArmHost + $path + '?' + ($pairs -join '&')
            return @{ Type = 'ARM'; Method = $method; Uri = $uri; Path = $path; Body = $body; Transformer = $(if ($tr.Count) { $tr[0]['settings'] } else { $null }); Hash = (Get-WbSha256Text ($method + ' ' + $uri + ' ' + $body)) }
        }
        'Metrics' {
            $rt = ([string](Get-WbKey $content 'resourceType')).ToLowerInvariant()
            $ids = New-WbList
            foreach ($r in @(Get-WbKey $content 'resourceIds')) {
                $s = [string]$r
                if ($s -match '^\{([A-Za-z0-9_]+)\}$') { $v = $script:State_ForMetrics.Values[$Matches[1]]; foreach ($x in @($v.Raw)) { if (-not [string]::IsNullOrEmpty([string]$x) -and [string]$x -ne 'value::all') { $ids.Add([string]$x) } } }
                else { $ids.Add($s) }
            }
            foreach ($x in $ids) { $bad = Test-WbArmIdInScope $x $rt; if ($bad) { return @{ Error = 'blocked-invalid-value'; Reason = "metrics resource: $bad" } } }
            $metrics = New-WbList
            foreach ($m in @(Get-WbKey $content 'metrics')) {
                if ([int]$m['aggregation'] -ne 1) { return @{ Error = 'blocked-unsupported'; Reason = "metric aggregation code $($m['aggregation']) not mapped" } }
                $metrics.Add(@{ Namespace = [string]$m['namespace']; Name = (([string]$m['metric']) -split '--')[-1]; SplitBy = [string](Get-WbKey $m 'splitBy'); Top = [int](Get-WbKey $m 'splitByLimit') })
            }
            $tp = [string](Get-WbKey $content 'timeContextFromParameter')
            $dur = $null
            if ($tp) { $dur = [long](Get-WbKey $script:State_ForMetrics.Values[$tp].Raw 'durationMs') } else { $dur = [long](Get-WbKey (Get-WbKey $content 'timeContext') 'durationMs') }
            if (-not $dur) { return @{ Error = 'blocked-unresolved-token'; Reason = 'metrics time range' } }
            $end = $script:Cfg.RunStartUtc; $start = $end.AddMilliseconds(-$dur)
            $isTable = ([string](Get-WbKey $content 'visualization') -eq 'table') -or ([int](Get-WbKey $content 'chartType') -eq 0)
            $interval = if ($isTable) { 'FULL' } elseif ($dur -le 604800000) { 'PT1H' } else { 'P1D' }
            return @{ Type = 'Metrics'; Ids = $ids; Metrics = $metrics; Timespan = ($start.ToString("yyyy-MM-dd'T'HH:mm:ss'Z'") + '/' + $end.ToString("yyyy-MM-dd'T'HH:mm:ss'Z'")); Interval = $interval; Hash = (Get-WbSha256Text (($ids -join ',') + $dur)) }
        }
        default { return @{ Error = 'blocked-unsupported'; Reason = "unit kind $($Unit.Kind)" } }
    }
}

function New-WbResult { return @{ Rows = (New-WbList); State = 'ok'; Reason = $null; Http = 200; Pages = 0; SourceTruncated = $false; Notes = (New-WbList) } }

function Stop-WbPages($Result, [string]$Reason) {
    $Result.State = 'partial'; $Result.SourceTruncated = $true; $Result.Reason = $Reason
}

function Invoke-WbArg($Req) {
    $res = New-WbResult
    $key = "ARG|$($script:Cfg.Full)|$($script:Cfg.MaxRows)|" + $Req.Hash + '|' + (($Req.Subs) -join ',')
    if ($script:ArgCache.ContainsKey($key)) { return $script:ArgCache[$key] }
    $skip = $null; $total = $null; $reportedTruncated = $false
    $seenTokens = [System.Collections.Generic.HashSet[string]]::new()
    do {
        $top = if ($script:Cfg.Full) { 1000 } else { [math]::Min(1000, $script:Cfg.MaxRows - $res.Rows.Count) }
        $opts = [ordered]@{ resultFormat = 'objectArray'; '$top' = $top }
        if ($skip) { $opts['$skipToken'] = $skip }
        $body = [ordered]@{ subscriptions = @($Req.Subs); query = $Req.Query; options = $opts } | ConvertTo-Json -Depth 10 -Compress
        try {
            $h = Invoke-WbHttp 'POST' ('https://' + $script:ArmHost + '/providers/Microsoft.ResourceGraph/resources?api-version=2024-04-01') $body
        }
        catch [System.Management.Automation.PipelineStoppedException] { throw }
        catch {
            if (-not $script:Cfg.Full -or -not $res.Pages) { throw }
            Stop-WbPages $res 'later ARG page could not be requested (budget, policy, or client failure)'
            if ($_.Exception.Message -like 'WB-BUDGET*') { $res.Reason = 'later ARG page: request budget exhausted' }
            break
        }
        $res.Http = $h.Status; $res.Pages++
        if ($h.Status -ne 200) {
            $e = Get-WbErrorState $h.Status $h.Content
            if ($res.Pages -gt 1) { $res.State = 'partial'; $res.SourceTruncated = $true; $res.Reason = 'later ARG page failed: ' + $e.Reason }
            else { $res.State = $e.State; $res.Reason = $e.Reason }
            break
        }
        try { $j = ConvertFrom-Json -InputObject $h.Content -AsHashtable -Depth 100 }
        catch [System.Management.Automation.PipelineStoppedException] { throw }
        catch { if (-not $script:Cfg.Full) { throw }; $j = $null }
        if ($j -isnot [System.Collections.IDictionary] -or $j['data'] -isnot [System.Collections.IList]) {
            $res.State = if ($res.Pages -gt 1) { 'partial' } else { 'error-response' }
            $res.SourceTruncated = $res.Pages -gt 1; $res.Reason = 'ARG response lacks a data array'; break
        }
        foreach ($row in @($j['data'])) { if ($null -ne $row) { $res.Rows.Add($row) } }
        $skip = Get-WbKey $j '$skipToken'
        if ($j.Contains('totalRecords')) {
            $pageTotal = [long]$j['totalRecords']
            if ($null -eq $total -or $pageTotal -gt $total) { $total = $pageTotal }
        }
        $reportedTruncated = [string](Get-WbKey $j 'resultTruncated') -eq 'true'
        if ($skip -and -not $seenTokens.Add([string]$skip)) {
            $res.State = 'partial'; $res.SourceTruncated = $true; $res.Reason = 'ARG repeated a continuation token'; break
        }
    } while ($skip -and ($script:Cfg.Full -or $res.Rows.Count -lt $script:Cfg.MaxRows))
    if ($res.State -eq 'ok' -and $skip) { $res.SourceTruncated = $true; $res.Notes.Add("fetch cap -MaxRows $($script:Cfg.MaxRows) reached; more rows exist") }
    elseif ($res.State -eq 'ok' -and ($reportedTruncated -or ($null -ne $total -and $res.Rows.Count -lt $total))) {
        $res.SourceTruncated = $true; $res.Notes.Add('ARG reported incomplete results without a continuation token')
    }
    if ($script:Cfg.Full -and $res.Pages -gt 1) { $res.Notes.Add('ARG continuation is not a snapshot; source changes and ties in sort order can affect results') }
    $script:ArgCache[$key] = $res
    return $res
}

function Invoke-WbLogs($Req) {
    $res = New-WbResult
    if ($script:Cfg.Full) { $res.Notes.Add('Logs query API has no continuation; service row/size/time limits apply. No time slicing or query rewrite.') }
    $body = @{ query = $Req.Query } | ConvertTo-Json -Compress
    $h = Invoke-WbHttp 'POST' ('https://' + $script:LaHost + '/v1/workspaces/' + $script:Cfg.WorkspaceCustomerId + '/query') $body
    $res.Http = $h.Status; $res.Pages = 1
    if ($h.Status -ne 200) { $e = Get-WbErrorState $h.Status $h.Content; $res.State = $e.State; $res.Reason = $e.Reason; return $res }
    $j = ConvertFrom-Json -InputObject $h.Content -AsHashtable -Depth 100
    $t = @($j['tables'])[0]
    if ($t) {
        $cols = @($t['columns'] | ForEach-Object { [string]$_['name'] })
        foreach ($r in @($t['rows'])) {
            if ($null -eq $r) { continue }
            $o = [ordered]@{}
            for ($i = 0; $i -lt $cols.Count; $i++) { $o[$cols[$i]] = $r[$i] }
            $res.Rows.Add($o)
        }
    }
    $err = Get-WbKey $j 'error'
    if ($err) { $res.State = 'partial'; $res.Reason = 'Logs partial result: ' + [string]$err['code']; $res.SourceTruncated = $true }
    elseif (-not $t -or $t['rows'] -isnot [System.Collections.IList]) { $res.State = 'error-response'; $res.Reason = 'Logs response lacks a result table with a rows array' }
    elseif ($script:Cfg.Full -and $res.Rows.Count -ge 500000) { Stop-WbPages $res 'Logs reached the published 500,000-record query limit; completeness cannot be established' }
    return $res
}

function Test-WbArmContinuation($Req, [string]$Next, $Seen) {
    $u = $null
    if (-not [uri]::TryCreate($Next, [UriKind]::Absolute, [ref]$u) -or $u.Scheme -ne 'https' -or
        $u.Host -ne $script:ArmHost -or $u.UserInfo -or -not $u.IsDefaultPort -or $u.Fragment -or $u.AbsolutePath -ne $Req.Path) {
        return 'nextLink host/path/scheme refused'
    }
    $first = [System.Web.HttpUtility]::ParseQueryString(([uri]$Req.Uri).Query)
    $query = [System.Web.HttpUtility]::ParseQueryString($u.Query)
    $tokens = @($query.AllKeys | Where-Object { $_ -in @('$skiptoken', 'skiptoken', 'continuationtoken', '$continuationtoken') })
    if ($tokens.Count -ne 1 -or -not $query[$tokens[0]]) { return 'nextLink lacks a recognized continuation token' }
    if ($query['api-version'] -cne $first['api-version']) { return 'nextLink API version differs from the reviewed request' }
    foreach ($k in $query.AllKeys) {
        if (-not $k -or $query.GetValues($k).Count -ne 1 -or ($k -ne $tokens[0] -and $query[$k] -cne $first[$k])) {
            return 'nextLink changes a reviewed query option'
        }
    }
    if (-not $Seen.Add($query[$tokens[0]])) { return 'nextLink repeated a continuation token' }
    return $null
}

function Invoke-WbArm($Req) {
    $res = New-WbResult
    $pages = New-WbList
    $uri = $Req.Uri
    $maxPages = 10
    $seen = [System.Collections.Generic.HashSet[string]]::new()
    $columns = $null
    while ($true) {
        try {
            $h = Invoke-WbHttp ($(if ($Req.Method -eq 'POST') { 'POST' } else { 'GET' })) $uri $Req.Body
        }
        catch [System.Management.Automation.PipelineStoppedException] { throw }
        catch {
            if (-not $script:Cfg.Full -or -not $pages.Count) { throw }
            Stop-WbPages $res 'later ARM/Cost page could not be requested (budget, policy, or client failure)'
            if ($_.Exception.Message -like 'WB-BUDGET*') { $res.Reason = 'later ARM/Cost page: request budget exhausted' }
            break
        }
        $res.Http = $h.Status; $res.Pages++
        if ($h.Status -eq 204 -and $Req.Method -eq 'POST') { break }
        if ($h.Status -ne 200) {
            $e = Get-WbErrorState $h.Status $h.Content
            if ($res.Pages -gt 1) { $res.State = 'partial'; $res.SourceTruncated = $true; $res.Reason = 'later page failed: ' + $e.Reason } else { $res.State = $e.State; $res.Reason = $e.Reason }
            break
        }
        try { $j = ConvertFrom-Json -InputObject $h.Content -AsHashtable -Depth 100 }
        catch [System.Management.Automation.PipelineStoppedException] { throw }
        catch { if (-not $script:Cfg.Full) { throw }; $j = $null }
        if ($script:Cfg.Full) {
            $invalid = $j -isnot [System.Collections.IDictionary]
            if (-not $invalid -and $Req.Method -eq 'POST') {
                $props = Get-WbKey $j 'properties'
                $invalid = $props -isnot [System.Collections.IDictionary] -or $props['rows'] -isnot [System.Collections.IList]
                if (-not $invalid) {
                    $schema = ConvertTo-Json -InputObject $props['columns'] -Compress -Depth 10
                    if ($null -ne $columns -and $columns -cne $schema) { $invalid = $true }
                    $columns = $schema
                }
            }
            if ($invalid) {
                if ($pages.Count) { Stop-WbPages $res 'later ARM/Cost page had an invalid response or a changed Cost column schema' }
                else { $res.State = 'error-response'; $res.Reason = 'invalid ARM/Cost response' }
                break
            }
        }
        $pages.Add($j)
        $next = Get-WbKey $j 'nextLink'; if (-not $next) { $next = Get-WbKey $j '@odata.nextLink' }
        if (-not $next -and $Req.Method -eq 'POST') { $next = Get-WbKey $j['properties'] 'nextLink' }
        if (-not $next) { break }
        if ($script:Cfg.Full) {
            $refusal = Test-WbArmContinuation $Req $next $seen
            if ($refusal) { Stop-WbPages $res $refusal; break }
        }
        else {
            if ($Req.Method -ne 'GETARRAY') { $res.SourceTruncated = $true; $res.Notes.Add('first page only; nextLink present'); break }
            $nu = [uri]$next
            if ($nu.Scheme -ne 'https' -or $nu.Host -ne $script:ArmHost -or $nu.AbsolutePath -ne $Req.Path) { Stop-WbPages $res 'nextLink to another host/path refused'; break }
            if ($res.Pages -ge $maxPages) { Stop-WbPages $res "page cap $maxPages reached"; break }
        }
        $uri = $next
    }
    if ($pages.Count -gt 0) {
        $root = if ($Req.Method -eq 'GETARRAY') { , $pages.ToArray() } else { $pages[0] }
        if ($script:Cfg.Full -and $Req.Method -ne 'GETARRAY' -and $Req.Transformer) {
            foreach ($page in $pages) { foreach ($row in (Convert-WbJsonPathTable $page $Req.Transformer)) { $res.Rows.Add($row) } }
        }
        elseif ($Req.Transformer) { foreach ($row in (Convert-WbJsonPathTable $root $Req.Transformer)) { $res.Rows.Add($row) } }
        elseif ($script:Cfg.Full -and $Req.Method -ne 'GETARRAY') {
            foreach ($page in $pages) { $res.Rows.Add([ordered]@{ json = (ConvertTo-Json -InputObject $page -Depth 50 -Compress) }) }
        }
        else { $res.Rows.Add([ordered]@{ json = (ConvertTo-Json -InputObject $root -Depth 50 -Compress) }) }
    }
    return $res
}

function Invoke-WbMetrics($Req) {
    $res = New-WbResult
    $maxRes = 20
    $ids = $Req.Ids.ToArray()
    if ($ids.Count -eq 0) { $res.State = 'blocked-dependency'; $res.Reason = 'no resources resolved for this metrics item'; return $res }
    if (-not $script:Cfg.Full -and $ids.Count -gt $maxRes) { $res.SourceTruncated = $true; $res.Notes.Add("only first $maxRes of $($ids.Count) resources queried"); $ids = $ids[0..($maxRes - 1)] }
    $errors = 0
    :resources foreach ($id in $ids) {
        foreach ($m in $Req.Metrics) {
            $q = [ordered]@{ 'api-version' = '2023-10-01'; metricnames = $m.Name; metricnamespace = $m.Namespace; aggregation = 'Total'; timespan = $Req.Timespan; interval = $Req.Interval }
            if ($m.SplitBy) { $q['$filter'] = "$($m.SplitBy) eq '*'"; $q['top'] = [string]([math]::Max(1, $m.Top)); $q['orderby'] = 'Total desc' }
            $qs = @($q.Keys | ForEach-Object { [uri]::EscapeDataString($_) + '=' + [uri]::EscapeDataString([string]$q[$_]) }) -join '&'
            try { $h = Invoke-WbHttp 'GET' ('https://' + $script:ArmHost + $id + '/providers/Microsoft.Insights/metrics?' + $qs) $null }
            catch [System.Management.Automation.PipelineStoppedException] { throw }
            catch {
                if (-not $script:Cfg.Full -or -not $res.Pages) { throw }
                Stop-WbPages $res "metrics stopped after $($res.Pages) of $($ids.Count * $Req.Metrics.Count) requests"
                if ($_.Exception.Message -like 'WB-BUDGET*') { $res.Reason += ': request budget exhausted' }
                break resources
            }
            $res.Pages++
            if ($h.Status -ne 200) { $errors++; $e = Get-WbErrorState $h.Status $h.Content; $res.Notes.Add("$($m.Name): $($e.Reason)"); $res.Http = $h.Status; continue }
            try { $j = ConvertFrom-Json -InputObject $h.Content -AsHashtable -Depth 100 }
            catch [System.Management.Automation.PipelineStoppedException] { throw }
            catch { if (-not $script:Cfg.Full) { throw }; $j = $null }
            if ($script:Cfg.Full -and ($j -isnot [System.Collections.IDictionary] -or $j['value'] -isnot [System.Collections.IList])) {
                Stop-WbPages $res 'Azure Monitor returned an invalid response; see notes'
                $res.Notes.Add("$($m.Name): missing metrics response array")
                continue
            }
            foreach ($mv in @($j['value'])) {
                if ($null -eq $mv) { continue }
                if ($script:Cfg.Full -and $mv['errorCode'] -and $mv['errorCode'] -ne 'Success') {
                    Stop-WbPages $res 'Azure Monitor reported an error for a metric; see notes'
                    $res.Notes.Add("$($m.Name): $($mv['errorCode'])")
                }
                foreach ($ts in @($mv['timeseries'])) {
                    if ($null -eq $ts) { continue }
                    $dim = (@($ts['metadatavalues']) | Where-Object { $_ } | ForEach-Object { [string]$_['value'] }) -join '|'
                    foreach ($d in @($ts['data'])) {
                        if ($null -eq $d) { continue }
                        $res.Rows.Add([ordered]@{ ResourceId = $id; Metric = [string]$mv['name']['value']; Dimension = $dim; TimeStamp = $d['timeStamp']; Total = $d['total'] })
                    }
                }
            }
        }
    }
    $res.Notes.Add("interval $($Req.Interval) chosen by the exporter (portal auto time grain may differ)")
    if ($script:Cfg.Full) { $res.Notes.Add('Metrics List is not paged here; Workbook dimension top-N/aggregation and service retention and grain apply') }
    if ($errors -gt 0 -and $res.State -eq 'ok') {
        if ($res.Rows.Count -gt 0 -or $errors -lt ($ids.Count * $Req.Metrics.Count)) { $res.State = 'partial'; $res.SourceTruncated = $true; $res.Reason = "$errors metric request(s) failed" }
        else { $e = Get-WbErrorState $res.Http ''; $res.State = $e.State; $res.Reason = "all metric requests failed" }
    }
    return $res
}
#endregion

#region ---------- run engine ----------
function Test-WbFilter($Unit) {
    if ($Unit.IsParam) { return $true }
    if ($script:Cfg.Kinds -and $script:Cfg.Kinds -notcontains $Unit.Kind) { return $false }
    if ($script:Cfg.Include) { foreach ($p in $script:Cfg.Include) { if ($Unit.Name -like $p) { return $true } }; return $false }
    return $true
}

function Write-WbOutput($Entry, $Rows) {
    $dataDir = Join-Path $script:Cfg.OutDir 'data'
    if (-not (Test-Path -LiteralPath $dataDir)) { [void](New-Item -ItemType Directory -Path $dataDir) }
    $base = '{0}_{1}{2}' -f $Entry.id, (Get-WbSafeName $Entry.name), $(if ($Entry.variant) { '__' + (Get-WbSafeName $Entry.variant) } else { '' })
    $limit = if (-not $script:Cfg.Full -and $script:Cfg.SampleRows -gt 0) { [math]::Min($script:Cfg.SampleRows, $Rows.Count) } else { $Rows.Count }
    $cols = New-WbList
    $seen = [System.Collections.Generic.HashSet[string]]::new()
    for ($i = 0; $i -lt $limit; $i++) { foreach ($k in $Rows[$i].Keys) { if ($seen.Add([string]$k)) { $cols.Add([string]$k) } } }
    $objs = New-WbList
    for ($i = 0; $i -lt $limit; $i++) {
        $o = [ordered]@{}
        foreach ($c in $cols) { $o[$c] = ConvertTo-WbScalarString $Rows[$i][$c] }
        $objs.Add([pscustomobject]$o)
    }
    $csv = Join-Path $dataDir ($base + '.csv')
    $json = Join-Path $dataDir ($base + '.json')
    if ($objs.Count -gt 0) { $objs | Export-Csv -LiteralPath $csv -Encoding utf8 } else { Set-Content -LiteralPath $csv -Value '' -Encoding utf8 }
    $payload = [ordered]@{ unit = $Entry.id; name = $Entry.name; kind = $Entry.kind; variant = $Entry.variant; evidenceSource = $Entry.evidenceSource; columns = $cols.ToArray(); rows = @(for ($i = 0; $i -lt $limit; $i++) { $Rows[$i] }) }
    ConvertTo-Json -InputObject $payload -Depth 30 | Set-Content -LiteralPath $json -Encoding utf8NoBOM
    $Entry.rowsWritten = $limit
    $Entry.clippedAfterFetch = ($limit -lt $Rows.Count)
    $Entry.files = @("data/$base.csv", "data/$base.json")
}

function New-WbEntry($Unit, [string]$Variant, $Selection) {
    $title = if ($Unit.IsParam) { $Unit.Param.Label } else { $Unit.Node.Title }
    return [ordered]@{ id = $Unit.Id; name = $Unit.Name; kind = $Unit.Kind; title = $title; group = $Unit.Node.Path; variant = $Variant; selection = $Selection
        state = $null; reason = $null; parity = $(if ($Variant) { 'variant' } else { 'template-default' }); evidenceSource = $null; scope = $null; request = $null; requestHash = $null
        rowsReturned = 0; rowsFetched = 0; rowsWritten = 0; clippedAfterFetch = $false; sourceTruncated = $false; templateRowCapRemoved = $null; pages = 0; httpStatus = $null; durationMs = 0; notes = @(); files = @() }
}

function Invoke-WbUnit($Model, $State, $Unit, [string]$Variant, $Selection) {
    $entry = New-WbEntry $Unit $Variant $Selection
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $script:ActiveUnit = $entry
    try {
        if ($script:Cfg.Full) {
            $rowLimit = Get-WbKey (Get-WbKey $Unit.Node.Content 'gridSettings') 'rowLimit'
            if ($rowLimit) { $entry.workbookRowLimit = $rowLimit }
        }
        if (-not (Test-WbFilter $Unit)) { $entry.state = 'skipped-filtered'; $entry.reason = 'excluded by -Include/-Kind'; return @{ Entry = $entry; Rows = $null } }
        $res = Resolve-WbUnit $Model $State $Unit
        $entry.evidenceSource = $res.EvidenceSource
        if ($entry.evidenceSource) { $entry.parity = 'evidence-source-branch' }
        $dependencies = Get-WbUnitClosure $Model $Unit
        if (-not $Variant) {
            $usedOverrides = [ordered]@{}
            foreach ($key in $script:Cfg.Overrides.Keys) {
                if ($key -ne 'Periodo' -and $dependencies.Contains($key)) { $usedOverrides[$key] = $script:Cfg.Overrides[$key] }
            }
            if ($usedOverrides.Count) { $entry.selection = $usedOverrides; $entry.parity = 'override-selection' }
        }
        if ($res.State -ne 'resolved') {
            $entry.state = $res.State; $entry.reason = $res.Reason
            if ($res.State -eq 'needs-selection') { $entry.needs = @($res.NeedsSelection | Select-Object -Unique) }
            return @{ Entry = $entry; Rows = $null }
        }
        $script:State_ForMetrics = $State
        $req = Build-WbRequest $Model $Unit $res
        if ($req.Error) { $entry.state = $req.Error; $entry.reason = $req.Reason; return @{ Entry = $entry; Rows = $null } }
        if ($req.CapRemoved) {
            $entry.templateRowCapRemoved = $script:TemplateRowCap
            $entry.notes += "workbook grid cap '| take $($script:TemplateRowCap)' removed under -Full; every row requested"
        }
        if ($script:Cfg.Full -and $req.Type -in @('ARG', 'Logs') -and $req.Query -match '(?i)\|\s*(?:top(?:-nested)?|take|limit|sample(?:-distinct)?)\s+\d+') {
            $entry.notes += 'other KQL row operator retained (for example top N by or a chart/tile limit); output follows the original query semantics'
        }
        $entry.requestHash = $req.Hash
        $entry.scope = switch ($req.Type) { 'ARG' { 'subscriptions:' + $req.Subs.Count } 'Logs' { 'workspace' } 'ARM' { 'arm' } 'Metrics' { 'resources:' + $req.Ids.Count } }
        $entry.request = switch ($req.Type) { 'ARG' { 'POST ARG' } 'Logs' { 'POST Logs query' } 'ARM' { $req.Method + ' ' + ($req.Uri -replace '^https://[^/]+', '') } 'Metrics' { "GET metrics x$($req.Ids.Count * $req.Metrics.Count) $($req.Timespan) $($req.Interval)" } }
        if ($req.Note) { $entry.notes += $req.Note; $entry.parity = 'scoped-variant' }
        if ($script:Cfg.Mode -eq 'Plan') { $entry.state = 'planned'; return @{ Entry = $entry; Rows = $null } }
        $r = switch ($req.Type) { 'ARG' { Invoke-WbArg $req } 'Logs' { Invoke-WbLogs $req } 'ARM' { Invoke-WbArm $req } 'Metrics' { Invoke-WbMetrics $req } }
        $rows = $r.Rows
        $entry.rowsReturned = $rows.Count
        $localClip = -not $script:Cfg.Full -and $rows.Count -gt $script:Cfg.MaxRows
        if ($localClip) { $entry.notes += "clipped to -MaxRows $($script:Cfg.MaxRows) after fetch ($($rows.Count) received)"; $rows = $rows.GetRange(0, $script:Cfg.MaxRows) }
        $entry.rowsFetched = $rows.Count; $entry.pages = $r.Pages; $entry.httpStatus = $r.Http; $entry.sourceTruncated = ($r.SourceTruncated -or $localClip)
        $entry.notes += $r.Notes.ToArray()
        $entry.state = $r.State; $entry.reason = $r.Reason
        $partialInputs = @($dependencies | Where-Object {
            $State.RowsComplete.ContainsKey($_) -and -not $State.RowsComplete[$_] -and
            $State.Values[$_].Source -in @('query', 'query-all')
        })
        if ($partialInputs.Count) { $entry.notes += 'incomplete query parameter(s): ' + ($partialInputs -join ', ') }
        if ($entry.state -eq 'ok') {
            if ($entry.sourceTruncated) { $entry.state = 'partial'; if (-not $entry.reason) { $entry.reason = 'source results incomplete; see notes' } }
            elseif ($partialInputs.Count) { $entry.state = 'partial'; $entry.reason = 'request used incomplete parameter results; see notes' }
            elseif ($rows.Count -eq 0) { $entry.state = 'empty'; $entry.reason = 'request succeeded with zero rows (not proof of absence)' }
        }
        if ($entry.state -in @('ok', 'partial', 'empty')) { Write-WbOutput $entry $rows }
        return @{ Entry = $entry; Rows = $rows; Complete = ($entry.state -in @('ok', 'empty')) }
    }
    catch [System.Management.Automation.PipelineStoppedException] { throw }
    catch {
        $m = $_.Exception.Message
        if ($m -like 'WB-POLICY*') { $entry.state = 'blocked-policy'; $entry.reason = $m }
        elseif ($m -like 'WB-BUDGET*') { $entry.state = 'skipped-budget'; $entry.reason = $m }
        else { $entry.state = 'error-internal'; $entry.reason = $m }
        return @{ Entry = $entry; Rows = $null }
    }
    finally { $entry.durationMs = [int]$sw.ElapsedMilliseconds; $script:ActiveUnit = $null }
}

function Set-WbParamFromResult($Model, $State, $Pd, $Out) {
    $name = $Pd.Name
    if ($Pd.Class -eq 'scope') { return }
    $e = $Out.Entry
    if ($script:Cfg.Overrides.ContainsKey($name) -and $Pd.Class -eq 'selection') { Set-WbValue $State $name $script:Cfg.Overrides[$name] 'resolved' 'override'; return }
    if ($script:Cfg.Mode -eq 'Plan') { if ($e.state -in @('planned', 'planned-runtime-dependent', 'needs-selection')) { Set-WbValue $State $name $null 'plan-unknown' 'query' } else { Set-WbValue $State $name $null 'failed' 'query' }; return }
    if ($e.state -eq 'needs-selection' -and $Pd.Class -eq 'derived' -and $Model.SelectionDriven.Contains($name)) { Set-WbValue $State $name $null 'plan-unknown' 'query'; return }
    if ($e.state -notin @('ok', 'empty', 'partial')) { Set-WbValue $State $name $null 'failed' 'query'; return }
    $rows = $Out.Rows
    $State.Rows[$name] = $rows; $State.RowsComplete[$name] = ($e.state -ne 'partial')
    if ($Pd.Type -eq 1) {
        $v = ''
        if ($rows.Count -gt 0) { $first = $rows[0]; foreach ($k in $first.Keys) { $v = ConvertTo-WbScalarString $first[$k]; break } }
        Set-WbValue $State $name $v 'resolved' 'query'; return
    }
    $dv = Get-WbKey $Pd.Def 'value'
    if (@($dv) -contains 'value::all') {
        $all = @($rows | ForEach-Object { ConvertTo-WbScalarString (Get-WbKey $_ 'value') } | Where-Object { $_ })
        Set-WbValue $State $name $all 'resolved' 'query-all'
        if ($e.state -eq 'partial') { $State.Values[$name].Status = 'resolved'; $e.notes += 'value::all built from a partial row set' }
        return
    }
    if ($null -ne $dv -and -not ($dv -is [string] -and $dv -eq '')) { Set-WbValue $State $name $dv 'resolved' 'default'; return }
    $selRows = @($rows | Where-Object { $Out.Complete -and (Get-WbKey $_ 'selected') -eq $true })
    if ($selRows.Count -gt 0) {
        $vals = @($selRows | ForEach-Object { ConvertTo-WbScalarString $_['value'] })
        if ((Get-WbKey $Pd.Def 'multiSelect') -eq $true) { Set-WbValue $State $name $vals 'resolved' 'query-selected' } else { Set-WbValue $State $name $vals[0] 'resolved' 'query-selected' }
        return
    }
    Set-WbValue $State $name '' 'resolved' 'default'
}

function Invoke-WbParamItem($Model, $State, $Node, $Entries, [string]$Variant, $OnlyNames) {
    foreach ($pd in $Node.Params) {
        if ($OnlyNames -and -not $OnlyNames.Contains($pd.Name)) { continue }
        if ($pd.HasQuery) {
            $out = Invoke-WbUnit $Model $State $pd.Unit $Variant $null
            if ($pd.Class -eq 'scope') { $out.Entry.parity = 'scoped-variant'; $out.Entry.notes += 'scope parameter: value fixed by the explicit run scope, query result kept for review' }
            Set-WbParamFromResult $Model $State $pd $out
            Add-WbEntry $Entries $out.Entry
        }
        elseif ($pd.Class -ne 'scope') { Initialize-WbStaticValue $Model $State $pd }
    }
}

function Get-WbCandidates($Model, $State, [string[]]$Needed) {
    # group needed selection params by source (export grid or selection parameter); derived params are recomputed
    $sources = [ordered]@{}
    foreach ($n in $Needed) {
        $pd = Get-WbParamDef $Model $n
        if (-not $pd) { continue }
        if ($pd.Class -eq 'export') { if (-not $sources.Contains($pd.Source)) { $sources[$pd.Source] = New-WbList }; $sources[$pd.Source].Add(@{ Param = $n; Field = $pd.Field; Default = [string]$pd.Default }) }
        elseif ($pd.Class -eq 'selection') { if (-not $sources.Contains($n)) { $sources[$n] = New-WbList }; $sources[$n].Add(@{ Param = $n; Field = 'value'; Default = [string](Get-WbKey $pd.Def 'value') }) }
        elseif ($pd.Class -eq 'derived') {
            foreach ($t in $pd.QueryTokens) { if ($Model.SelectionDriven.Contains($t)) { $sub = Get-WbCandidates $Model $State @($t); if ($sub.Error) { return $sub }; foreach ($k in $sub.Sources.Keys) { if (-not $sources.Contains($k)) { $sources[$k] = $sub.Sources[$k] } } } }
        }
    }
    return @{ Sources = $sources }
}

function Get-WbVariantPlan($Model, $State, $Entry) {
    $needed = @($Entry.needs)
    $g = Get-WbCandidates $Model $State $needed
    $perSource = New-WbList
    foreach ($src in $g.Sources.Keys) {
        $fields = $g.Sources[$src]
        $ov = @($fields | Where-Object { $script:Cfg.Overrides.ContainsKey($_.Param) })
        if ($ov.Count -eq $fields.Count) {
            $a = @{}; foreach ($f in $fields) { $a[$f.Param] = $script:Cfg.Overrides[$f.Param] }
            $perSource.Add(@{ Source = $src; Label = 'override'; List = @(, $a); Total = 1 }); continue
        }
        $rows = $State.Rows[$src]
        if ($null -eq $rows) { return @{ Error = "selection source '$src' has no fetched rows in this run" } }
        $seen = [System.Collections.Generic.HashSet[string]]::new()
        $list = New-WbList; $rejected = 0
        foreach ($row in $rows) {
            $a = @{}; $ok = $true
            foreach ($f in $fields) {
                $v = ConvertTo-WbScalarString (Get-WbKey $row $f.Field)
                if ([string]::IsNullOrEmpty($v) -or $v -eq $f.Default) { $ok = $false; break }
                if (Test-WbSelectionValue $Model $f.Param $v) { $ok = $false; $rejected++; break }
                $a[$f.Param] = $v
            }
            if (-not $ok) { continue }
            $k = (@($a.Keys | Sort-Object | ForEach-Object { $_ + '=' + $a[$_] }) -join '|')
            if ($seen.Add($k)) { $list.Add($a) }
        }
        if ($list.Count -eq 0) { return @{ Error = "no valid candidate in '$src' ($rejected rejected by validation)" } }
        $complete = [bool]$State.RowsComplete[$src]
        if ($list.Count -eq 1 -and $complete) { $perSource.Add(@{ Source = $src; Label = 'auto-unambiguous'; List = @(, $list[0]); Total = 1 }); continue }
        if ($script:Cfg.SelectionVariants -lt 1) { return @{ Error = "selection required: $($list.Count) candidate(s) in '$src'$(if (-not $complete) { ' (source partial)' }); pass -Override or -SelectionVariants" } }
        $take = [math]::Min($script:Cfg.SelectionVariants, $list.Count)
        $perSource.Add(@{ Source = $src; Label = 'variant'; List = $list.GetRange(0, $take); Total = $list.Count })
    }
    $combos = New-WbList; $combos.Add(@{ Values = @{}; Labels = (New-WbList) })
    foreach ($ps in $perSource) {
        $next = New-WbList
        foreach ($c in $combos) {
            $i = 0
            foreach ($a in $ps.List) {
                $i++
                $vals = @{}; foreach ($k in $c.Values.Keys) { $vals[$k] = $c.Values[$k] }; foreach ($k in $a.Keys) { $vals[$k] = $a[$k] }
                $labels = New-WbList; foreach ($l in $c.Labels) { $labels.Add($l) }; $labels.Add(('{0}:{1}{2}/{3}' -f $ps.Source, $ps.Label, $i, $ps.Total))
                $next.Add(@{ Values = $vals; Labels = $labels })
            }
        }
        $combos = $next
    }
    $max = [math]::Max(1, $script:Cfg.SelectionVariants)
    if ($combos.Count -gt $max) { $combos = $combos.GetRange(0, $max) }
    return @{ Combos = $combos; Sources = $perSource }
}

function Invoke-WbVariant($Model, $State, $Unit, $Combo, [int]$Index, $Entries) {
    $vs = Copy-WbState $State
    $label = 'v{0}' -f $Index
    foreach ($k in $Combo.Values.Keys) {
        $src = if ($script:Cfg.Overrides.ContainsKey($k)) { 'override' } else { 'variant' }
        Set-WbValue $vs $k $Combo.Values[$k] 'resolved' $src
    }
    # recompute derived parameters of the closure that depend on the chosen values (document order)
    $closure = Get-WbUnitClosure $Model $Unit
    $derived = @($Model.Params.Values | Where-Object { $_.Class -eq 'derived' -and $closure.Contains($_.Name) -and $Model.SelectionDriven.Contains($_.Name) } | Sort-Object { $_.Seq })
    foreach ($pd in $derived) {
        $out = Invoke-WbUnit $Model $vs $pd.Unit $label $Combo.Values
        $out.Entry.parity = 'variant'
        Set-WbParamFromResult $Model $vs $pd $out
        Add-WbEntry $Entries $out.Entry
    }
    $o = Invoke-WbUnit $Model $vs $Unit $label $Combo.Values
    $o.Entry.parity = if ($Combo.Labels -match 'auto-unambiguous' -and -not ($Combo.Labels -match ':variant')) { 'auto-unambiguous-selection' } elseif (-not ($Combo.Labels -match ':variant|auto')) { 'override-selection' } else { 'variant-selection (exporter-chosen, not the user selection)' }
    $o.Entry.notes += ('selection: ' + ($Combo.Labels -join '; '))
    if ($o.Entry.state -eq 'needs-selection') { $o.Entry.state = 'blocked-selection-chain'; $o.Entry.reason = 'still needs: ' + (@($o.Entry.needs) -join ', ') }
    Add-WbEntry $Entries $o.Entry
}

function Invoke-WbRun($Model) {
    $state = New-WbState
    $entries = New-WbList
    # scope values
    Set-WbValue $state 'ManagementGroup' $script:Cfg.MG 'resolved' 'scope'
    Set-WbValue $state 'Subscription' @($script:Cfg.SubList | ForEach-Object { '/subscriptions/' + $_ }) 'resolved' 'scope'
    Set-WbValue $state 'Workspace' $(if ($script:Cfg.WorkspaceIdOriginal) { $script:Cfg.WorkspaceIdOriginal } else { '' }) 'resolved' 'scope'
    foreach ($ex in $Model.Exports.Values) {
        if ($script:Cfg.Overrides.ContainsKey($ex.Name)) { Set-WbValue $state $ex.Name $script:Cfg.Overrides[$ex.Name] 'resolved' 'override' }
        else { Set-WbValue $state $ex.Name ([string]$ex.Default) 'resolved' 'default' }
    }
    foreach ($n in $Model.Nodes) {
        if ($n.Kind -eq 'ParamItem') { Invoke-WbParamItem $Model $state $n $entries $null $null; continue }
        if ($n.Kind -notin @('ARG', 'Logs', 'ARM', 'Metrics', 'Unsupported')) { continue }
        $u = $n.Unit
        $out = Invoke-WbUnit $Model $state $u $null $null
        Add-WbEntry $entries $out.Entry
        if ($null -ne $out.Rows) { $state.Rows[$u.Name] = $out.Rows; $state.RowsComplete[$u.Name] = [bool]$out.Complete }
    }
    # selection-dependent panels
    $base = @($entries | Where-Object { $_.state -eq 'needs-selection' -and -not $_.variant })
    foreach ($e in $base) {
        $u = $Model.Units | Where-Object { $_.Id -eq $e.id } | Select-Object -First 1
        if ($script:Cfg.Mode -eq 'Plan') {
            $srcs = (Get-WbCandidates $Model $state @($e.needs)).Sources.Keys -join ', '
            $e.reason += " (runtime candidates from: $srcs)"
            Add-WbJournal 'entries' $e
            continue
        }
        $vp = Get-WbVariantPlan $Model $state $e
        if ($vp.Error) { $e.state = 'blocked-selection-required'; $e.reason = $vp.Error; Add-WbJournal 'entries' $e; continue }
        $e.state = 'blocked-selection-required'
        $e.reason = 'template default has no selection; see variant entries ' + $e.id + ' v1..v' + $vp.Combos.Count
        Add-WbJournal 'entries' $e
        $i = 0
        foreach ($c in $vp.Combos) { $i++; Invoke-WbVariant $Model $state $u $c $i $entries }
    }
    return $entries
}
#endregion

#region ---------- preflight, output, summary ----------
function Assert-WbOutputDirectory([string]$Dir) {
    if ($Dir.StartsWith('\\') -or $Dir.StartsWith('//')) { throw 'Output must be a local path (UNC refused).' }
    $location = Get-Location
    if ($location.Provider.Name -ne 'FileSystem') { throw 'Run from a local filesystem directory.' }
    $full = [System.IO.Path]::GetFullPath($Dir, $location.ProviderPath)
    if ($full.StartsWith('\\') -or $full.StartsWith('//')) { throw 'Output must be a local path (UNC refused).' }
    foreach ($envName in @('OneDrive', 'OneDriveCommercial', 'OneDriveConsumer')) {
        $p = [Environment]::GetEnvironmentVariable($envName)
        if ($p -and $full.StartsWith([System.IO.Path]::GetFullPath($p), [StringComparison]::OrdinalIgnoreCase)) { throw "Output under $envName is refused (synced to the cloud)." }
    }
    if ($full -match '(?i)[\\/]clouddrive([\\/]|$)') { throw 'Output under Cloud Shell clouddrive (Azure file share) is refused.' }
    $isCloudShell = [bool]($env:ACC_CLOUD -or $env:AZUREPS_HOST_ENVIRONMENT -match 'cloud-shell')
    if ($isCloudShell -and $script:Cfg.Mode -eq 'Execute' -and -not $script:Cfg.AckCloudShell) { throw 'Cloud Shell detected: $HOME persists in an Azure file share. Re-run with -AcknowledgeCloudShellStorage only if storing the export there is authorized, or run from a local pwsh.' }
    for ($path = $full; $path; $path = [System.IO.Path]::GetDirectoryName($path)) {
        if (Test-Path -LiteralPath $path) {
            $item = Get-Item -LiteralPath $path -Force
            if (-not $item.PSIsContainer -or ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint)) { throw 'Output must be a real directory, not a file or link.' }
        }
    }
    if (Test-Path -LiteralPath $full) {
        if (@(Get-ChildItem -LiteralPath $full -Force).Count -gt 0) { throw "Output directory is not empty: $full" }
    }
    else { [void](New-Item -ItemType Directory -Path $full) }
    try {
        if ($IsWindows) {
            $acl = Get-Acl -LiteralPath $full
            $acl.SetAccessRuleProtection($true, $false)
            foreach ($r in @($acl.Access)) { [void]$acl.RemoveAccessRule($r) }
            $me = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
            $acl.AddAccessRule([System.Security.AccessControl.FileSystemAccessRule]::new($me, 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow'))
            Set-Acl -LiteralPath $full -AclObject $acl
        }
        else {
            $chmod = Get-Command chmod -CommandType Application -ErrorAction Stop | Select-Object -First 1
            & $chmod.Source 700 $full
            if ($LASTEXITCODE -ne 0) { throw "chmod failed (exit $LASTEXITCODE)" }
        }
    }
    catch { throw "Could not restrict permissions on $full : $($_.Exception.Message)" }
    return $full
}

function Initialize-WbConfig([string]$Mode) {
    $subs = @($SubscriptionId | ForEach-Object { $_ -split '[,;\s]+' } | Where-Object { $_ } | ForEach-Object { $_.Trim().ToLowerInvariant() } | Select-Object -Unique)
    foreach ($s in $subs) { if ($s -notmatch $script:GuidRx) { throw "Invalid subscription GUID: $s" } }
    if ($subs.Count -gt 50) { throw 'At most 50 subscriptions per run.' }
    $ov = @{}
    if ($Override -is [string] -and $Override) {
        $h = ConvertFrom-Json -InputObject $Override -AsHashtable -NoEnumerate
        if ($h -isnot [System.Collections.IDictionary]) { throw '-Override JSON must be an object.' }
        foreach ($k in $h.Keys) { $ov[$k] = $h[$k] }
    }
    elseif ($Override -is [System.Collections.IDictionary]) { foreach ($k in $Override.Keys) { $ov[[string]$k] = $Override[$k] } }
    elseif ($Override) { throw '-Override must be a hashtable or a JSON object string.' }
    $ws = $null
    if ($WorkspaceResourceId) {
        if ($WorkspaceResourceId -notmatch '^/subscriptions/([0-9a-fA-F-]{36})/resourceGroups/[^/]+/providers/Microsoft\.OperationalInsights/workspaces/[^/]+$' -or $Matches[1] -notmatch $script:GuidRx -or
            $WorkspaceResourceId -notmatch $script:ArmCharsRx -or $WorkspaceResourceId.Contains('..') -or $WorkspaceResourceId -match '/\.(?:/|$)') { throw 'WorkspaceResourceId must be a full Log Analytics workspace resource ID.' }
        $ws = $WorkspaceResourceId.ToLowerInvariant()
    }
    $script:Cfg = @{
        Mode = $Mode; Tenant = $(if ($TenantId) { $TenantId.ToLowerInvariant() } else { $null }); MG = $ManagementGroupId
        SubList = $subs; Subs = [System.Collections.Generic.HashSet[string]]::new([string[]]$subs, [StringComparer]::OrdinalIgnoreCase)
        WorkspaceId = $ws; WorkspaceIdOriginal = $WorkspaceResourceId; WorkspaceCustomerId = $null
        Overrides = $ov; SelectionVariants = $SelectionVariants; IncludeOnDemand = [bool]$IncludeOnDemand; AllowMg = [bool]$AllowManagementGroupScope
        SampleRows = $SampleRows; MaxRows = $MaxRows; TimeoutSec = $TimeoutSec
        MaxRequests = $(if ($Full -and -not $script:MaxRequestsBound) { 5000 } else { $MaxRequests })
        Full = [bool]$Full; Zip = [bool]$Zip
        Include = $Include; Kinds = $Kind; AckCloudShell = [bool]$AcknowledgeCloudShellStorage
        RunStartUtc = [datetime]::UtcNow; OutDir = $null
    }
    $script:RequestCount = 0; $script:RequestLog = New-WbList; $script:TokenCache = @{}; $script:ArgCache = @{}
    $script:ActiveUnit = $null
}

function Assert-WbScopeArguments($Model) {
    if (-not $script:Cfg.Tenant -or $script:Cfg.Tenant -notmatch $script:GuidRx) { throw '-TenantId (GUID) is required.' }
    if (-not $script:Cfg.MG -or $script:Cfg.MG -notmatch '^[A-Za-z0-9._()\-]{1,90}$') { throw '-ManagementGroupId is required (management group name/ID).' }
    if ($script:Cfg.SubList.Count -lt 1) { throw '-SubscriptionId is required (explicit allowlist; "All" is never assumed).' }
    $periodPd = $Model.Params['Periodo']
    $allowed = Get-WbJsonDataValues $periodPd
    if ($allowed -notcontains $Period) { throw "-Period must be one of: $($allowed -join ', ')" }
    $script:Cfg.Overrides['Periodo'] = $Period
    foreach ($k in @($script:Cfg.Overrides.Keys)) {
        if ($k -eq 'Periodo') { continue }
        $bad = Test-WbOverride $Model $k $script:Cfg.Overrides[$k]
        if ($bad) { throw "Invalid -Override $k : $bad" }
    }
}

function Invoke-WbPreflight($Model) {
    if (-not $script:MockTransport) {
        $ctx = Get-AzContext -ErrorAction SilentlyContinue
        if (-not $ctx -or -not $ctx.Account) { throw 'No Az context. Sign in first (Connect-AzAccount -Tenant <tenant>); this script never prompts or changes context.' }
        if ($ctx.Tenant.Id.ToLowerInvariant() -ne $script:Cfg.Tenant) { throw "Current Az context tenant ($($ctx.Tenant.Id)) differs from -TenantId; the script does not switch context." }
        if ($ctx.Environment.Name -ne 'AzureCloud') { throw "Only AzureCloud is supported (context environment: $($ctx.Environment.Name))." }
    }
    $pre = New-WbList
    foreach ($s in $script:Cfg.SubList) {
        $h = Invoke-WbHttp 'GET' ("https://$($script:ArmHost)/subscriptions/$s" + '?api-version=2022-12-01') $null
        if ($h.Status -ne 200) { throw "Subscription $s not readable (HTTP $($h.Status)); fail closed." }
        $j = ConvertFrom-Json -InputObject $h.Content -AsHashtable
        if (([string]$j['tenantId']).ToLowerInvariant() -ne $script:Cfg.Tenant) { throw "Subscription $s belongs to another tenant; fail closed." }
        $pre.Add([ordered]@{ check = 'subscription'; id = $s; state = [string]$j['state'] })
    }
    $subPd = $Model.Params['Subscription']
    $q = Expand-WbText ([string]$subPd.Def['query']) @{ ManagementGroup = $script:Cfg.MG }
    $r = Invoke-WbArg @{ Query = $q; Subs = $script:Cfg.SubList; Hash = (Get-WbSha256Text $q) }
    if ($r.State -ne 'ok' -or $r.SourceTruncated) { throw "Management group membership check incomplete ($($r.State) $($r.Reason)); fail closed." }
    $found = @($r.Rows | ForEach-Object { ([string]$_['value']).ToLowerInvariant() -replace '^/subscriptions/', '' })
    $missing = @($script:Cfg.SubList | Where-Object { $found -notcontains $_ })
    if ($missing.Count) { throw "Subscription(s) not under management group '$($script:Cfg.MG)': $($missing -join ', '); fail closed." }
    $pre.Add([ordered]@{ check = 'managementGroupMembership'; id = $script:Cfg.MG; state = 'ok' })
    if ($script:Cfg.MG -eq $script:Cfg.Tenant -and $script:Cfg.AllowMg) { Write-Warning 'Management group is the tenant root: the MG cost query reads tenant-wide costs.' }
    if ($script:Cfg.WorkspaceId) {
        $h = Invoke-WbHttp 'GET' ('https://' + $script:ArmHost + $script:Cfg.WorkspaceIdOriginal + '?api-version=2023-09-01') $null
        if ($h.Status -eq 200) {
            $wsResource = ConvertFrom-Json -InputObject $h.Content -AsHashtable
            $cid = [string]$wsResource['properties']['customerId']
            if ([string]$wsResource['id'] -eq $script:Cfg.WorkspaceIdOriginal -and $cid -match $script:GuidRx) {
                $script:Cfg.WorkspaceCustomerId = $cid.ToLowerInvariant()
                $pre.Add([ordered]@{ check = 'workspace'; id = 'verified'; state = 'ok' })
            }
        }
        if (-not $script:Cfg.WorkspaceCustomerId) { $pre.Add([ordered]@{ check = 'workspace'; id = 'unverified'; state = "HTTP $($h.Status)" }); Write-Warning 'Workspace not verified: Logs panels will be blocked-workspace-unverified.' }
    }
    return $pre
}

function Add-WbJournal([string]$Name, $Record) {
    if (-not $script:Cfg.Zip) { return }
    $file = Join-Path $script:Cfg.OutDir ($Name + '.jsonl')
    [System.IO.File]::AppendAllText($file, ((ConvertTo-Json -InputObject $Record -Compress -Depth 12) + "`n"))
}

function Add-WbEntry($Entries, $Entry) {
    $Entries.Add($Entry)
    Add-WbJournal 'entries' $Entry
}

function Write-WbStatus([string]$State, $Manifest, [string]$TemplateName, [string]$TemplateSha) {
    $status = [ordered]@{
        state = $State; mode = $script:Cfg.Mode; full = $script:Cfg.Full; exporter = $script:ExporterVersion
        template = $TemplateName; templateSha256 = $TemplateSha
        utc = [datetime]::UtcNow.ToString('o'); requests = $script:RequestCount
        entriesByState = $(if ($Manifest) { $Manifest.entriesByState } else { $null })
        note = 'Completed means the exporter finished evaluation, not that all data was accessible or complete. Only workbook-export.zip is a final archive. For recovery, use the last valid journal record per id and variant.'
    }
    $dest = Join-Path $script:Cfg.OutDir 'status.json'
    ConvertTo-Json -InputObject $status -Depth 5 | Set-Content -LiteralPath ($dest + '.new') -Encoding utf8NoBOM
    [System.IO.File]::Move(($dest + '.new'), $dest, $true)
}

function Complete-WbZip([string]$Directory) {
    $archive = Join-Path $Directory 'workbook-export.zip'
    $pending = $archive + '.partial'
    [System.IO.Compression.ZipFile]::CreateFromDirectory($script:Cfg.OutDir, $pending, [System.IO.Compression.CompressionLevel]::Optimal, $false)
    [System.IO.File]::Move($pending, $archive)
    try { Remove-Item -LiteralPath $script:Cfg.OutDir -Recurse -Force }
    catch { Write-Warning "Archive finalized; deletion of private recovery files did not complete: $($script:Cfg.OutDir)" }
    return $archive
}

function Write-WbManifest($Template, $Model, $Entries, $Pre) {
    $byState = [ordered]@{}
    foreach ($g in ($Entries | Group-Object { $_.state } | Sort-Object Name)) { $byState[$g.Name] = $g.Count }
    $byKind = [ordered]@{}
    foreach ($g in ($Entries | Where-Object { -not $_.variant } | Group-Object { $_.kind } | Sort-Object Name)) { $byKind[$g.Name] = $g.Count }
    $m = [ordered]@{
        release = $(if ($Template.Identity) { $Template.Identity.Release } else { $Release }); language = $(if ($Template.Identity) { $Template.Identity.Language } else { $Language })
        classification = 'PRIVATE - contains environment data; do not publish or share'
        exporter = $script:ExporterVersion; mode = $script:Cfg.Mode; generatedUtc = [datetime]::UtcNow.ToString('o'); runStartUtc = $script:Cfg.RunStartUtc.ToString('o')
        powershell = $PSVersionTable.PSVersion.ToString()
        template = [ordered]@{ name = $Template.Name; sha256 = $Template.Sha256; reviewed = $Template.Reviewed }
        scope = [ordered]@{ tenant = $script:Cfg.Tenant; managementGroup = $script:Cfg.MG; subscriptions = $script:Cfg.SubList; workspace = $script:Cfg.WorkspaceIdOriginal; workspaceVerified = ($script:Cfg.Mode -eq 'Execute' -and [bool]$script:Cfg.WorkspaceCustomerId)
            note = 'ARG uses only the explicit subscriptions; Logs use only the workspace (not filtered by subscription); RG-only authorization is not supported' }
        options = [ordered]@{ period = $Period; overrides = @($script:Cfg.Overrides.Keys | Sort-Object); evidenceSource = $(if ($script:Cfg.Overrides.ContainsKey($script:EvidenceParam)) { $script:Cfg.Overrides[$script:EvidenceParam] } else { 'all' }); selectionVariants = $script:Cfg.SelectionVariants; includeOnDemand = $script:Cfg.IncludeOnDemand; allowManagementGroupScope = $script:Cfg.AllowMg; sampleRows = $script:Cfg.SampleRows; maxRows = $script:Cfg.MaxRows; maxRequests = $script:Cfg.MaxRequests }
        inventory = $Model.Counts; expectedInventory = $script:ExpectedInventory
        preflight = $Pre; requests = $script:RequestCount
        baseUnitsByKind = $byKind; entriesByState = $byState
        completeness = 'Not a portal parity claim: compare matching scope, actual time windows, evidence source and selection. Runs evaluate their own time-dependent inputs and are not a common snapshot. Partial entries are incomplete; sample clipping is separate. Blocked/skipped entries were not executed, and empty does not prove absence.'
        entries = $Entries
    }
    if ($script:Cfg.Full) {
        $m.options.full = $true; $m.options.maxRows = $null; $m.options.sampleRows = 0
        $m.sourceLimits = [ordered]@{
            ARG = 'Official skip tokens only; KQL caps stay. Azure can omit a token even when it reports truncation. Pages do not form a snapshot.'
            ParamQuery = 'Same ARG limits; selection-dependent coverage is not a Cartesian product. Existing visibility and selection constraints apply.'
            Logs = 'No official continuation for the Logs Query API. Native KQL and service limits remain.'
            ARM = 'Official nextLink only, on the same endpoint and reviewed API version. Cost uses POST with the same body; incompatible links are reported as partial.'
            Metrics = 'All resolved and authorized resources are attempted within the shared request budget. Workbook split limits remain. Export grain may differ from the portal.'
            Workbook = 'Workbook display settings stay in the template and are reported as workbookRowLimit where applicable. API rows beyond a display limit are not a claim about what the portal grid shows.'
        }
    }
    if ($script:Cfg.Zip) { $m.options.zip = $true }
    ConvertTo-Json -InputObject $m -Depth 12 | Set-Content -LiteralPath (Join-Path $script:Cfg.OutDir 'manifest.json') -Encoding utf8NoBOM
    $Entries | ForEach-Object { [pscustomobject][ordered]@{ id = $_.id; name = $_.name; kind = $_.kind; variant = $_.variant; evidenceSource = $_.evidenceSource; state = $_.state; parity = $_.parity; rowsReturned = $_.rowsReturned; rowsFetched = $_.rowsFetched; rowsWritten = $_.rowsWritten; clippedAfterFetch = $_.clippedAfterFetch; sourceTruncated = $_.sourceTruncated; httpStatus = $_.httpStatus; reason = $_.reason; group = $_.group; title = $_.title } } |
        Export-Csv -LiteralPath (Join-Path $script:Cfg.OutDir $(if ($script:Cfg.Mode -eq 'Plan') { 'inventory.csv' } else { 'summary.csv' })) -Encoding utf8
    if ($script:Cfg.Mode -eq 'Plan') { Copy-Item -LiteralPath (Join-Path $script:Cfg.OutDir 'manifest.json') -Destination (Join-Path $script:Cfg.OutDir 'plan.json') }
    return $m
}

function Show-WbSummary($M) {
    Write-Host ("Template {0} sha256 {1} reviewed={2}" -f $M.template.name, $M.template.sha256, $M.template.reviewed)
    Write-Host ("Inventory: " + (($M.inventory.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' '))
    Write-Host ("Entries by state: " + (($M.entriesByState.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' '))
    Write-Host ("Requests: {0}. Output (private): {1}" -f $M.requests, $script:Cfg.OutDir)
}
#endregion

#region ---------- self-test ----------
function Invoke-WbSelfTest([string]$TplPath) {
    $fails = New-WbList; $passes = 0
    function Check([bool]$Cond, [string]$Name) { if ($Cond) { $script:stPass++ } else { $script:stFails.Add($Name); Write-Host "FAIL $Name" -ForegroundColor Red } }
    $script:stPass = 0; $script:stFails = $fails
    $tpl = Get-WbTemplate $TplPath
    Check $tpl.Reviewed 'template sha256 in reviewed allowlist'
    $model = Get-WbModel $tpl
    foreach ($k in $script:ExpectedInventory.Keys) { Check ($model.Counts[$k] -eq $script:ExpectedInventory[$k]) "inventory $k = $($script:ExpectedInventory[$k]) (got $($model.Counts[$k]))" }
    Check ($model.Counts['Unsupported'] -eq 0) 'no unsupported query types'
    Check ($model.Params.Contains('Aba') -and $model.Params['Aba'].Class -eq 'ui' -and @($model.Params.Values | Where-Object { $_.Name -like 'Secao*' -and $_.Class -eq 'ui' }).Count -eq 10) 'portal tabs declare Aba and the 10 Secao* parameters as UI selectors'
    $capA = Remove-WbTemplateRowCap "resources | order by id asc | take 1000"
    $capB = Remove-WbTemplateRowCap "resources | take 1000 | project id"
    $capC = Remove-WbTemplateRowCap "resources | take 100"
    $capD = Remove-WbTemplateRowCap "resources | where name == 'x | take 1000'"
    Check ($capA.Removed -and $capA.Query -ceq 'resources | order by id asc' -and -not $capB.Removed -and -not $capC.Removed -and -not $capD.Removed) '-Full removes only a final | take 1000'
    $capT = @($model.Units | Where-Object { $_.Kind -in @('ARG', 'Logs') -and -not $_.IsParam -and (Remove-WbTemplateRowCap ([string]$_.Node.Content['query'])).Removed }).Count
    Check ($capT -gt 0) "template grids with a final | take 1000 found ($capT)"
    # PrepareExcel pure helpers
    $pxCsv = ConvertFrom-PxCsv ('"a","b"' + "`r`n" + '"1","x,""y""' + "`r`n" + 'z"' + "`r`n" + '"",""' + "`r`n") 'selftest'
    Check ($pxCsv.Count -eq 3 -and $pxCsv[1][1] -ceq ('x,"y"' + "`r`n" + 'z') -and $pxCsv[2].Count -eq 2 -and $pxCsv[2][0] -eq '') 'PrepareExcel CSV reader keeps quotes, commas, line breaks and empty fields'
    Check ((ConvertFrom-PxCsv '' 'selftest').Count -eq 0 -and (ConvertFrom-PxCsv ('"only"' + "`n") 'selftest')[0].Count -eq 1) 'PrepareExcel CSV reader handles empty files and one column'
    $threw = $false; try { [void](ConvertFrom-PxCsv ('"a","b"' + "`n" + '"1"x,"2"') 'selftest') } catch { $threw = $true }; Check $threw 'PrepareExcel CSV reader rejects malformed quoting'
    $pxWs = ConvertFrom-PxCsv ('a,b,c' + "`r`n" + ' x ,"  y' + "`r`n" + 'z  ",' + "`r`n" + ',,') 'selftest'
    Check ($pxWs.Count -eq 3 -and $pxWs[1][0] -ceq ' x ' -and $pxWs[1][1] -ceq ("  y`r`nz  ") -and $pxWs[1][2] -ceq '' -and $pxWs[2].Count -eq 3 -and ($pxWs[2] -join '|') -ceq '||') 'PrepareExcel CSV reader keeps whitespace, CRLF inside quotes and trailing empty fields'
    foreach ($bad in @('"a,b', 'a"b,c', '"a"b,c', '"a",b"')) { $threw = $false; try { [void](ConvertFrom-PxCsv $bad 'selftest') } catch { $threw = $true }; Check $threw "PrepareExcel CSV reader rejects malformed input: $bad" }
    $pxBig = ConvertFrom-PxCsv ('"' + ('x' * 5000000) + '","' + ('y""' * 1000000) + '"' + "`n") 'selftest'
    Check ($pxBig.Count -eq 1 -and $pxBig[0][0].Length -eq 5000000 -and $pxBig[0][1].Length -eq 2000000) 'PrepareExcel CSV reader is linear on large quoted fields'
    Check ((Protect-PxCellText '=1+1') -ceq "'=1+1" -and (Protect-PxCellText "'a") -ceq "''a" -and (Protect-PxCellText '@x') -ceq "'@x" -and (Protect-PxCellText 'a=b') -ceq 'a=b' -and $null -eq (Protect-PxCellText '')) 'PrepareExcel prefixes only risky leading characters'
    $pxJson = ConvertFrom-PxJsonText '{"a":[1,null,true,"2026-01-01T00:00:00Z"],"b":{}}' 'selftest'
    Check ($pxJson['a'].Count -eq 4 -and $pxJson['a'][0] -ceq '1' -and $null -eq $pxJson['a'][1] -and $pxJson['a'][2] -eq $true -and $pxJson['a'][3] -ceq '2026-01-01T00:00:00Z' -and $pxJson['b'].Count -eq 0) 'PrepareExcel JSON keeps raw numbers and date-like text'
    $threw = $false; try { [void](ConvertFrom-PxJsonText '{"a":1,"a":2}' 'selftest') } catch { $threw = $true }; Check $threw 'PrepareExcel JSON rejects duplicate properties'
    $pxD = [System.Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal); $pxD['v'] = ''; $pxD['n'] = $null; $pxD['i'] = '5'; $pxD['s'] = 'x'; $pxD['b'] = $true
    Check ((Get-PxText $pxD 'v' 'selftest' -AllowNull -AllowEmpty) -ceq '' -and (Get-PxText $pxD 'v' 'selftest' -AllowEmpty) -ceq '' -and $null -eq (Get-PxText $pxD 'n' 'selftest' -AllowNull -AllowEmpty) -and (Get-PxText $pxD 's' 'selftest' -AllowNull -AllowEmpty) -ceq 'x') 'PrepareExcel text accepts empty, null and text when explicitly allowed'
    $threw = $false; try { [void](Get-PxText $pxD 'v' 'selftest') } catch { $threw = $true }; Check $threw 'PrepareExcel text rejects empty by default'
    $threw = $false; try { [void](Get-PxText $pxD 'n' 'selftest' -AllowEmpty) } catch { $threw = $true }; Check $threw 'PrepareExcel text rejects null unless AllowNull'
    $threw = $false; try { [void](Get-PxText $pxD 'missing' 'selftest' -AllowNull -AllowEmpty) } catch { $threw = $true }; Check $threw 'PrepareExcel text rejects a missing key even when empty or null is allowed'
    $threw = $false; try { [void](Get-PxText $pxD 'b' 'selftest' -AllowNull -AllowEmpty) } catch { $threw = $true }; Check $threw 'PrepareExcel text rejects a wrong type even when empty or null is allowed'
    # JSONPath
    $doc = ConvertFrom-Json -InputObject '{"value":[{"name":"a","properties":{"logs":[{"category":"x"},{"category":"y"}]}},{"name":"b","properties":{"logs":[]}}],"properties":{"rows":[[1.5,"r1"],[2,"r2"]]}}' -AsHashtable
    Check ((Invoke-WbJsonPath $doc '$.value[*]').Count -eq 2) 'jsonpath $.value[*]'
    Check ((Invoke-WbJsonPath $doc '$.value[*].properties.logs[*]').Count -eq 2) 'jsonpath nested wildcard'
    $t = Convert-WbJsonPathTable $doc @{ tablePath = '$.properties.rows[*]'; columns = @(@{ path = '$[0]'; columnid = 'c' }, @{ path = '$[1]'; columnid = 'r' }) }
    Check ($t.Count -eq 2 -and $t[1]['r'] -eq 'r2') 'jsonpath index columns'
    $pages = ConvertFrom-Json -InputObject '[{"value":[{"eventTimestamp":"t1","caller":"c"}]},{"value":[{"eventTimestamp":"t2"}]}]' -AsHashtable
    Check ((Invoke-WbJsonPath (, $pages) '$..[?(@.eventTimestamp)]').Count -eq 2) 'jsonpath recursive filter over pages'
    $threw = $false; try { [void](Split-WbJsonPath '$.a[?(@.x>1)]') } catch { $threw = $true }; Check $threw 'jsonpath rejects unsupported filter'
    # policy gate
    $tenant = '11111111-1111-1111-1111-111111111111'; $sub = '22222222-2222-2222-2222-222222222222'; $other = '33333333-3333-3333-3333-333333333333'
    $wsId = "/subscriptions/$other/resourceGroups/rg-log/providers/Microsoft.OperationalInsights/workspaces/ws1"; $cid = '44444444-4444-4444-4444-444444444444'
    $outDir = Join-Path (Get-Location) ('wbexport-selftest-' + [datetime]::UtcNow.ToString('yyyyMMddHHmmss'))
    $script:TestCtx = @{ Tenant = $tenant; Sub = $sub; Ws = $wsId; Cid = $cid }
    $script:MockTransport = {
        param($Method, $Uri, $Body)
        $u = [uri]$Uri; $p = $u.AbsolutePath; $T = $script:TestCtx
        $ok = { param($o) @{ Status = 200; Content = (ConvertTo-Json -InputObject $o -Depth 20 -Compress) } }
        if ($Method -eq 'GET' -and $p -match '^/subscriptions/([0-9a-f-]{36})$') { return (& $ok @{ subscriptionId = $Matches[1]; tenantId = $T.Tenant; state = 'Enabled' }) }
        if ($Method -eq 'GET' -and $p -eq $T.Ws) { return (& $ok @{ id = $T.Ws; properties = @{ customerId = $T.Cid } }) }
        if ($Method -eq 'POST' -and $p -eq '/providers/Microsoft.ResourceGraph/resources') {
            $b = ConvertFrom-Json -InputObject $Body -AsHashtable
            $q = [string]$b['query']
            if ($q -in @('mock-page-complete', 'mock-page-cap', 'mock-page-error')) {
                if (-not $b['options']['$skipToken']) { return (& $ok @{ data = @(@{ id = 'a' }); totalRecords = 2; resultTruncated = 'true'; '$skipToken' = 'next' }) }
                if ($q -eq 'mock-page-error') { return @{ Status = 403; Content = '{"error":{"code":"Forbidden"}}' } }
                return (& $ok @{ data = @(@{ id = 'b' }); totalRecords = 2; resultTruncated = 'false' })
            }
            if ($q -match '^\s*advisorresources') { return (& $ok @{ data = @(); totalRecords = 0 }) }
            # Both Guardrails query shapes start with resourcecontainers, but only the count projects v.
            if ($q -match 'GRD\|ALERTA' -and $q -match 'GRD\|DENY') {
                if ($q -match '\|\s*project\s+v\s*=') { return (& $ok @{ data = @(@{ v = '0,1,0,1' }); totalRecords = 1 }) }
                return (& $ok @{ data = @(@{ IdItem = "Guardrails|/subscriptions/$($T.Sub)|grd|alerta"; Leitura = 'Conferir'; Recurso = "/subscriptions/$($T.Sub)"; Fonte = 'Guardrails' }); totalRecords = 1 })
            }
            # LockSubscriptionValidated: ARG keeps only the root equal to the chosen LockSubscription; summarize without 'by'
            # over no rows still returns one row (empty value), so the template default __nenhuma__ yields no subscription.
            if ($q -match "\|\s*where\s+root\s*==\s*'([^']*)'\s*\|\s*summarize\s+Root\s*=\s*take_any\(root\)") {
                $root = if ($Matches[1] -ceq "/subscriptions/$($T.Sub)") { $Matches[1] } else { '' }
                return (& $ok @{ data = @(@{ value = $root }); totalRecords = 1 })
            }
            $rid = "/subscriptions/$($T.Sub)/resourceGroups/rg1/providers/Microsoft.Storage/storageAccounts/st1"
            if ($q -match 'microsoft.keyvault/vaults') { $rid = "/subscriptions/$($T.Sub)/resourceGroups/rg1/providers/Microsoft.KeyVault/vaults/kv1" }
            elseif ($q -match 'microsoft.cognitiveservices/accounts') { $rid = "/subscriptions/$($T.Sub)/resourceGroups/rg1/providers/Microsoft.CognitiveServices/accounts/ai1" }
            elseif ($q -match 'microsoft.containerregistry') { $rid = "/subscriptions/$($T.Sub)/resourceGroups/rg1/providers/Microsoft.ContainerRegistry/registries/acr1" }
            elseif ($q -match 'userassignedidentities') { $rid = "/subscriptions/$($T.Sub)/resourceGroups/rg1/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id1" }
            if ($q -match '^\s*resourcecontainers') { $rid = "/subscriptions/$($T.Sub)" }
            $rows = @(); for ($i = 1; $i -le 12; $i++) {
                $rows += [ordered]@{ value = $rid; label = "row$i"; v = '2026-12-16T17:00:00Z'
                    Subscription = "/subscriptions/$($T.Sub)"; ResourceGroup = '(todos)'; Recurso = $rid; Verificacao = "Check $($i % 3)"; Area = 'A'; Familia = 'F'; Tatica = 'T'; Recomendacao = 'R'; Funcionalidade = 'X'; Situacao = 'S'; Principal = 'p1'; IPAddress = '10.0.0.1'; Tipo = 'k'; Plano = 'pl'; Cluster = 'aks1' }
            }
            return (& $ok @{ data = $rows; totalRecords = 12 })
        }
        if ($Method -eq 'POST' -and $u.Host -eq 'api.loganalytics.io') {
            $q = [string](ConvertFrom-Json -InputObject $Body -AsHashtable)['query']
            if ($q -match 'SigninLogs') { return @{ Status = 403; Content = '{"error":{"code":"InsufficientAccessError","message":"denied"}}' } }
            if ($q -eq 'mock-partial-logs') { return @{ Status = 200; Content = '{"tables":[{"columns":[{"name":"A"}],"rows":[["x"]]}],"error":{"code":"PartialError"}}' } }
            return (& $ok @{ tables = @(@{ name = 'PrimaryResult'; columns = @(@{ name = 'A'; type = 'string' }, @{ name = 'B'; type = 'long' }); rows = @(@('x', 1), @('y', 2), @('z', 3)) }) })
        }
        if ($Method -eq 'POST' -and $p -match 'CostManagement/query$' -and $Body -eq '{"mock":true}') {
            if ($u.Query -match 'skiptoken') { return (& $ok @{ properties = @{ rows = @(, @(2)) } }) }
            return (& $ok @{ properties = @{ rows = @(, @(1)); nextLink = ("https://management.azure.com$p" + '?api-version=2023-11-01&$skiptoken=next') } })
        }
        if ($Method -eq 'POST' -and $p -match 'CostManagement/query$') { return (& $ok @{ properties = @{ rows = @(, @(1.5, '/x', 'meter', 'USD')) } }) }
        if ($Method -eq 'GET' -and $p -match '/providers/Microsoft\.Insights/metrics$') { return (& $ok @{ value = @(@{ name = @{ value = 'm' }; timeseries = @(@{ metadatavalues = @(@{ value = 'gpt' }); data = @(@{ timeStamp = 't'; total = 5 }) }) }) }) }
        if ($Method -eq 'GET' -and $p -match '/providers/Mock/lists$') {
            $n = if ($u.Query -match 'skiptoken=(\d+)') { [int]$Matches[1] } else { 1 }
            $next = if ($n -lt 12) { "https://management.azure.com$p" + ('?api-version=2020-01-01&$skiptoken=' + ($n + 1)) }
            return (& $ok @{ value = @(@{ ordinal = $n }); nextLink = $next })
        }
        if ($Method -eq 'GET' -and $p -match 'eventtypes/management/values$') {
            if ($u.Query -match 'skiptoken') { return (& $ok @{ value = @(@{ eventTimestamp = 't2'; caller = 'b' }) }) }
            return (& $ok @{ value = @(@{ eventTimestamp = 't1'; caller = 'a' }); nextLink = ('https://management.azure.com' + $p + '?api-version=2015-04-01&$skiptoken=abc') })
        }
        if ($Method -eq 'GET') { return (& $ok @{ value = @(@{ name = 'n1'; properties = @{ status = 'ok' } }, @{ name = 'n2'; properties = @{} }) }) }
        return @{ Status = 404; Content = '{"error":{"code":"NotFound"}}' }
    }
    Set-Variable -Name SubscriptionId -Value @($sub) -Scope Script
    Set-Variable -Name TenantId -Value $tenant -Scope Script
    Set-Variable -Name ManagementGroupId -Value 'mg-test' -Scope Script
    Set-Variable -Name WorkspaceResourceId -Value $wsId -Scope Script
    Set-Variable -Name SelectionVariants -Value 1 -Scope Script
    Set-Variable -Name SampleRows -Value 2 -Scope Script
    Set-Variable -Name IncludeOnDemand -Value ([switch]$true) -Scope Script
    Initialize-WbConfig 'Execute'
    $script:Cfg.AckCloudShell = $true
    Assert-WbScopeArguments $model
    $script:Cfg.OutDir = Assert-WbOutputDirectory $outDir
    $script:Cfg.WorkspaceCustomerId = $cid
    $policyCases = @(
        @('GET', "http://management.azure.com/subscriptions/$sub" + '?api-version=1'),
        @('GET', "https://evil.example/subscriptions/$sub" + '?api-version=1'),
        @('GET', "https://management.azure.com/subscriptions/$other/providers/x" + '?api-version=2020-01-01'),
        @('GET', "https://management.azure.com/subscriptions/$sub/../$other" + '?api-version=2020-01-01'),
        @('DELETE', "https://management.azure.com/subscriptions/$sub" + '?api-version=2020-01-01'),
        @('POST', "https://management.azure.com/subscriptions/$sub/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/s/listKeys" + '?api-version=2023-01-01'),
        @('POST', "https://management.azure.com/providers/Microsoft.Management/managementGroups/mg-test/providers/Microsoft.CostManagement/query" + '?api-version=2023-11-01')
    )
    foreach ($pc in $policyCases) { $threw = $false; try { [void](Assert-WbRequestAllowed $pc[0] $pc[1] '{}') } catch { $threw = $true }; Check $threw "policy refuses $($pc[0]) $($pc[1])" }
    $threw = $false; try { [void](Assert-WbRequestAllowed 'POST' 'https://management.azure.com/providers/Microsoft.ResourceGraph/resources?api-version=2024-04-01' '{"query":"resources","managementGroups":["mg-test"]}') } catch { $threw = $true }; Check $threw 'policy refuses ARG managementGroups scope'
    $threw = $false; try { [void](Assert-WbRequestAllowed 'POST' 'https://management.azure.com/providers/Microsoft.ResourceGraph/resources?api-version=2024-04-01' '{"query":"resources"}') } catch { $threw = $true }; Check $threw 'policy refuses ARG tenant scope'
    Check ((Assert-WbRequestAllowed 'POST' 'https://management.azure.com/providers/Microsoft.ResourceGraph/resources?api-version=2024-04-01' ('{"query":"resources","subscriptions":["' + $sub + '"]}')) -eq 'arg') 'policy allows ARG on allowlist'
    Check ((Assert-WbRequestAllowed 'POST' ("https://api.loganalytics.io/v1/workspaces/$cid/query") '{}') -eq 'logs') 'policy allows verified workspace'
    Check ($null -ne (Test-WbSelectionValue $model 'Sel_tatica' "x' or 1==1")) 'selection rejects quote injection'
    Check ($null -ne (Test-WbSelectionValue $model 'KeyVaultSel' "/subscriptions/$other/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv")) 'selection rejects out-of-scope ARM ID'
    Check ($null -ne (Test-WbSelectionValue $model 'KeyVaultSel' "/subscriptions/$sub/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/s")) 'selection rejects wrong resource type'
    Check ($null -eq (Test-WbSelectionValue $model 'KeyVaultSel' "/subscriptions/$sub/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv")) 'selection accepts in-scope vault'
    Check ($null -ne (Test-WbOverride $model 'Subscription' 'x')) 'override refuses scope parameter'
    Check ($null -ne (Test-WbOverride $model 'JanelaBase' '999d')) 'override refuses value outside jsonData'
    Check ($null -ne (Test-WbOverride $model 'FontePlano' 'invalid')) 'evidence-source override refuses non-template values'
    Check ($null -ne (Test-WbOverride $model 'FontePlano' @('rede', 'rbac'))) 'evidence-source override requires one value'
    Check ($null -eq (Test-WbOverride $model 'FontePlano' 'rede')) 'evidence-source override accepts template value'
    # mock execute
    $pre = Invoke-WbPreflight -Model $model
    $entries = Invoke-WbRun $model
    $m = Write-WbManifest $tpl $model $entries @()
    Check (@($entries | Where-Object { $_.state -eq 'error-internal' }).Count -eq 0) ("no internal errors: " + ((@($entries | Where-Object { $_.state -eq 'error-internal' }) | Select-Object -First 3 | ForEach-Object { "$($_.name): $($_.reason)" }) -join ' | '))
    Check (@($entries | Where-Object { $_.state -eq 'blocked-policy' }).Count -eq 0) ("no policy violations from template requests: " + ((@($entries | Where-Object { $_.state -eq 'blocked-policy' }) | Select-Object -First 3 | ForEach-Object { "$($_.name): $($_.reason)" }) -join ' | '))
    Check (@($entries | Where-Object { $_.state -eq 'ok' -and $_.kind -eq 'ARG' }).Count -gt 150) 'most ARG units ok in mock'
    Check (@($entries | Where-Object { $_.state -eq 'empty' }).Count -gt 0) 'empty state present'
    Check (@($entries | Where-Object { $_.state -eq 'denied' -and $_.kind -eq 'Logs' }).Count -gt 0) 'denied state present for Logs'
    Check (@($entries | Where-Object { $_.clippedAfterFetch -and $_.rowsWritten -le 2 -and $_.rowsFetched -gt $_.rowsWritten }).Count -gt 0) 'sample clipping distinct from fetch'
    $sources = @($entries | Where-Object { $_.evidenceSource -and $_.request -eq 'POST ARG' -and $_.scope -eq 'subscriptions:1' } | ForEach-Object { $_.evidenceSource } | Sort-Object -Unique)
    Check ($sources.Count -eq 9) 'all nine evidence branches execute against the same explicit subscription'
    Check (@($entries | Where-Object { $_.name -eq 'dados_guardrails' -and $_.state -eq 'ok' -and $_.rowsFetched -eq 1 }).Count -eq 1) 'Guardrails grid exports one mock finding'
    Check (@($entries | Where-Object { $_.name -eq 'N_guardrails' -and $_.state -eq 'ok' -and $_.rowsFetched -eq 1 }).Count -eq 1) 'Guardrails count exports one scalar mock row'
    $script:Cfg.Mode = 'Plan'
    $script:Cfg.Overrides['FontePlano'] = 'rede'
    $onlyRede = @(Invoke-WbRun $model | Where-Object { $_.evidenceSource })
    Check ($onlyRede.Count -eq 9 -and @($onlyRede | Where-Object { $_.evidenceSource -eq 'rede' -and $_.state -eq 'planned' }).Count -eq 1 -and
        @($onlyRede | Where-Object { $_.state -eq 'skipped-hidden-in-this-state' }).Count -eq 8) 'explicit evidence source narrows one branch; other eight are reported'
    [void]$script:Cfg.Overrides.Remove('FontePlano')
    $script:Cfg.Mode = 'Execute'
    $normalMaxRows = $script:Cfg.MaxRows
    $script:Cfg.MaxRows = 2
    $paged = Invoke-WbArg @{ Hash = 'mock-page-complete'; Query = 'mock-page-complete'; Subs = @($sub) }
    Check ($paged.Pages -eq 2 -and $paged.Rows.Count -eq 2 -and -not $paged.SourceTruncated) 'ARG complete continuation is not partial'
    $laterError = Invoke-WbArg @{ Hash = 'mock-page-error'; Query = 'mock-page-error'; Subs = @($sub) }
    Check ($laterError.State -eq 'partial' -and $laterError.Rows.Count -eq 1 -and $laterError.SourceTruncated) 'ARG keeps rows when a later page fails'
    $script:Cfg.MaxRows = 1
    $capped = Invoke-WbArg @{ Hash = 'mock-page-cap'; Query = 'mock-page-cap'; Subs = @($sub) }
    Check ($capped.Pages -eq 1 -and $capped.Rows.Count -eq 1 -and $capped.SourceTruncated) 'ARG stops at MaxRows and records truncation'
    $script:Cfg.MaxRows = $normalMaxRows
    Check (@($entries | Where-Object { $_.name -eq 'iacusto_mg' -and $_.state -eq 'blocked-scope-widening' }).Count -eq 1) 'MG cost query blocked without -AllowManagementGroupScope'
    Check (@($entries | Where-Object { $_.variant }).Count -gt 0) 'selection variants executed'
    Check (@($entries | Where-Object { $_.name -eq 'n0' -and $_.variant -and $_.pages -eq 2 }).Count -ge 1) 'GETARRAY follows same-path nextLink'
    $lockDiag = (@($entries | Where-Object { $_.name -in @('LockSubscription', 'LockSubscriptionValidated', 'm8_3_locks') } | ForEach-Object { "$($_.name)[$($_.variant)]=$($_.state) $($_.reason) $($_.request)" }) -join ' | ')
    Check (@($entries | Where-Object { $_.name -eq 'm8_3_locks' -and $_.variant -and $_.state -eq 'ok' }).Count -ge 1) ('derived selection (locks) resolved through variant: ' + $lockDiag)
    Check (@($entries | Where-Object { $_.name -eq 'm8_3_locks' -and -not $_.variant -and $_.state -eq 'blocked-selection-required' -and -not $_.request }).Count -eq 1) ('locks template default (__nenhuma__) sends no ARM request: ' + $lockDiag)
    $lockReq = @($entries | Where-Object { $_.name -eq 'm8_3_locks' -and $_.request } | ForEach-Object { $_.request })
    Check ($lockReq.Count -ge 1 -and @($lockReq | Where-Object { $_ -notlike "GET /subscriptions/$sub/providers/Microsoft.Authorization/locks[?]*" }).Count -eq 0) ('locks ARM GET only on the allowlisted subscription: ' + ($lockReq -join ' | '))
    Check (@($script:RequestLog | Where-Object { $_.path -like '*/providers/Microsoft.Authorization/locks' -and $_.path -ne "/subscriptions/$sub/providers/Microsoft.Authorization/locks" }).Count -eq 0) 'no locks request outside the allowlist'
    Check ($null -ne (Test-WbSelectionValue $model 'LockSubscriptionValidated' "/subscriptions/$other") -and $null -ne (Test-WbSelectionValue $model 'LockSubscriptionValidated' '__nenhuma__') -and $null -eq (Test-WbSelectionValue $model 'LockSubscriptionValidated' "/subscriptions/$sub")) 'locks subscription accepts only the allowlist'
    Check (@($script:RequestLog | Where-Object { $_.method -ne 'GET' -and $_.target -notin @('arg', 'logs', 'cost') }).Count -eq 0) 'only exact POST targets used'
    Check (Test-Path -LiteralPath (Join-Path $script:Cfg.OutDir 'manifest.json')) 'manifest written'
    Check (Test-Path -LiteralPath (Join-Path $script:Cfg.OutDir 'summary.csv')) 'summary written'
    $leftover = @($entries | Where-Object { $_.state -like 'blocked-unresolved*' })
    Check ($leftover.Count -eq 0) ("no unresolved tokens: " + (($leftover | Select-Object -First 5 | ForEach-Object { "$($_.name): $($_.reason)" }) -join ' | '))
    $script:Cfg.Full = $true
    $script:Cfg.MaxRows = 1
    $paged = Invoke-WbArg @{ Hash = 'mock-page-cap'; Query = 'mock-page-cap'; Subs = @($sub) }
    Check ($paged.Pages -eq 2 -and $paged.Rows.Count -eq 2 -and -not $paged.SourceTruncated) 'Full follows ARG skip token past the former row cap'
    $oldBudget = $script:Cfg.MaxRequests
    $script:Cfg.MaxRequests = $script:RequestCount + 1
    $budget = Invoke-WbArg @{ Hash = 'mock-budget'; Query = 'mock-page-complete'; Subs = @($sub) }
    $script:Cfg.MaxRequests = $oldBudget
    Check ($budget.State -eq 'partial' -and $budget.Rows.Count -eq 1 -and $budget.Reason -match 'budget') 'Full preserves received ARG rows when the budget stops pagination'
    $listPath = "/subscriptions/$sub/providers/Mock/lists"
    $listReq = @{ Method = 'GET'; Path = $listPath; Uri = "https://management.azure.com$listPath" + '?api-version=2020-01-01'; Transformer = @{ tablePath = '$.value[*]' } }
    $list = Invoke-WbArm $listReq
    Check ($list.Pages -eq 12 -and $list.Rows.Count -eq 12 -and $list.Rows[11].ordinal -eq 12) 'Full GET transforms every page past the former ARM page cap'
    $costPath = "/subscriptions/$sub/providers/Microsoft.CostManagement/query"
    $costReq = @{ Method = 'POST'; Path = $costPath; Uri = "https://management.azure.com$costPath" + '?api-version=2023-11-01'; Body = '{"mock":true}'; Transformer = @{ tablePath = '$.properties.rows[*]'; columns = @(@{ path = '$[0]'; columnid = 'amount' }) } }
    $cost = Invoke-WbArm $costReq
    Check ($cost.Pages -eq 2 -and $cost.Rows.Count -eq 2 -and $cost.Rows[1].amount -eq 2) 'Full Cost continuation uses the reviewed POST with original body'
    $seen = [System.Collections.Generic.HashSet[string]]::new()
    Check ([bool](Test-WbArmContinuation $costReq ("https://management.azure.com$costPath" + '?api-version=2021-10-01&$skiptoken=next') $seen)) 'Cost continuation refuses API downgrade'
    Check ([bool](Test-WbArmContinuation $costReq ("https://management.azure.com$($costPath.Replace($sub, $other))" + '?api-version=2023-11-01&$skiptoken=next') $seen)) 'Cost continuation refuses scope change'
    Check ([bool](Test-WbArmContinuation $listReq ($listReq.Uri + '&$skiptoken=2&$filter=other') $seen)) 'ARM continuation refuses changed filters'
    Check (-not (Test-WbArmContinuation $listReq ($listReq.Uri + '&$skiptoken=2') $seen)) 'ARM accepts the first same-scope continuation token'
    Check ([bool](Test-WbArmContinuation $listReq ($listReq.Uri + '&$skiptoken=2') $seen)) 'ARM continuation refuses repeated tokens'
    $metricsIds = New-WbList
    for ($i = 1; $i -le 21; $i++) { $metricsIds.Add("/subscriptions/$sub/resourceGroups/rg/providers/Microsoft.CognitiveServices/accounts/ai$i") }
    $metrics = Invoke-WbMetrics @{ Ids = $metricsIds; Metrics = @(@{ Name = 'm'; Namespace = 'Microsoft.CognitiveServices/accounts' }); Timespan = 'range'; Interval = 'PT1H' }
    Check ($metrics.Pages -eq 21 -and $metrics.Rows.Count -eq 21 -and -not $metrics.SourceTruncated) 'Full metrics queries more than 20 resources'
    $logs = Invoke-WbLogs @{ Query = 'mock-partial-logs' }
    Check ($logs.State -eq 'partial' -and $logs.Rows.Count -eq 1 -and $logs.Notes[0] -match 'no continuation') 'Full Logs retains partial data without inventing pages'
    $zipDir = Assert-WbOutputDirectory (Join-Path $outDir 'zip-test')
    $script:Cfg.Zip = $true
    $script:Cfg.SampleRows = 0
    $script:Cfg.OutDir = Join-Path $zipDir '_recovery'
    [void][System.IO.Directory]::CreateDirectory($script:Cfg.OutDir)
    Write-WbStatus 'running-export' $null $tpl.Name $tpl.Sha256
    $one = New-WbList
    $entry = [ordered]@{ id = 'mock'; name = 'mock'; kind = 'ARG'; state = 'ok' }
    Write-WbOutput $entry $paged.Rows
    Add-WbEntry $one $entry
    $saved = Get-Content -LiteralPath (Join-Path $script:Cfg.OutDir 'entries.jsonl') | ConvertFrom-Json
    Check ($saved.rowsWritten -eq 2 -and (Test-Path -LiteralPath (Join-Path $script:Cfg.OutDir $saved.files[1]))) 'Recovery journal and completed data are readable before finalization'
    $zipManifest = Write-WbManifest $tpl $model $one $pre
    Write-WbStatus 'completed' $zipManifest $tpl.Name $tpl.Sha256
    $zipFile = Complete-WbZip $zipDir
    $readZip = [System.IO.Compression.ZipFile]::OpenRead($zipFile)
    try {
        $members = @($readZip.Entries.FullName)
        Check (@(Get-ChildItem -LiteralPath $zipDir -Force).Count -eq 1 -and @('status.json','manifest.json','summary.csv','entries.jsonl','data/mock_mock.json','data/mock_mock.csv').Where({ $_ -notin $members }).Count -eq 0) 'Final ZIP has status, manifest, summary, journal and results; no staging remains'
    }
    finally { $readZip.Dispose() }
    $script:Cfg.OutDir = $outDir
    Write-Host ('Mock states: ' + (($m.entriesByState.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' '))
    $script:MockTransport = $null
    Write-Host ("SelfTest: {0} passed, {1} failed. Mock output: {2}" -f $script:stPass, $fails.Count, $script:Cfg.OutDir)
    return $fails.Count
}
#endregion

#region ---------- offline Excel preparation from a finalized ZIP (-PrepareExcel) ----------
$script:PxSheetExecution = 'Origem_Execucao'
$script:PxSheetEvidence = 'Origem_Evidencias'
$script:PxSourceColumn = 'ArquivoOrigem'
# The nine evidence-source (Plano) data units of the reviewed templates, in workbook order.
$script:PxPlanUnits = @('dados_configuracao', 'dados_rede', 'dados_defender', 'dados_planos', 'dados_rbac', 'dados_policy', 'dados_isencoes', 'dados_advisor', 'dados_guardrails')
# Exporter versions whose finalized ZIP layout (status.json, manifest.json, summary.csv, data/*) is accepted.
$script:PxAcceptedExporters = @('1.0.0', '1.0.1', '1.0.2')
# Earlier exporter versions: ZIPs are accepted with the reviewed templates of their own release.
# 1.0.0 kept the 1,000-row grid cap in the Plano sources. 1.0.1 lists the published templates and the
# pre-release build used during validation (same queries except the Configuration order).
$script:PxLegacyTemplates = @{
    '1.0.0' = @{
        'azure-security-posture-and-exposure-workbook-v1.0.0-compact-en-us.json' = @('1dfbd6d84af1034afb3ebdf6d9ac0c2b64acf5cf3d4bd2bc750b66101b409dbf')
        'azure-security-posture-and-exposure-workbook-v1.0.0-compact-pt-br.json' = @('27c8f71b267c14c676f54f2530c2c355511562665056f16189e7b1977dcc10df')
    }
    '1.0.1' = @{
        'azure-security-posture-and-exposure-workbook-v1.0.1-compact-en-us.json' = @('404bce30f92366ac10f8b5c8d8d415fb47797afbcc0ae0881410d822c1eb77b5', '6baaf4206ce0410db334ae3e009646b00298dc3de8b5f7deb3f822fe5c6d0d00')
        'azure-security-posture-and-exposure-workbook-v1.0.1-compact-pt-br.json' = @('6f1a6568523a0c18c086e5d8dcd7f198715f1e0da1cdd0ccd6f95a57cc568e50', '1074e05c9bd2ed7b9e23cfbbd3955fdbca1cca252ef30431db8c6c69e8a53218')
    }
}
$script:PxSheetSummary = 'Origem_Resumo'
$script:PxSummaryUnit = 'resumo'
$script:PxSummaryFallbackHeader = @('Fonte', 'Linhas', 'Detalhe')
$script:PxSummaryColumns = @('id', 'name', 'kind', 'variant', 'evidenceSource', 'state', 'parity', 'rowsReturned', 'rowsFetched', 'rowsWritten', 'clippedAfterFetch', 'sourceTruncated', 'httpStatus', 'reason', 'group', 'title')
$script:PxLimits = [ordered]@{ MaxZipMembers = 50000; MaxMemberBytes = 256MB; MaxTotalBytes = 2GB; ExcelMaxRows = 1048576; ExcelMaxColumns = 16384; ExcelMaxCellChars = 32767; ExcelCellsPerWrite = 200000 }
# Leading characters that Excel can parse as a formula (ASCII and full-width) plus the apostrophe prefix itself.
$script:PxRiskyLead = [char[]]@([char]'=', [char]'+', [char]'-', [char]'@', [char]"'", [char]0xFF1D, [char]0xFF0B, [char]0xFF0D, [char]0xFF20)
$script:PxUtf8 = [System.Text.UTF8Encoding]::new($false, $true)
$script:PxClock = [System.Diagnostics.Stopwatch]::StartNew()

function Write-PxProgress([string]$Message) {
    # Counts, names of ZIP members and timings only; never data values.
    Write-Host ('[{0:mm\:ss}] {1}' -f $script:PxClock.Elapsed, $Message)
}

if (-not ('PxCsvReader' -as [type])) {
    Add-Type -Language CSharp -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Text;
public static class PxCsvReader {
    // Single forward pass, O(length). Fields are copied verbatim (no trimming); returns null and the failing offset on malformed input.
    public static List<string[]> Parse(string t, out int errorAt) {
        errorAt = -1;
        var rows = new List<string[]>();
        int n = t.Length, pos = 0;
        var rec = new List<string>();
        StringBuilder sb = null;
        while (true) {
            string field;
            if (pos < n && t[pos] == '"') {
                int i = pos + 1, start = i;
                if (sb == null) sb = new StringBuilder(); else sb.Length = 0;
                bool closed = false;
                while (i < n) {
                    int q = t.IndexOf('"', i);
                    if (q < 0) break;
                    sb.Append(t, i, q - i);
                    if (q + 1 < n && t[q + 1] == '"') { sb.Append('"'); i = q + 2; continue; }
                    i = q + 1; closed = true; break;
                }
                if (!closed) { errorAt = pos; return null; }
                field = sb.ToString();
                pos = i;
                if (pos < n && t[pos] != ',' && t[pos] != '\r' && t[pos] != '\n') { errorAt = pos; return null; }
            } else {
                int i = pos;
                while (i < n) { char c = t[i]; if (c == ',' || c == '\r' || c == '\n') break; if (c == '"') { errorAt = i; return null; } i++; }
                field = t.Substring(pos, i - pos);
                pos = i;
            }
            rec.Add(field);
            if (pos < n && t[pos] == ',') { pos++; continue; }
            if (pos < n) { if (t[pos] == '\r' && pos + 1 < n && t[pos + 1] == '\n') pos += 2; else pos++; }
            rows.Add(rec.ToArray());
            rec.Clear();
            if (pos >= n) break;
        }
        return rows;
    }
}
'@
}

function ConvertFrom-PxCsv([string]$Text, [string]$Label) {
    # Strict RFC 4180 reader for Export-Csv output: quoted fields keep commas, quotes and line breaks verbatim.
    if ($Text.Length -gt 0 -and $Text[0] -eq [char]0xFEFF) { $Text = $Text.Substring(1) }
    if ($Text.Trim([char[]]@([char]13, [char]10)).Length -eq 0) { return , ([System.Collections.Generic.List[string[]]]::new()) }
    $errorAt = -1
    $rows = [PxCsvReader]::Parse($Text, [ref]$errorAt)
    if ($null -eq $rows) { throw "PX-CSV invalid CSV in $Label near character $errorAt." }
    return , $rows
}

function Protect-PxCellText([string]$Value) {
    if ([string]::IsNullOrEmpty($Value)) { return $null }
    # A leading apostrophe is Excel's text prefix: it is not stored, so the cell keeps the exact original text.
    if ([System.Array]::IndexOf($script:PxRiskyLead, $Value[0]) -ge 0) { return "'" + $Value }
    return $Value
}

function ConvertFrom-PxJsonElement([System.Text.Json.JsonElement]$El) {
    switch ($El.ValueKind.ToString()) {
        'Object' {
            $d = [System.Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal)
            foreach ($p in $El.EnumerateObject()) {
                if ($d.ContainsKey($p.Name)) { throw "PX-JSON duplicate property '$($p.Name)'." }
                $d[$p.Name] = ConvertFrom-PxJsonElement $p.Value
            }
            return , $d
        }
        'Array' {
            $l = [System.Collections.Generic.List[object]]::new()
            foreach ($v in $El.EnumerateArray()) { $l.Add((ConvertFrom-PxJsonElement $v)) }
            return , $l
        }
        'String' { return $El.GetString() }
        'Number' { return $El.GetRawText() }
        'True' { return $true }
        'False' { return $false }
        'Null' { return $null }
        default { throw 'PX-JSON unsupported value.' }
    }
}

function ConvertFrom-PxJsonText([string]$Text, [string]$Label) {
    try { $doc = [System.Text.Json.JsonDocument]::Parse($Text) }
    catch { throw "PX-JSON $Label is not valid JSON." }
    try { return , (ConvertFrom-PxJsonElement $doc.RootElement) } finally { $doc.Dispose() }
}

function Get-PxField($Dict, [string]$Key, [string]$Label) {
    if ($Dict -isnot [System.Collections.Generic.Dictionary[string, object]]) { throw "PX-SCHEMA $Label is not a JSON object." }
    if (-not $Dict.ContainsKey($Key)) { throw "PX-SCHEMA $Label has no '$Key'." }
    return , $Dict[$Key]
}

function Get-PxText($Dict, [string]$Key, [string]$Label, [switch]$AllowNull, [switch]$AllowEmpty) {
    $v = Get-PxField $Dict $Key $Label
    if ($null -eq $v -and $AllowNull) { return $null }
    if ($v -isnot [string] -or ($v.Length -eq 0 -and -not $AllowEmpty)) { throw "PX-SCHEMA $Label '$Key' must be a $(if ($AllowEmpty) { 'string' } else { 'non-empty string' })." }
    return $v
}

function Get-PxCount($Dict, [string]$Key, [string]$Label) {
    $v = Get-PxField $Dict $Key $Label
    if ($v -isnot [string] -or $v -notmatch '^[0-9]{1,12}$') { throw "PX-SCHEMA $Label '$Key' must be a non-negative integer." }
    return [int64]$v
}

function ConvertTo-PxSummaryText($Value, [string]$Label) {
    # Same rendering as Export-Csv in the exporter: null -> empty, booleans -> True/False, numbers as written.
    if ($null -eq $Value) { return '' }
    if ($Value -is [bool]) { if ($Value) { return 'True' } ; return 'False' }
    if ($Value -is [string]) { return $Value }
    throw "PX-SCHEMA $Label is not a scalar."
}

function Resolve-PxPath([string]$Path, [string]$Label) {
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "$Label is required." }
    if ($Path.StartsWith('\\') -or $Path.StartsWith('//')) { throw "$Label must be a local path (UNC and device paths are refused)." }
    $location = Get-Location
    if ($location.Provider.Name -ne 'FileSystem') { throw 'Run from a local filesystem directory.' }
    $full = [System.IO.Path]::GetFullPath($Path, $location.ProviderPath)
    if ($full.StartsWith('\\') -or $full.StartsWith('//')) { throw "$Label must be a local path (UNC and device paths are refused)." }
    for ($p = $full; $p; $p = [System.IO.Path]::GetDirectoryName($p)) {
        if (Test-Path -LiteralPath $p) {
            $item = Get-Item -LiteralPath $p -Force
            if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) { throw "$Label must not use links or reparse points: $p" }
        }
    }
    return $full
}

function Assert-PxPrivateOutput([string]$Full, [bool]$CheckOnly = $false) {
    foreach ($envName in @('OneDrive', 'OneDriveCommercial', 'OneDriveConsumer')) {
        $p = [Environment]::GetEnvironmentVariable($envName)
        if ($p -and $Full.StartsWith([System.IO.Path]::GetFullPath($p), [StringComparison]::OrdinalIgnoreCase)) { throw "Excel output under $envName is refused (synced to the cloud). Use -ExcelPath with a private local folder." }
    }
    if ($Full -match '(?i)[\\/]clouddrive([\\/]|$)') { throw 'Excel output under Cloud Shell clouddrive (Azure file share) is refused.' }
    if ([System.IO.Path]::GetExtension($Full) -ine '.xlsx') { throw '-ExcelPath must end with .xlsx.' }
    $dir = [System.IO.Path]::GetDirectoryName($Full)
    if (-not $dir -or -not [System.IO.Directory]::Exists($dir)) { throw "Excel output folder does not exist: $dir" }
    if ([System.IO.File]::Exists($Full) -or [System.IO.Directory]::Exists($Full)) {
        if ($CheckOnly) { Write-Warning "Excel output already exists and would not be overwritten: $Full. -ValidateOnly continues; use a new -ExcelPath to create the workbook." }
        else { throw "Excel output already exists (never overwritten): $Full" }
    }
}

function Get-PxFileSha256([string]$Path) {
    $s = [System.IO.File]::Open($Path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { return [Convert]::ToHexString($sha.ComputeHash($s)).ToLowerInvariant() } finally { $sha.Dispose(); $s.Dispose() }
}

function Read-PxMemberText([string]$Name) {
    if (-not $script:PxMembers.ContainsKey($Name)) { throw "PX-ZIP missing member: $Name" }
    $member = $script:PxMembers[$Name]
    if ($member.Length -gt $script:PxLimits.MaxMemberBytes) { throw "PX-LIMIT $Name exceeds $($script:PxLimits.MaxMemberBytes) bytes." }
    $ms = [System.IO.MemoryStream]::new()
    $stream = $member.Open()
    try {
        $buf = [byte[]]::new(81920)
        while (($read = $stream.Read($buf, 0, $buf.Length)) -gt 0) {
            if ($ms.Length + $read -gt $script:PxLimits.MaxMemberBytes) { throw "PX-LIMIT $Name exceeds $($script:PxLimits.MaxMemberBytes) bytes." }
            $ms.Write($buf, 0, $read)
        }
    }
    finally { $stream.Dispose() }
    $script:PxBytesRead += $ms.Length
    if ($script:PxBytesRead -gt $script:PxLimits.MaxTotalBytes) { throw "PX-LIMIT total uncompressed data exceeds $($script:PxLimits.MaxTotalBytes) bytes." }
    try { $text = $script:PxUtf8.GetString($ms.GetBuffer(), 0, [int]$ms.Length) } catch { throw "PX-ZIP $Name is not valid UTF-8." }
    if ($text.Length -gt 0 -and $text[0] -eq [char]0xFEFF) { $text = $text.Substring(1) }
    return $text
}

function Test-PxDataJson([string]$Name, $Entry, [string[]]$CsvHeader, [int64]$Rows) {
    $text = Read-PxMemberText $Name
    try { $doc = [System.Text.Json.JsonDocument]::Parse($text) } catch { throw "PX-JSON $Name is not valid JSON." }
    try {
        $root = $doc.RootElement
        if ($root.ValueKind.ToString() -ne 'Object') { throw "PX-SCHEMA $Name is not a JSON object." }
        $found = @{}
        foreach ($p in $root.EnumerateObject()) {
            if ($found.ContainsKey($p.Name)) { throw "PX-JSON duplicate property in $Name." }
            $found[$p.Name] = $true
            switch -CaseSensitive ($p.Name) {
                'unit' { if ($p.Value.ValueKind.ToString() -ne 'String' -or $p.Value.GetString() -cne $Entry['id']) { throw "PX-SCHEMA $Name unit differs from the manifest." } }
                'name' { if ($p.Value.ValueKind.ToString() -ne 'String' -or $p.Value.GetString() -cne $Entry['name']) { throw "PX-SCHEMA $Name name differs from the manifest." } }
                'columns' {
                    if ($p.Value.ValueKind.ToString() -ne 'Array') { throw "PX-SCHEMA $Name columns is not an array." }
                    $cols = @(foreach ($c in $p.Value.EnumerateArray()) { if ($c.ValueKind.ToString() -ne 'String') { throw "PX-SCHEMA $Name has a non-text column name." }; $c.GetString() })
                    if ($cols.Count -ne $CsvHeader.Count) { throw "PX-SCHEMA $Name columns differ from the CSV header." }
                    for ($i = 0; $i -lt $cols.Count; $i++) { if ($cols[$i] -cne $CsvHeader[$i]) { throw "PX-SCHEMA $Name columns differ from the CSV header." } }
                }
                'rows' {
                    if ($p.Value.ValueKind.ToString() -ne 'Array') { throw "PX-SCHEMA $Name rows is not an array." }
                    if ($p.Value.GetArrayLength() -ne $Rows) { throw "PX-COUNT $Name rows differ from manifest rowsWritten." }
                }
            }
        }
        foreach ($k in @('unit', 'name', 'columns', 'rows')) { if (-not $found.ContainsKey($k)) { throw "PX-SCHEMA $Name has no '$k'." } }
    }
    finally { $doc.Dispose() }
}

function Assert-PxTableLimits($Table, [string]$Sheet) {
    $cols = $Table.Header.Count
    if ($cols -lt 1 -or $cols -gt $script:PxLimits.ExcelMaxColumns) { throw "PX-LIMIT $Sheet needs $cols columns; Excel allows 1..$($script:PxLimits.ExcelMaxColumns)." }
    if ($Table.Rows.Count + 1 -gt $script:PxLimits.ExcelMaxRows) { throw "PX-LIMIT $Sheet needs $($Table.Rows.Count + 1) rows; Excel allows $($script:PxLimits.ExcelMaxRows). Nothing was written." }
    $max = $script:PxLimits.ExcelMaxCellChars
    for ($r = -1; $r -lt $Table.Rows.Count; $r++) {
        [string[]]$src = $Table.Header
        if ($r -ge 0) { $src = $Table.Rows[$r] }
        if ($src.Count -ne $cols) { throw "PX-SCHEMA $Sheet row $($r + 2) has $($src.Count) fields, expected $cols." }
        for ($c = 0; $c -lt $cols; $c++) {
            if ($null -ne $src[$c] -and $src[$c].Length -gt $max) { throw "PX-LIMIT $Sheet row $($r + 2) column $($c + 1) exceeds $max characters (Excel cell limit). Nothing was written." }
        }
    }
}

function Read-PxExport([string]$ZipFull) {
    $result = @{}
    $fs = [System.IO.File]::Open($ZipFull, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read)
    try {
        $zip = [System.IO.Compression.ZipArchive]::new($fs, [System.IO.Compression.ZipArchiveMode]::Read, $false)
        try {
            if ($zip.Entries.Count -gt $script:PxLimits.MaxZipMembers) { throw "PX-LIMIT the ZIP has more than $($script:PxLimits.MaxZipMembers) members." }
            $script:PxMembers = [System.Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal)
            $lower = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
            $script:PxBytesRead = 0
            foreach ($z in $zip.Entries) {
                $n = $z.FullName
                if ($n.EndsWith('/')) { continue }
                if ($n -notmatch '^[A-Za-z0-9_\-]+(/[A-Za-z0-9_\-.]+)*\.[A-Za-z0-9]+$' -or $n -match '(^|/)\.\.?(/|$)') { throw 'PX-ZIP contains an unsafe member name; refused.' }
                if (-not $lower.Add($n)) { throw 'PX-ZIP contains duplicate member names; refused.' }
                $script:PxMembers[$n] = $z
            }
            foreach ($req in @('status.json', 'manifest.json', 'summary.csv')) { if (-not $script:PxMembers.ContainsKey($req)) { throw "PX-ZIP is not a finalized export: $req is missing." } }

            $status = ConvertFrom-PxJsonText (Read-PxMemberText 'status.json') 'status.json'
            $manifest = ConvertFrom-PxJsonText (Read-PxMemberText 'manifest.json') 'manifest.json'
            if ((Get-PxText $status 'state' 'status.json') -cne 'completed') { throw 'PX-STATUS the export is not completed; recovery folders and partial archives are not accepted.' }
            if ((Get-PxText $status 'mode' 'status.json') -cne 'Execute' -or (Get-PxText $manifest 'mode' 'manifest.json') -cne 'Execute') { throw 'PX-STATUS only Execute exports have a summary to prepare.' }
            $exporter = Get-PxText $status 'exporter' 'status.json'
            if ($script:PxAcceptedExporters -notcontains $exporter -or (Get-PxText $manifest 'exporter' 'manifest.json') -cne $exporter) { throw "PX-STATUS exporter version '$exporter' is not an accepted ZIP layout ($($script:PxAcceptedExporters -join ', '))." }
            $tplSha = Get-PxText $status 'templateSha256' 'status.json'
            $tpl = Get-PxField $manifest 'template' 'manifest.json'
            $tplName = (Get-PxText $tpl 'name' 'manifest.template') -replace ' \(renamed copy\)$', ''
            if ((Get-PxText $tpl 'sha256' 'manifest.template') -cne $tplSha) { throw 'PX-STATUS template SHA-256 differs between status.json and manifest.json.' }
            $allowed = $false
            if ($script:PxLegacyTemplates.ContainsKey($exporter)) { $set = $script:PxLegacyTemplates[$exporter]; $allowed = $set.ContainsKey($tplName) -and (@($set[$tplName]) -ccontains $tplSha) }
            else { $allowed = $script:ReviewedTemplates.ContainsKey($tplName) -and $script:ReviewedTemplates[$tplName] -ceq $tplSha }
            if (-not $allowed -or (Get-PxField $tpl 'reviewed' 'manifest.template') -ne $true) { throw 'PX-STATUS the export was not produced from a reviewed template in the SHA-256 allowlist.' }
            if ($exporter -ceq '1.0.0') { Write-Warning 'Exporter 1.0.0 ZIP: Plano sources kept the 1,000-row grid cap. Compare Origem_Resumo with Origem_Evidencias before using the evidence as complete.' }
            if ((Get-PxCount $status 'requests' 'status.json') -ne (Get-PxCount $manifest 'requests' 'manifest.json')) { throw 'PX-COUNT requests differ between status.json and manifest.json.' }
            $entries = Get-PxField $manifest 'entries' 'manifest.json'
            if ($entries -isnot [System.Collections.Generic.List[object]] -or $entries.Count -lt 1) { throw 'PX-SCHEMA manifest.json has no entries.' }

            Write-PxProgress "ZIP index: $($script:PxMembers.Count) members; status.json and manifest.json validated. Checking $($entries.Count) manifest entries (names and file presence; only the nine Plano CSV/JSON are parsed)"
            $byState = [ordered]@{}
            $keys = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
            $files = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
            $plan = [System.Collections.Generic.List[object]]::new()
            $planNo = 0
            $planSeen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
            $resumo = $null
            $resumoSeen = 0
            for ($i = 0; $i -lt $entries.Count; $i++) {
                $e = $entries[$i]
                $label = "manifest entry $($i + 1)"
                $id = Get-PxText $e 'id' $label
                $name = Get-PxText $e 'name' $label
                [void](Get-PxText $e 'kind' $label)
                $variant = Get-PxText $e 'variant' $label -AllowNull -AllowEmpty
                $state = Get-PxText $e 'state' $label
                if ($id -notmatch '^[A-Za-z0-9_\-]+$' -or $state -notmatch '^[a-z][a-z0-9\-]*$') { throw "PX-SCHEMA $label has an invalid id or state." }
                if (-not $keys.Add("$id|$variant")) { throw "PX-SCHEMA $label repeats id and variant." }
                $byState[$state] = 1 + [int]$byState[$state]
                $written = Get-PxCount $e 'rowsWritten' $label
                $fetched = Get-PxCount $e 'rowsFetched' $label
                [void](Get-PxCount $e 'rowsReturned' $label)
                if ($written -gt $fetched) { throw "PX-COUNT $label wrote more rows than it fetched." }
                $list = Get-PxField $e 'files' $label
                if ($list -isnot [System.Collections.Generic.List[object]]) { throw "PX-SCHEMA $label files is not a list." }
                $isPlan = $script:PxPlanUnits -ccontains $name
                if ($isPlan) { [void]$planSeen.Add($name) }
                $isResumo = $name -ceq $script:PxSummaryUnit
                if ($isResumo) { $resumoSeen++; if ($resumoSeen -gt 1) { throw "PX-SCHEMA manifest.json has more than one $($script:PxSummaryUnit) entry." } }
                if ($list.Count -eq 0) {
                    if ($written -ne 0) { throw "PX-COUNT $label reports rowsWritten without data files." }
                    continue
                }
                $base = 'data/{0}_{1}{2}' -f $id, (Get-WbSafeName $name), $(if ($variant) { '__' + (Get-WbSafeName $variant) } else { '' })
                if ($list.Count -ne 2 -or $list[0] -cne "$base.csv" -or $list[1] -cne "$base.json") { throw "PX-SCHEMA $label data files do not match its id, name and variant." }
                foreach ($f in $list) {
                    if (-not $files.Add($f)) { throw "PX-SCHEMA $label reuses a data file of another entry." }
                    if (-not $script:PxMembers.ContainsKey($f)) { throw "PX-ZIP $label data file is missing: $f" }
                }
                if ($isResumo) {
                    $rcsv = ConvertFrom-PxCsv (Read-PxMemberText "$base.csv") "$base.csv"
                    [string[]]$rh = @()
                    if ($rcsv.Count -gt 0) { $rh = $rcsv[0] }
                    if ([math]::Max(0, $rcsv.Count - 1) -ne $written) { throw "PX-COUNT $base.csv row count differs from manifest rowsWritten." }
                    foreach ($row in $rcsv) { if ($row.Count -ne $rh.Count) { throw "PX-SCHEMA $base.csv has rows of different widths." } }
                    $rn = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
                    foreach ($h in $rh) { if ([string]::IsNullOrWhiteSpace($h) -or -not $rn.Add($h) -or $h -ieq $script:PxSourceColumn) { throw "PX-SCHEMA $base.csv has an empty, repeated or reserved column name." } }
                    Test-PxDataJson "$base.json" $e $rh $written
                    $rrows = [System.Collections.Generic.List[string[]]]::new()
                    for ($r = 1; $r -lt $rcsv.Count; $r++) { $rrows.Add([string[]](@($rcsv[$r]) + "$base.csv")) }
                    if ($rh.Count -gt 0) { $resumo = @{ Header = [string[]](@($rh) + $script:PxSourceColumn); Rows = $rrows } }
                    continue
                }
                if (-not $isPlan) { continue }
                $planNo++
                $sw = [System.Diagnostics.Stopwatch]::StartNew()
                Write-PxProgress "Plano source $planNo/$($script:PxPlanUnits.Count) $name ($id): reading $base.csv"
                $csv = ConvertFrom-PxCsv (Read-PxMemberText "$base.csv") "$base.csv"
                [string[]]$header = @()
                if ($csv.Count -gt 0) { $header = $csv[0] }
                $dataRows = [math]::Max(0, $csv.Count - 1)
                if ($dataRows -ne $written) { throw "PX-COUNT $base.csv has $dataRows rows; manifest rowsWritten is $written." }
                if ($header.Count -gt 0 -and $header[0].StartsWith('#TYPE')) { throw "PX-SCHEMA $base.csv has a type-information line." }
                foreach ($row in $csv) { if ($row.Count -ne $header.Count) { throw "PX-SCHEMA $base.csv has rows of different widths." } }
                $names = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
                foreach ($h in $header) {
                    if ([string]::IsNullOrWhiteSpace($h) -or -not $names.Add($h)) { throw "PX-SCHEMA $base.csv has an empty or repeated column name." }
                    if ($h -ieq $script:PxSourceColumn) { throw "PX-SCHEMA $base.csv already has a column named $($script:PxSourceColumn)." }
                }
                if ($written -eq 0 -and $csv.Count -gt 1) { throw "PX-COUNT $base.csv has rows but the manifest reports none." }
                Test-PxDataJson "$base.json" $e $header $written
                Write-PxProgress ("Plano source {0}/{1} {2}: {3} rows x {4} columns validated in {5} ms" -f $planNo, $script:PxPlanUnits.Count, $name, $dataRows, $header.Count, $sw.ElapsedMilliseconds)
                $plan.Add(@{ Entry = $e; File = "$base.csv"; Header = $header; Csv = $csv; Rows = $written })
            }
            foreach ($u in $script:PxPlanUnits) { if (-not $planSeen.Contains($u)) { throw "PX-SCHEMA manifest.json has no entry for Plano unit $u." } }
            foreach ($pair in @(@($status, 'status.json'), @($manifest, 'manifest.json'))) {
                $declared = Get-PxField $pair[0] 'entriesByState' $pair[1]
                if ($declared -isnot [System.Collections.Generic.Dictionary[string, object]] -or $declared.Count -ne $byState.Count) { throw "PX-COUNT entriesByState in $($pair[1]) differs from the manifest entries." }
                foreach ($k in $byState.Keys) { if (-not $declared.ContainsKey($k) -or [string]$declared[$k] -cne [string]$byState[$k]) { throw "PX-COUNT entriesByState in $($pair[1]) differs from the manifest entries." } }
            }

            Write-PxProgress 'Manifest entries checked; reading summary.csv'
            $summary = ConvertFrom-PxCsv (Read-PxMemberText 'summary.csv') 'summary.csv'
            if ($summary.Count -lt 1) { throw 'PX-SCHEMA summary.csv is empty.' }
            $sh = $summary[0]
            if ($sh.Count -ne $script:PxSummaryColumns.Count) { throw 'PX-SCHEMA summary.csv columns differ from the exporter summary schema.' }
            for ($c = 0; $c -lt $sh.Count; $c++) { if ($sh[$c] -cne $script:PxSummaryColumns[$c]) { throw 'PX-SCHEMA summary.csv columns differ from the exporter summary schema.' } }
            if ($summary.Count - 1 -ne $entries.Count) { throw "PX-COUNT summary.csv has $($summary.Count - 1) rows; manifest.json has $($entries.Count) entries." }
            for ($i = 0; $i -lt $entries.Count; $i++) {
                $row = $summary[$i + 1]
                if ($row.Count -ne $sh.Count) { throw "PX-SCHEMA summary.csv row $($i + 2) has $($row.Count) fields." }
                for ($c = 0; $c -lt $sh.Count; $c++) {
                    $expected = ConvertTo-PxSummaryText (Get-PxField $entries[$i] $sh[$c] "manifest entry $($i + 1)") "manifest entry $($i + 1) $($sh[$c])"
                    if ($row[$c] -cne $expected) { throw "PX-COUNT summary.csv row $($i + 2) column '$($sh[$c])' differs from manifest entry $($i + 1)." }
                }
            }

            Write-PxProgress "summary.csv matches manifest field by field ($($entries.Count) rows); merging Plano rows"
            $columns = [System.Collections.Generic.List[string]]::new()
            $index = [System.Collections.Generic.Dictionary[string, int]]::new([StringComparer]::Ordinal)
            $byCase = [System.Collections.Generic.Dictionary[string, string]]::new([StringComparer]::OrdinalIgnoreCase)
            foreach ($u in $plan) {
                foreach ($h in $u.Header) {
                    $existing = $null
                    if ($byCase.TryGetValue($h, [ref]$existing)) {
                        if ($existing -cne $h) { throw "PX-SCHEMA Plano column names differ only by case in $($u.File)." }
                        continue
                    }
                    $byCase[$h] = $h
                    $index[$h] = $columns.Count
                    $columns.Add($h)
                }
            }
            $columns.Add($script:PxSourceColumn)
            $width = $columns.Count
            $evidenceRows = [System.Collections.Generic.List[string[]]]::new()
            foreach ($u in $plan) {
                $map = [int[]]@(foreach ($h in $u.Header) { $index[$h] })
                for ($r = 1; $r -lt $u.Csv.Count; $r++) {
                    $out = [string[]]::new($width)
                    $src = $u.Csv[$r]
                    for ($c = 0; $c -lt $map.Count; $c++) { $out[$map[$c]] = $src[$c] }
                    $out[$width - 1] = $u.File
                    $evidenceRows.Add($out)
                }
            }
            $summaryRows = [System.Collections.Generic.List[string[]]]::new()
            for ($i = 1; $i -lt $summary.Count; $i++) { $summaryRows.Add($summary[$i]) }
            $result.Execution = @{ Header = [string[]]$sh; Rows = $summaryRows }
            $result.Evidence = @{ Header = $columns.ToArray(); Rows = $evidenceRows }
            if (-not $resumo) { $resumo = @{ Header = [string[]](@($script:PxSummaryFallbackHeader) + $script:PxSourceColumn); Rows = [System.Collections.Generic.List[string[]]]::new() } }
            $result.Summary = $resumo
            $result.PlanEntries = @(foreach ($e in $entries) { if ($script:PxPlanUnits -ccontains $e['name']) { [pscustomobject]@{ Id = $e['id']; Name = $e['name']; Variant = $e['variant']; State = $e['state']; Rows = [int64]$e['rowsWritten'] } } })
            $result.ByState = $byState
            Write-PxProgress "Merged $($evidenceRows.Count) evidence rows"
            $result.Exporter = $exporter
            $result.Template = $tplName
        }
        finally { $zip.Dispose() }
    }
    finally { $fs.Dispose() }
    $script:PxMembers = $null
    return $result
}

function Write-PxSheet($Sheet, $Table) {
    $cols = $Table.Header.Count
    $total = $Table.Rows.Count + 1
    $all = $Sheet.Range($Sheet.Cells.Item(1, 1), $Sheet.Cells.Item($total, $cols))
    $all.NumberFormat = '@'
    $chunk = [int][math]::Max(1, [math]::Floor($script:PxLimits.ExcelCellsPerWrite / $cols))
    for ($start = 0; $start -lt $total; $start += $chunk) {
        $count = [int][math]::Min($chunk, $total - $start)
        $buffer = [object[,]]::new($count, $cols)
        for ($r = 0; $r -lt $count; $r++) {
            [string[]]$src = $Table.Header
            if ($start + $r -gt 0) { $src = $Table.Rows[$start + $r - 1] }
            for ($c = 0; $c -lt $cols; $c++) { $buffer[$r, $c] = Protect-PxCellText $src[$c] }
        }
        $target = $Sheet.Range($Sheet.Cells.Item($start + 1, 1), $Sheet.Cells.Item($start + $count, $cols))
        $target.Value2 = $buffer
    }
}

function Test-PxSheet($Sheet, $Table, [string]$Label) {
    $cols = $Table.Header.Count
    $total = $Table.Rows.Count + 1
    $used = $Sheet.UsedRange
    if ($used.Row -ne 1 -or $used.Column -ne 1 -or $used.Rows.Count -gt $total -or $used.Columns.Count -gt $cols) { throw "PX-EXCEL $Label has cells outside the expected range; nothing was saved." }
    $hf = $used.HasFormula
    if ($hf -isnot [bool] -or $hf) { throw "PX-EXCEL $Label contains a formula; nothing was saved." }
    $chunk = [int][math]::Max(1, [math]::Floor($script:PxLimits.ExcelCellsPerWrite / $cols))
    for ($start = 0; $start -lt $total; $start += $chunk) {
        $count = [int][math]::Min($chunk, $total - $start)
        $target = $Sheet.Range($Sheet.Cells.Item($start + 1, 1), $Sheet.Cells.Item($start + $count, $cols))
        $hf = $target.HasFormula
        if ($hf -isnot [bool] -or $hf) { throw "PX-EXCEL $Label contains a formula; nothing was saved." }
        $vals = $target.Value2
        $isArray = $vals -is [System.Array]
        $lb0 = if ($isArray) { $vals.GetLowerBound(0) } else { 0 }
        $lb1 = if ($isArray) { $vals.GetLowerBound(1) } else { 0 }
        for ($r = 0; $r -lt $count; $r++) {
            [string[]]$src = $Table.Header
            if ($start + $r -gt 0) { $src = $Table.Rows[$start + $r - 1] }
            for ($c = 0; $c -lt $cols; $c++) {
                $got = if ($isArray) { $vals.GetValue($lb0 + $r, $lb1 + $c) } else { $vals }
                $exp = $src[$c]
                $same = if ([string]::IsNullOrEmpty($exp)) { $null -eq $got -or ($got -is [string] -and $got.Length -eq 0) } else { $got -is [string] -and [string]::Equals($got, $exp, [StringComparison]::Ordinal) }
                if (-not $same) { throw "PX-EXCEL could not preserve the text of $Label row $($start + $r + 1) column $($c + 1); nothing was saved." }
            }
        }
    }
}

function Test-PxXlsxPackage([string]$Path) {
    $settings = [System.Xml.XmlReaderSettings]::new()
    $settings.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
    $settings.XmlResolver = $null
    $zip = [System.IO.Compression.ZipFile]::OpenRead($Path)
    try {
        $sheets = [System.Collections.Generic.List[string]]::new()
        $sheetParts = 0
        foreach ($z in $zip.Entries) {
            if ($z.FullName -match '(?i)^xl/(externalLinks/|connections\.xml|vbaProject\.bin|queryTables/)') { throw 'PX-EXCEL the saved package contains external links, connections or macros.' }
            $isWorkbook = $z.FullName -ceq 'xl/workbook.xml'
            $isSheet = $z.FullName -match '^xl/worksheets/[^/]+\.xml$'
            if (-not ($isWorkbook -or $isSheet)) { continue }
            if ($isSheet) { $sheetParts++ }
            $s = $z.Open()
            try {
                $reader = [System.Xml.XmlReader]::Create($s, $settings)
                try {
                    while ($reader.Read()) {
                        if ($reader.NodeType -ne [System.Xml.XmlNodeType]::Element) { continue }
                        if ($isSheet -and $reader.LocalName -ceq 'f') { throw 'PX-EXCEL the saved package contains a formula.' }
                        if ($isWorkbook -and $reader.LocalName -ceq 'sheet') { $sheets.Add($reader.GetAttribute('name')) }
                    }
                }
                finally { $reader.Dispose() }
            }
            finally { $s.Dispose() }
        }
        if ($sheets.Count -ne 3 -or $sheetParts -ne 3 -or $sheets[0] -cne $script:PxSheetExecution -or $sheets[1] -cne $script:PxSheetEvidence -or $sheets[2] -cne $script:PxSheetSummary) { throw "PX-EXCEL the saved package must contain exactly $($script:PxSheetExecution), $($script:PxSheetEvidence) and $($script:PxSheetSummary)." }
    }
    finally { $zip.Dispose() }
}

function Save-PxWorkbook($Data, [string]$ExcelFull) {
    if (-not $IsWindows) { throw 'PX-EXCEL -PrepareExcel needs Windows with desktop Excel. Use -ValidateOnly on other systems.' }
    $dir = [System.IO.Path]::GetDirectoryName($ExcelFull)
    $partial = Join-Path $dir ('{0}.partial-{1}.xlsx' -f [System.IO.Path]::GetFileNameWithoutExtension($ExcelFull), [guid]::NewGuid().ToString('N').Substring(0, 12))
    if ([System.IO.File]::Exists($partial)) { throw "PX-EXCEL temporary file already exists: $partial" }
    $xl = $null; $wb = $null; $saved = $false
    try {
        try { $xl = New-Object -ComObject Excel.Application } catch { throw 'PX-EXCEL desktop Excel (COM) is not available. Use -ValidateOnly to check the ZIP without Excel.' }
        $xl.Visible = $false
        $xl.DisplayAlerts = $false
        $xl.ScreenUpdating = $false
        $xl.EnableEvents = $false
        $xl.AskToUpdateLinks = $false
        $xl.AutomationSecurity = 3
        $wb = $xl.Workbooks.Add(-4167)
        $xl.Calculation = -4135
        $xl.CalculateBeforeSave = $false
        if ($wb.Sheets.Count -ne 1) { throw 'PX-EXCEL a new workbook did not start with exactly one worksheet.' }
        $ws1 = $wb.Worksheets.Item(1)
        $ws1.Name = $script:PxSheetExecution
        $ws2 = $wb.Worksheets.Add([System.Reflection.Missing]::Value, $ws1)
        $ws2.Name = $script:PxSheetEvidence
        $ws3 = $wb.Worksheets.Add([System.Reflection.Missing]::Value, $ws2)
        $ws3.Name = $script:PxSheetSummary
        if ($wb.Sheets.Count -ne 3 -or $wb.Worksheets.Item(1).Name -cne $script:PxSheetExecution -or $wb.Worksheets.Item(2).Name -cne $script:PxSheetEvidence -or $wb.Worksheets.Item(3).Name -cne $script:PxSheetSummary) { throw 'PX-EXCEL could not create exactly the three expected worksheets.' }
        Write-Host "Writing $($script:PxSheetExecution) ($($Data.Execution.Rows.Count) rows)..."
        Write-PxSheet $ws1 $Data.Execution
        Write-Host "Writing $($script:PxSheetEvidence) ($($Data.Evidence.Rows.Count) rows)..."
        Write-PxSheet $ws2 $Data.Evidence
        Write-Host "Writing $($script:PxSheetSummary) ($($Data.Summary.Rows.Count) rows)..."
        Write-PxSheet $ws3 $Data.Summary
        Write-Host 'Reading back every cell (text, no formulas)...'
        Test-PxSheet $ws1 $Data.Execution $script:PxSheetExecution
        Test-PxSheet $ws2 $Data.Evidence $script:PxSheetEvidence
        Test-PxSheet $ws3 $Data.Summary $script:PxSheetSummary
        $ws1.Activate()
        try { $wb.RemovePersonalInformation = $true } catch { Write-Warning 'Excel did not accept RemovePersonalInformation; document properties may include the local Office user name.' }
        $wb.SaveAs($partial, 51)
        $saved = $true
        $wb.Close($false)
        $wb = $null
    }
    finally {
        if ($null -ne $wb) { try { $wb.Close($false) } catch { } }
        if ($null -ne $xl) { try { $xl.Quit() } catch { } ; [void][System.Runtime.InteropServices.Marshal]::FinalReleaseComObject($xl) }
        $wb = $null; $xl = $null; $ws1 = $null; $ws2 = $null; $ws3 = $null
        [GC]::Collect(); [GC]::WaitForPendingFinalizers()
        if (-not $saved -and [System.IO.File]::Exists($partial)) { Remove-Item -LiteralPath $partial -Force -ErrorAction SilentlyContinue }
    }
    try {
        Test-PxXlsxPackage $partial
        [System.IO.File]::Move($partial, $ExcelFull, $false)
    }
    catch {
        Remove-Item -LiteralPath $partial -Force -ErrorAction SilentlyContinue
        throw
    }
}

function Invoke-PxPrepareExcel([string]$Zip, [string]$Excel, [bool]$CheckOnly) {
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.ZipFile, System.Text.Json
    $zipFull = Resolve-PxPath $Zip '-ZipPath'
    if (-not [System.IO.File]::Exists($zipFull) -or [System.IO.Path]::GetExtension($zipFull) -ine '.zip') { throw "-ZipPath must point to an existing finalized .zip file: $zipFull" }
    if (-not $Excel) { $Excel = Join-Path ([System.IO.Path]::GetDirectoryName($zipFull)) ([System.IO.Path]::GetFileNameWithoutExtension($zipFull) + '-origens.xlsx') }
    $excelFull = Resolve-PxPath $Excel '-ExcelPath'
    Assert-PxPrivateOutput $excelFull $CheckOnly
    Write-PxProgress 'Computing ZIP SHA-256'
    $shaBefore = Get-PxFileSha256 $zipFull
    Write-PxProgress "ZIP SHA-256 computed; reading finalized ZIP (read-only): $zipFull"
    $data = Read-PxExport $zipFull
    Write-PxProgress 'ZIP read; checking Excel limits'
    Assert-PxTableLimits $data.Execution $script:PxSheetExecution
    Assert-PxTableLimits $data.Evidence $script:PxSheetEvidence
    Assert-PxTableLimits $data.Summary $script:PxSheetSummary
    $protected = 0
    foreach ($t in @($data.Execution, $data.Evidence, $data.Summary)) { foreach ($row in $t.Rows) { foreach ($v in $row) { if (-not [string]::IsNullOrEmpty($v) -and [System.Array]::IndexOf($script:PxRiskyLead, $v[0]) -ge 0) { $protected++ } } } }
    Write-PxProgress 'Limits and formula-protection scan done'
    Write-Host ("Exporter {0}; reviewed template {1}" -f $data.Exporter, $data.Template)
    Write-Host ("Entries by state: " + (($data.ByState.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' '))
    Write-Host 'Plano units (manifest order):'
    foreach ($p in $data.PlanEntries) { Write-Host ("  {0} {1}{2} state={3} rowsWritten={4}" -f $p.Id, $p.Name, $(if ($p.Variant) { " variant=$($p.Variant)" } else { '' }), $p.State, $p.Rows) }
    Write-Host ("{0}: {1} rows x {2} columns. {3}: {4} rows x {5} columns (source columns + {6})." -f $script:PxSheetExecution, $data.Execution.Rows.Count, $data.Execution.Header.Count, $script:PxSheetEvidence, $data.Evidence.Rows.Count, $data.Evidence.Header.Count, $script:PxSourceColumn)
    Write-Host ("{0}: {1} rows (rows per Plano source before the portal grid cap)." -f $script:PxSheetSummary, $data.Summary.Rows.Count)
    Write-Host "Cells starting with = + - @ or an apostrophe (kept as literal text): $protected"
    if ($CheckOnly) {
        if ((Get-PxFileSha256 $zipFull) -cne $shaBefore) { throw 'PX-ZIP changed while it was being read.' }
        Write-Host "Validation passed (-ValidateOnly). No workbook was created. Target would be: $excelFull"
        return
    }
    Save-PxWorkbook $data $excelFull
    if ((Get-PxFileSha256 $zipFull) -cne $shaBefore) { throw 'PX-ZIP changed while it was being read; review the created workbook before use.' }
    Write-Host "Excel workbook (private, not opened): $excelFull"
    Write-Host "ZIP unchanged, SHA-256 $shaBefore"
}
#endregion

#region ---------- main ----------
if ($PrepareExcel -or $ValidateOnly -or $PSBoundParameters.ContainsKey('ZipPath') -or $PSBoundParameters.ContainsKey('ExcelPath')) {
    # Offline step 2: no template lookup, Az module, authentication or network.
    if (-not $PrepareExcel) { throw '-ZipPath, -ExcelPath and -ValidateOnly are used only with -PrepareExcel.' }
    $pxCommon = @([System.Management.Automation.PSCmdlet]::CommonParameters) + @([System.Management.Automation.PSCmdlet]::OptionalCommonParameters)
    $pxOther = @($PSBoundParameters.Keys | Where-Object { $_ -notin @('PrepareExcel', 'ZipPath', 'ExcelPath', 'ValidateOnly') -and $_ -notin $pxCommon })
    if ($pxOther.Count -gt 0) { throw "-PrepareExcel is offline and cannot be combined with: -$($pxOther -join ', -')" }
    if (-not $ZipPath) { throw '-PrepareExcel requires -ZipPath (the finalized workbook-export.zip).' }
    Invoke-PxPrepareExcel -Zip $ZipPath -Excel $ExcelPath -CheckOnly ([bool]$ValidateOnly)
    exit 0
}
if (-not $TemplatePath) {
    $tplFile = 'azure-security-posture-and-exposure-workbook-v{0}-compact-{1}.json' -f $Release, $Language
    $tplDirs = @($PSScriptRoot)
    if ((Split-Path -Leaf $PSScriptRoot) -eq 'scripts') { $tplDirs += Join-Path (Split-Path -Parent $PSScriptRoot) 'workbooks' }
    $TemplatePath = @($tplDirs | ForEach-Object { Join-Path $_ $tplFile }) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if (-not $TemplatePath) { throw "Template $tplFile not found in the script folder or the sibling workbooks/ folder (use -TemplatePath)." }
}
if (-not (Test-Path -LiteralPath $TemplatePath)) { throw "Template not found: $TemplatePath (use -TemplatePath)." }
Add-Type -AssemblyName System.Web.HttpUtility

if ($SelfTest) {
    $f = Invoke-WbSelfTest $TemplatePath
    exit ([int]($f -gt 0))
}

$mode = if ($Execute) { 'Execute' } else { 'Plan' }
$tpl = Get-WbTemplate $TemplatePath
if ($mode -eq 'Execute' -and -not $tpl.Reviewed) { throw "Template SHA-256 $($tpl.Sha256) is not in the reviewed compact-template allowlist; refusing to execute." }
if (-not $tpl.Reviewed) { Write-Warning "Template SHA-256 $($tpl.Sha256) is not in the reviewed allowlist (plan only)." }
$model = Get-WbModel $tpl
Initialize-WbConfig $mode
if ($Full -and ($PSBoundParameters.ContainsKey('MaxRows') -or $PSBoundParameters.ContainsKey('SampleRows'))) {
    throw '-Full cannot be combined with -MaxRows or -SampleRows.'
}
if (-not $OutputDirectory) { $OutputDirectory = Join-Path (Get-Location) ('wbexport-v' + $Release + '-' + $mode.ToLowerInvariant() + '-' + [datetime]::UtcNow.ToString('yyyyMMdd-HHmmss')) }
$pre = @()
if ($mode -eq 'Execute') {
    Assert-WbScopeArguments $model
    if (-not $Zip) {
        if (-not (Get-Module -ListAvailable -Name Az.Accounts)) { throw 'Az.Accounts module is required for -Execute.' }
        Import-Module Az.Accounts -ErrorAction Stop
    }
}
else {
    if (-not $script:Cfg.Tenant) { $script:Cfg.Tenant = '00000000-0000-0000-0000-000000000000' }
    if (-not $script:Cfg.MG) { $script:Cfg.MG = '<management-group>' }
    if ($script:Cfg.SubList.Count -eq 0) { $script:Cfg.SubList = @('00000000-0000-0000-0000-000000000000'); [void]$script:Cfg.Subs.Add('00000000-0000-0000-0000-000000000000') }
    if ((Get-WbJsonDataValues $model.Params['Periodo']) -notcontains $Period) { throw "-Period must be one of: $((Get-WbJsonDataValues $model.Params['Periodo']) -join ', ')" }
    $script:Cfg.Overrides['Periodo'] = $Period
    foreach ($k in @($script:Cfg.Overrides.Keys)) { if ($k -ne 'Periodo') { $bad = Test-WbOverride $model $k $script:Cfg.Overrides[$k]; if ($bad) { throw "Invalid -Override $k : $bad" } } }
    if ($script:Cfg.WorkspaceId) { $script:Cfg.WorkspaceCustomerId = '00000000-0000-0000-0000-000000000000' }
}
$privateDir = Assert-WbOutputDirectory $OutputDirectory
$script:Cfg.OutDir = $privateDir
if ($Zip) {
    $script:Cfg.OutDir = Join-Path $privateDir '_recovery'
    [void][System.IO.Directory]::CreateDirectory($script:Cfg.OutDir)
    Write-WbStatus 'running-preflight' $null $tpl.Name $tpl.Sha256
    Write-Host "Private recovery directory: $($script:Cfg.OutDir)"
}
$manifest = $null
try {
    if ($mode -eq 'Execute') {
        if ($Zip) {
            if (-not (Get-Module -ListAvailable -Name Az.Accounts)) { throw 'Az.Accounts module is required for -Execute.' }
            Import-Module Az.Accounts -ErrorAction Stop
        }
        $pre = Invoke-WbPreflight $model
    }
    if ($Zip) { Write-WbStatus 'running-export' $null $tpl.Name $tpl.Sha256 }
    $entries = Invoke-WbRun $model
    $manifest = Write-WbManifest $tpl $model $entries $pre
    if ($Zip) {
        Write-WbStatus 'completed' $manifest $tpl.Name $tpl.Sha256
        $archive = Complete-WbZip $privateDir
        Write-Host "Final ZIP (private): $archive"
        $script:Cfg.OutDir = $privateDir
    }
    Show-WbSummary $manifest
}
catch [System.Management.Automation.PipelineStoppedException] { throw }
catch {
    if ($Zip -and -not [System.IO.File]::Exists((Join-Path $privateDir 'workbook-export.zip'))) {
        try {
            Write-WbStatus 'failed' $manifest $tpl.Name $tpl.Sha256
            Add-WbJournal 'failures' @{ type = $_.Exception.GetType().Name; errorId = $_.FullyQualifiedErrorId }
        }
        catch { }
    }
    throw
}
#endregion
