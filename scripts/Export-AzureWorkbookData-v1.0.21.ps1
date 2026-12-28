#Requires -Version 7.2
<#
.SYNOPSIS
    Template-driven, read-only exporter for the "Azure Security Posture and Exposure" workbook v1.0.21
    (compact EN-US and PT-BR templates; the earlier published templates listed below remain accepted), plus an offline step that
    prepares a text-only Excel workbook from a finalized export ZIP (-PrepareExcel).

.DESCRIPTION
    Reads a reviewed compact workbook template (v1.0.21, or the earlier v1.0.20 through v1.0.5, EN-US or PT-BR) and builds an
    inventory of every data unit: Resource Graph (ARG) grids, Log Analytics (Logs) grids, Azure Resource
    Manager (ARM) REST grids, Azure Monitor metrics items and the parameter queries. No query text is copied
    into this script: everything is taken from the template, whose SHA-256 must match the reviewed allowlist.
    The v1.0.21 inventory has the same 407 definitions as v1.0.20 (382 panels: 288 ARG, 58 Logs, 31 ARM, 2 Merge, 3 metrics,
    and 25 parameters) in both languages. Only the English Policy summary message changes in the queries.
    v1.0.15 and v1.0.14 had 394 (369 + 25); v1.0.10 had 380 (357 + 23);
    v1.0.9 378 (357 + 21); v1.0.8, v1.0.7, v1.0.6 and v1.0.5 376 (355 + 21).

    Identity (v1.0.11): PIM eligible and active grids (Role Eligibility/Assignment Schedule Instances with
    $filter=atScope()), self-assignments and data-plane roles (Resource Graph), and a per-identity view: Role
    Assignments - List For Scope with $filter=assignedTo('<principal>') on the subscription where the principal has
    the most assignments, merged (workbook Merge data source) with a table of role names by definition ID. The
    exporter runs the Merge itself: it requests both sources with the same parameter values and joins them (left
    outer, exact match), as the workbook does. Role names and data-plane permission counts (PermDados) are read with
    Role Definitions - List on each allowlisted subscription, never with a tenant-scope request.

    Inherited assignments (v1.0.9 and later): the grids that read at or above the selected subscription (atScope,
    assignedTo) are exported since exporter 1.0.11. The request targets only an allowlisted subscription; the
    response also lists the management group and root (/) assignments that apply to it, labeled by scope.

    Role names (v1.0.10 and later): the hidden parameters RolesEmUso (role definition GUIDs in use, Resource Graph on the
    selected subscriptions) and NomesPapeis (their names) feed the grids that show role names. In the portal,
    NomesPapeis reads role definitions with a Resource Graph request at tenant scope, because built-in role
    definitions are not returned at subscription or management group scope. The exporter never sends that
    tenant-scope request: it reads Role Definitions - List (GET, api-version 2022-04-01) on each allowlisted
    subscription, keeps only the GUIDs in use and builds the same value (parity scoped-variant). A role whose
    definition is not visible from the allowlisted subscriptions stays unresolved; the five privileged built-ins
    keep their names by ID.

    Inherited assignments: priv_herdadas was portal-only in exporter 1.0.9. The current exporter reads it
    on the selected, allowlisted subscription; in templates 1.0.13 and later, herd merges it with role names.
    Its selection parameter Sel_privsub is shared with priv/priv_tot, where "*" means all selected subscriptions.
    The ARG grid of management groups above the selected subscription (priv_ancestrais) follows the normal
    selection rules below and runs only against the explicit subscriptions; it lists ancestor names, not
    their assignments.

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
    with explicit states: ok, empty, partial, denied, error-*, blocked-*, skipped-* (including
    skipped-portal-only), needs-selection, not-applicable-selection, not-applicable-no-candidate.
    "empty" means the request succeeded with zero rows; it is not proof of absence.
    "not-applicable-selection": an exporter-chosen selection variant is a combination the workbook does not
    show (for example the subscription-wide live Activity Log for a resource-group row, or the resource-group
    panel for the "(todos)" row). "not-applicable-no-candidate": the selection source was read completely and
    has no selectable row (for example no AKS cluster for the AKS detail). Neither is a failure or a zero.
    Throttling: requests are sequential. HTTP 429/503 are retried at most 3 times per
    request after waiting for the service headers (Retry-After; Resource Graph x-ms-user-quota-resets-after;
    Cost Management x-ms-ratelimit-microsoft.costmanagement-*-retry-after and
    x-ms-ratelimit-microsoft.consumption-retry-after: the largest one) plus a small jitter; 400/401/403/404
    are never retried; a transport failure (HTTP 599) is retried once after 5 seconds. Each wait is capped at
    120 seconds and the run has a 900-second retry-wait budget. Resource Graph waits for the quota reset when
    x-ms-user-quota-remaining reaches 0. Cost Management calls are spaced at least 3 seconds apart, and 20
    seconds apart for the same scope when the service returns no remaining-quota header; when a
    x-ms-ratelimit-remaining-microsoft.costmanagement-* header reaches 0 the next call to that scope waits for
    its retry-after (60 seconds if none). These spacings are exporter heuristics, not Microsoft values (the
    Query API documents QPU quotas per tenant). Logs stay under 200 requests per 30 seconds and the Activity
    Log under 50 per 30 seconds (Azure Monitor service limits).
    Resource Graph scope: a request with more than 1,000 subscriptions is never sent (state
    blocked-scope-too-large; batching would change summarize/dcount totals), and a response with
    x-ms-tenant-subscription-limit-hit = true is recorded as partial.
    Each manifest entry records retries,
    retryWaitSeconds, paceWaitSeconds and throttleSource (arg, arm, cost, logs, transport); a request still
    throttled after the retries ends as error-throttled.
    At the end of an Execute run, rerun-incompletos.txt (private output directory, also inside the ZIP) holds
    the command that re-runs only the units that ended error-throttled, error-service, error-timeout or
    partial, with the same scope, period, language and options and -Include; it is also printed.
    CSV formula neutralization (exporter 1.0.3+): a CSV opened directly in a spreadsheet can evaluate a
    cell as a formula. Every CSV value (data/*.csv, summary.csv, inventory.csv) whose first character is
    = + - @ TAB CR (also full-width = + - @) or an apostrophe gets one leading apostrophe. The prefix is
    reversible (remove exactly one leading apostrophe). data/*.json keep the raw values and are the
    authoritative evidence. Each manifest entry records csvNeutralizedCells for its CSV, and the manifest
    has a top-level csvFormulaNeutralization statement with per-file counts. -PrepareExcel removes the
    prefix (and refuses values that are not in the neutralized form) before writing text-only cells.
    Logs results are mapped by column name from the PrimaryResult table; rows whose width differs from
    the column list are an error-response, and a partial error is "partial" even with zero rows.
    "partial" means incomplete source results (e.g. a cap or a failed page); sampling
    is separately marked by clippedAfterFetch. Denied/error/blocked/skipped are not empty.
    To compare in the portal, use the same language, subscriptions, workspace, time
    window and selections; compare source/variant, row counts and request status first.
    Portal time grain, built-in query limits and data freshness can differ.

    Effects: queries read the evaluated resources; this script never creates, changes or deletes Azure
    resources (it does not deploy or save the workbook; doing that in the portal creates or updates a workbook
    resource). Requests consume the service quotas shared with the portal (Resource Graph, Log Analytics,
    Cost Management). Output files (ZIP, CSV, JSON, Excel) can contain sensitive environment data: keep them
    private. One collection per run: manifest.json records the scope, the run date and time (UTC) and the
    state of every query. The script does not compare collections and does not rank or prioritize findings.

    Two-step workflow:
      1. -Execute -Full -Zip ... writes the private workbook-export.zip (unchanged behavior).
      2. -PrepareExcel -ZipPath <zip> runs offline (no Az module, sign-in, template lookup or network) and
         reads status.json, manifest.json, summary.csv and the manifest data files directly from the ZIP,
         which is opened read-only and never modified. It writes one new .xlsx with these worksheets, in order:
           Origem_Execucao   every summary.csv row and column as exported, including empty, blocked,
                             skipped and partial states, plus templateRowCapRemoved from the manifest;
           Origem_Evidencias every row of the nine Plano units (dados_configuracao, dados_rede,
                             dados_defender, dados_planos, dados_rbac, dados_policy, dados_isencoes,
                             dados_advisor, dados_guardrails) from the CSV files listed in the manifest, in
                             manifest order, duplicates preserved, with the stable union of their source
                             columns (first appearance order) plus ArquivoOrigem (the CSV path inside the ZIP);
           Origem_Resumo     every row of the Plano summary unit (resumo: rows per source counted
                             before the portal grid cap) plus ArquivoOrigem, so the evidence rows can
                             be compared with each source's total. Header only if that unit has no data.
           Origem_Escopo     (since 1.0.12) the run scope from manifest.json: tenant, management group,
                             subscriptions, workspace, period, options (including Full and SampleRows), UTC times, release, exporter, template;
           Origem_Alertas, Origem_AttackPaths, Origem_Herdadas, Origem_PIM_Elegiveis, Origem_PIM_Ativas,
           Origem_Identidade, Origem_Autoatribuicoes, Origem_PlanoDados, Origem_KVAccessPolicies (since 1.0.13)
                             (since 1.0.12) every row of the grids d5 (Defender for Cloud alerts), apid
                             (attack paths), herd (inherited, with role names; priv_herdadas before 1.0.13), pim0, pim_ativ, idv, auto, dados and kvap, all variants,
                             with Variante, Selecao (the selection behind each variant) and ArquivoOrigem.
                             Header only when the grid has no data in the ZIP (older templates included).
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
    API. No selection expansion. Temporal partitioning only for the change-history panels with the fixed
    window (HistInicio/HistFim): if Resource Graph reports truncation without a continuation token, the same
    window is split into UTC days (a day that still truncates into 6-hour windows, once), merged,
    de-duplicated by full row and compared with the matching *_tot count (numeric Linhas column); equal counts
    give "ok" with a note, otherwise the entry stays "partial" with the gap. Without -MaxRequests, -Full uses a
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
    file, but parses contents only of the manifest-listed CSV and JSON files of the nine Plano dados_* units, the summary unit and the eight supplementary grids. Progress lines show stages, source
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
    Selects an installed template for -Language: first in the script's own folder, then in the sibling workbooks/ folder when the script is in scripts/. The main branch ships only 1.0.21 (default). For an earlier reviewed release (1.0.20 through 1.0.5), recover the original JSON from Git history and pass it with -TemplatePath.
.PARAMETER Language
    en-us or pt-br. Behavior and scope match; use the corresponding template for portal comparison.
.PARAMETER TemplatePath
    Explicit template path. Its SHA-256 must still be in the reviewed allowlist for -Execute.
    The reviewed files are azure-security-posture-and-exposure-workbook-v1.0.21-compact-en-us.json
    and azure-security-posture-and-exposure-workbook-v1.0.21-compact-pt-br.json. Original reviewed copies from v1.0.20 through v1.0.5 are accepted by SHA-256, even if renamed; they are not shipped on main.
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
    Throttling waits, pacing and retries are described in DESCRIPTION (at most 3 retries per request,
    120 seconds per wait, 900 seconds of retry waits per run).
.PARAMETER Include
    Wildcard filter on unit names (data units only; parameter queries always run).
.PARAMETER Kind
    Filter by kind: ARG, Logs, ARM, Metrics.
.PARAMETER OutputDirectory
    New or empty local directory. Default ./wbexport-<release>-<mode>-<UTC timestamp>.
.PARAMETER AcknowledgeCloudShellStorage
    Required to execute inside Azure Cloud Shell, whose $HOME persists in an Azure file share.

.EXAMPLE
    ./scripts/Export-AzureWorkbookData-v1.0.21.ps1 -SelfTest -Language en-us
    Offline self-test (mock transport) against the v1.0.21 EN-US template; use -Language pt-br for PT-BR.

.EXAMPLE
    ./scripts/Export-AzureWorkbookData-v1.0.21.ps1 -Language pt-br -SubscriptionId 00000000-0000-0000-0000-000000000001 -WorkspaceResourceId '/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/ws'
    Offline plan of the v1.0.21 PT-BR template: inventory and predicted states, no Azure calls.

.EXAMPLE
    # In an already authenticated local PowerShell session with Az.Accounts:
    ./scripts/Export-AzureWorkbookData-v1.0.21.ps1 -Execute -Full -Zip -IncludeOnDemand -Language pt-br -TenantId '<tenant-guid>' -ManagementGroupId '<mg-id>' -SubscriptionId '<approved-sub-guid>' -WorkspaceResourceId '<approved-full-workspace-resource-id>' -Period 7d -OutputDirectory './wbexport-run1'
    One private ZIP; no group-wide cost query. Inspect status and manifest for coverage.

.EXAMPLE
    ./scripts/Export-AzureWorkbookData-v1.0.21.ps1 -PrepareExcel -ValidateOnly -ZipPath './wbexport-run1/workbook-export.zip'
    Offline check of the finalized ZIP on any OS (no Excel, no Azure, no file written).

.EXAMPLE
    # Windows with desktop Excel; no Azure sign-in needed:
    ./scripts/Export-AzureWorkbookData-v1.0.21.ps1 -PrepareExcel -ZipPath './wbexport-run1/workbook-export.zip'
    Writes ./wbexport-run1/workbook-export-origens.xlsx next to the ZIP (fails if it already exists).

.EXAMPLE
    ./scripts/Export-AzureWorkbookData-v1.0.21.ps1 -PrepareExcel -ZipPath "$env:TEMP\wbexport-run1\workbook-export.zip" -ExcelPath "$env:TEMP\wbexport-run1\origens-run1.xlsx"
    Same, with an explicit new output name in the private folder.
#>
[CmdletBinding()]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Interactive CLI tool: Write-Host is used deliberately for colored status/progress/pass-fail output to the operator running the export, never for a function''s return value.')]
param(
    [switch]$Execute,
    [switch]$SelfTest,
    [switch]$Full,
    [switch]$Zip,
    [ValidateSet('1.0.21', '1.0.20', '1.0.19', '1.0.18', '1.0.17', '1.0.16', '1.0.15', '1.0.14', '1.0.13', '1.0.12', '1.0.11', '1.0.10', '1.0.9', '1.0.8', '1.0.7', '1.0.6', '1.0.5')][string]$Release = '1.0.21',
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
    [ValidateSet('ARG', 'Logs', 'ARM', 'Metrics', 'Merge')][string[]]$Kind,
    [string]$OutputDirectory,
    [switch]$AcknowledgeCloudShellStorage,
    [switch]$PrepareExcel,
    [string]$ZipPath,
    [string]$ExcelPath,
    [switch]$ValidateOnly
)

$ErrorActionPreference = 'Stop'
$script:ExporterVersion = '1.0.21'
$script:MaxRequestsBound = $PSBoundParameters.ContainsKey('MaxRequests')

# Reviewed compact templates (file name -> approved SHA-256), including prior releases for ZIP compatibility.
$script:ReviewedTemplates = @{
    'azure-security-posture-and-exposure-workbook-v1.0.21-compact-en-us.json' = @('2e9d991b32e3313edf9a392afee67ef16c6039615c9e484f4c00852ab504cf44')
    'azure-security-posture-and-exposure-workbook-v1.0.21-compact-pt-br.json' = @('2514c56cbd7c0980d998a523abcf58847007efec8b70340df2fd1ad6723f62f1')
    'azure-security-posture-and-exposure-workbook-v1.0.20-compact-en-us.json' = @('dd44c5d6c4e3718acc40a3ff0c9aa48cb8ffc75d2ed339c107317f051d823898')
    'azure-security-posture-and-exposure-workbook-v1.0.20-compact-pt-br.json' = @('dc1238fed614ce22db1aba9952d6dfea2eaf61948f1e7e79846bbc9474cd10ae')
    'azure-security-posture-and-exposure-workbook-v1.0.19-compact-en-us.json' = @('e7f8a99bf49e296f68a45a989c31526c3cfa205780ba8a09c79cc44459bbaaee')
    'azure-security-posture-and-exposure-workbook-v1.0.19-compact-pt-br.json' = @('0a0bf118d9996cd56bed4ac253343378cd8548aa26dcc81e8df9267225d74649')
    'azure-security-posture-and-exposure-workbook-v1.0.18-compact-en-us.json' = @('d2ea892ca914ae52fbb343fef7b2f59a49aa1b37489a7257481dc31cd235419d')
    'azure-security-posture-and-exposure-workbook-v1.0.18-compact-pt-br.json' = @('486502ffd76ce07eb86c2bb7385a4e51572ed801f7be92595e7c0c21a9dc0347')
    'azure-security-posture-and-exposure-workbook-v1.0.17-compact-en-us.json' = @('749ea41be9a9bba1a4769677cc258f1cf412e8e15c14e7063e2e37f70550f887')
    'azure-security-posture-and-exposure-workbook-v1.0.17-compact-pt-br.json' = @('32d8d3f786e367d9e1d64108508711265bf1c33b294310f7082e165e6e831899')
    'azure-security-posture-and-exposure-workbook-v1.0.16-compact-en-us.json' = @('fe040fe4b2fa87cdc4ab87698e6bd3445e781a37bd9677c500a0c80f8c2c9ec4')
    'azure-security-posture-and-exposure-workbook-v1.0.16-compact-pt-br.json' = @('2e7348091dac11031809ae4bf34f18029f9c60b24d351c30a339725c9cecad48')
    'azure-security-posture-and-exposure-workbook-v1.0.15-compact-en-us.json' = @('66740afe2712b359af1e54a92dde3d73191fd6c452bebed0cfd0c32e97c7164d', 'a1e9f94ca3b5f08e4ce620797856d872e51a42703dc187c311eb453697bcf604', '6a1b5a07e5e55b31de87fc8536e3676adbfd9a0fca9eb28a40dd4ef6c6eebba5', '99b5e424e9864bd5ab44c5b706009c6e83f1966f472dab0718a8aad81e86146a', 'd4f51bbbd02d50faaefa2d21f13fed1e88c0541232fed799144d53a62e7a2016', '1ff32cdbc7a89dc68534f42a8c389050e9cd58fbf7345169753c64c27db4f51c', '0d04f5de9fbc9e34fca482a78e77d52f81389ac11cf3bc085ba07d0d81c359d6', '6543c859fc3cbcd0c0b572bfae2452550f2a247bef436cb98c108c05b505de26', 'b588cc8958bdb7cda8a1d51f097bc6133ee74c913f670d55f6f68de76a3979f7', '1b0e4478fe3792bae64f775873e117cc7c8c081d0e674b22d143f9aad565cdf0', 'e5b64a4bb934fcf9fbf05b3b14b4c6dee12c201fbf8367a4f7dd307026ab6cb5', '57587620766b90542403d8456bd7c171a49b9b62e7dac05006037f643ec99753', '1a85e769ca2cc4d0f0e315fe11c2a989fc750912a89511c5d9c19506408186c4', 'bfb1a5f84a0c735d379b9a8ca2c9ca5ceaab5d7bc30e765984134c9aebb72bee')
    'azure-security-posture-and-exposure-workbook-v1.0.15-compact-pt-br.json' = @('e1000616196c31e5f6a1f13106a81f67765fbbd39cb7ebced1194d943cb07aa5', 'ffce24151c816f507457fbcaf7eaca7adc6e83ff7a87a978c82074b6d9394ee0', 'd8c2bec9b0fe3d398d4e4f1e9d7cd44a15e67f4f7719a8001116bc9018fdf5a4', 'd183bd79014b362edfb78d4d362b6e2832451b0ff549270ce3c7eb6d75706dc8', 'a154994ab0a0b92b88b2e59a8b60a5aba46ca497a54e69ef1b0986ec310ab8b5', 'ab0e5358a4ef49da515bd91550ee41646ff99c69190a3f281a86b15506aa1e2e', 'bf63aefcf5a2f255881c4bdaa0fcd3a93912c80d6130df9247200bc5b959907f', '1ad1cfe40b9487a5bcac840fcc73799642afd1462427b552fd2c0ea14986b7c9', '03f072811d457f1d6cde98dce4149af2070fae5b4113f73ff044eb65c7ee30a2', '84ba731a8d8dad6caaa0218f0cbcb0be3581e710b25fd7caf089b36f22867605', 'f0204b874146e766538c3837487df73af3f9148b58f855a53066e02b0cbdfd65', '2d4f4fff6746ccfcf77a02f1649d7285ea4598b0ca7769d61c9e9b58c50a66f7', 'd67bba8fee0531471e04c87f9356f99bceab86accf22a51bc57a5d376f143f57', '8c21be1a7d0eef0168f8926d8ce3f284d6139c45bcf2371093d01fe08ad127cf')
    'azure-security-posture-and-exposure-workbook-v1.0.14-compact-en-us.json' = @('44e683f011388cbf7fd72303a6d711a30998f0c9116292c4058c0914a417b9a2')
    'azure-security-posture-and-exposure-workbook-v1.0.14-compact-pt-br.json' = @('4a37abfef9e6b0c4f9f82ed852a3d9c7cc83928af58620b38592a9c685db1940')
    'azure-security-posture-and-exposure-workbook-v1.0.13-compact-en-us.json' = @('50b206721922ee6995625ae2342660750c1a2e55a0ddbaedf9ce14e440f196ab')
    'azure-security-posture-and-exposure-workbook-v1.0.13-compact-pt-br.json' = @('89ee0b3ec6771d659af372c36d9b8954fee178cda50d8eeefc8f61e854237949')
    'azure-security-posture-and-exposure-workbook-v1.0.12-compact-en-us.json' = @('2438b5b8eed1c45d64c8bebd17f8dacf66a72e18ebb4349a82fd0df27efdc07b')
    'azure-security-posture-and-exposure-workbook-v1.0.12-compact-pt-br.json' = @('3a7f39c397122a9710c67cf8b8862247429fe86ad9cd6a409857f4eaf0c2b71b')
    'azure-security-posture-and-exposure-workbook-v1.0.11-compact-en-us.json' = @('dc57b15a9936e47eccf127f1f3e206dcaeb4084352e0a2fef7d4303adfc9bfba')
    'azure-security-posture-and-exposure-workbook-v1.0.11-compact-pt-br.json' = @('c3e08b93d2c95984b389a93ae36ccd205ce16bf8f19096e1f30b5d2dafe44d49')
    'azure-security-posture-and-exposure-workbook-v1.0.10-compact-en-us.json' = @('696536b648964522309c271c32fe2edd87103201279c69b770cdcba8c8421dc0')
    'azure-security-posture-and-exposure-workbook-v1.0.10-compact-pt-br.json' = @('7a9c3b83db5057668920507c61f9706d6abc48cf724519c92be732297f5ff4ba')
    'azure-security-posture-and-exposure-workbook-v1.0.9-compact-en-us.json' = @('385c376be38c6e65149fb6c556472fea75bf8ceb8d596ea8fcc6f77633650648')
    'azure-security-posture-and-exposure-workbook-v1.0.9-compact-pt-br.json' = @('f246c8020f2a273585379e798c4e068187f2c034bfc68485ab77813695863bb8')
    'azure-security-posture-and-exposure-workbook-v1.0.8-compact-en-us.json' = @('76fd23ec114a05ec3ac8e4f6246680734319bc5e243b061644be0b18401277ac')
    'azure-security-posture-and-exposure-workbook-v1.0.8-compact-pt-br.json' = @('f8f67f2cc049b63e9cde958ccd5329e4153620373b83a0dbbb6657c99eb14a06')
    'azure-security-posture-and-exposure-workbook-v1.0.7-compact-en-us.json' = @('4064c0a70c5052c6ac279d2a918d9edef14ad199637fee1c9870526ff277e5de')
    'azure-security-posture-and-exposure-workbook-v1.0.7-compact-pt-br.json' = @('6f5494c93282bcab53a5f8a66c6f756910cc4e0c0b4c7eb0b27f7d151a4f81e9')
    'azure-security-posture-and-exposure-workbook-v1.0.6-compact-en-us.json' = @('a08ddbf07f8b4d86da51f8f87024c53054fa8a84b990cbdbe8699d6ff40b2ad2')
    'azure-security-posture-and-exposure-workbook-v1.0.6-compact-pt-br.json' = @('4f03037597346ef036c1c3df494395f35c75951ac358cf7436ca39f1928148bb')
    'azure-security-posture-and-exposure-workbook-v1.0.5-compact-en-us.json' = @('f719f84337b24b8e97c5d47fa73aa87010f5a10fcd81722eaf5edefbf0460c09')
    'azure-security-posture-and-exposure-workbook-v1.0.5-compact-pt-br.json' = @('025aa85444d386d373e3f5c22fd02f53dec1cc24f38a2b265eefd5648f852433')
}
# Static inventory of the reviewed compact templates per release (asserted by -SelfTest).
$script:ExpectedInventoryByRelease = @{
    '1.0.5' = [ordered]@{ ARG = 272; Logs = 58; ARM = 25; Metrics = 3; ParamQuery = 21 }
    '1.0.6' = [ordered]@{ ARG = 272; Logs = 58; ARM = 25; Metrics = 3; ParamQuery = 21 }
    '1.0.7' = [ordered]@{ ARG = 272; Logs = 58; ARM = 25; Metrics = 3; ParamQuery = 21 }
    '1.0.8' = [ordered]@{ ARG = 272; Logs = 58; ARM = 25; Metrics = 3; ParamQuery = 21 }
    '1.0.9' = [ordered]@{ ARG = 273; Logs = 58; ARM = 26; Metrics = 3; ParamQuery = 21 }
    '1.0.10' = [ordered]@{ ARG = 273; Logs = 58; ARM = 26; Metrics = 3; ParamQuery = 23 }
    '1.0.11' = [ordered]@{ ARG = 275; Logs = 58; ARM = 29; Metrics = 3; ParamQuery = 25; Merge = 1 }
    '1.0.12' = [ordered]@{ ARG = 275; Logs = 58; ARM = 29; Metrics = 3; ParamQuery = 25; Merge = 1 }
    '1.0.13' = [ordered]@{ ARG = 276; Logs = 58; ARM = 30; Metrics = 3; ParamQuery = 25; Merge = 2 }
    '1.0.14' = [ordered]@{ ARG = 276; Logs = 58; ARM = 30; Metrics = 3; ParamQuery = 25; Merge = 2 }
    '1.0.15' = [ordered]@{ ARG = 276; Logs = 58; ARM = 30; Metrics = 3; ParamQuery = 25; Merge = 2 }
    '1.0.16' = [ordered]@{ ARG = 288; Logs = 58; ARM = 31; Metrics = 3; ParamQuery = 25; Merge = 2 }
    '1.0.17' = [ordered]@{ ARG = 288; Logs = 58; ARM = 31; Metrics = 3; ParamQuery = 25; Merge = 2 }
    '1.0.18' = [ordered]@{ ARG = 288; Logs = 58; ARM = 31; Metrics = 3; ParamQuery = 25; Merge = 2 }
    '1.0.19' = [ordered]@{ ARG = 288; Logs = 58; ARM = 31; Metrics = 3; ParamQuery = 25; Merge = 2 }
    '1.0.20' = [ordered]@{ ARG = 288; Logs = 58; ARM = 31; Metrics = 3; ParamQuery = 25; Merge = 2 }
    '1.0.21' = [ordered]@{ ARG = 288; Logs = 58; ARM = 31; Metrics = 3; ParamQuery = 25; Merge = 2 }
}
$script:ExpectedInventory = $script:ExpectedInventoryByRelease['1.0.21']
# Per-SHA inventory overrides for reviewed templates whose inventory differs from their release (none in this release).
$script:ExpectedInventoryBySha = @{}
# Informational only (written to manifest.json as exporterRevision; nothing reads it back): the released build of
# this exporter version. Candidate builds carried r-labels.
$script:ExporterRevision = '1.0.21-evidence-r1'
# Retry and pacing policy. Microsoft documents Query API throttling by QPU quotas per tenant and the
# x-ms-ratelimit-microsoft.costmanagement-qpu-* headers (cost-management-billing/costs/manage-automation), but no
# per-call spacing: CostScopeSpacingSeconds (used when no remaining-quota header is returned), CostAnySpacingSeconds
# and CostResetSeconds are exporter heuristics, not Microsoft values.
$script:RetryPolicy = @{ MaxRetries = 3; MaxWaitSeconds = 120; RunWaitBudgetSeconds = 900; TransportRetries = 1; TransportBackoffSeconds = 5
    CostScopeSpacingSeconds = 20; CostAnySpacingSeconds = 3; CostResetSeconds = 60
    LogsMaxRequests = 200; LogsWindowSeconds = 30; ActivityLogMaxRequests = 50; ActivityLogWindowSeconds = 30 }
$script:WaitScaleMs = 1000
# Fixed change-history window (hidden ARG parameters of the reviewed templates).
$script:WindowStartParam = 'HistInicio'
$script:WindowEndParam = 'HistFim'
# Units listed but never requested (state skipped-portal-only): none since exporter 1.0.11. The inherited-assignment
# grid (priv_herdadas) is exported; its path parameter Sel_privsub is shared with priv/priv_tot ("*" = all), so it
# is not registered as an ARM-ID selection.
$script:PortalOnlyUnits = @{}
$script:NonArmIdPathUnits = @('priv_herdadas', 'herd_nomes')
# Role-name lookup (v1.0.10): RolesEmUso lists the role definition GUIDs in use (ARG, selected subscriptions);
# NomesPapeis is an ARM-endpoint parameter that, in the portal, reads role definitions with Resource Graph at tenant
# scope. The exporter replaces that request with Role Definitions - List on each allowlisted subscription.
$script:RoleUsedParam = 'RolesEmUso'
$script:RoleNameParam = 'NomesPapeis'
$script:RoleDefUnits = @{ NomesPapeis = 'names'; PermDados = 'perm'; idv_nomes = 'table' }
$script:RoleTablePrefixParam = 'SubDoPrincipal'
$script:RoleTablePrefix = @{ idv_nomes = 'SubDoPrincipal' }
$script:PrivilegedRoleGuids = @('8e3af657-a8ff-443c-a75c-2fe8c4bcb635', 'b24988ac-6180-42a0-ab88-20f7382dd24c', '18d7d88d-d35e-4fb5-a5c3-7773c20a72d9', 'f58310d9-a9f6-439a-9e8d-f62e7b41a168', 'a8889054-8d42-49c9-bc1c-52486c10e7cd')
# Final states listed in rerun-incompletos.txt (not blocked-scope-widening, not not-applicable-*).
$script:RerunStates = @('error-throttled', 'error-service', 'error-timeout', 'partial')
# Logs partial whose only cause is union isfuzzy skipping tables the workspace does not have (not a truncation; a
# re-run cannot change it, so rerun-incompletos.txt leaves it out).
$script:LogsMissingTablesPrefix = 'Logs partial result: union isfuzzy skipped tables not found or not accessible in this workspace: '
# Logs queries that can reach other workspaces, apps or clusters are blocked (blocked-cross-scope); -SelfTest scans the
# reviewed templates with the same expression so display text cannot trip it.
$script:CrossScopeRx = '(?i)\b(workspace|app|adx|arg|cluster|externaldata|external_table)\s*\('
# CSV formula neutralization: leading characters a spreadsheet can evaluate (OWASP CSV injection: = + - @ TAB CR,
# plus the full-width forms) and the apostrophe itself, so the one-apostrophe prefix stays reversible.
$script:CsvRiskyLead = [char[]]@([char]'=', [char]'+', [char]'-', [char]'@', [char]9, [char]13, [char]"'", [char]0xFF1D, [char]0xFF0B, [char]0xFF0D, [char]0xFF20)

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
    LockSubscriptionValidated = 'subscription'; SubDoPrincipal = 'subscription'
    Workspace = 'microsoft.operationalinsights/workspaces'
}

#region ---------- generic helpers ----------
function New-WbList {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Returns a new in-memory List[object] only -- no external state is changed.')]
    param()
    return , ([System.Collections.Generic.List[object]]::new())
}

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

function ConvertTo-WbCsvCell([string]$Value, $Counter) {
    # One leading apostrophe makes a spreadsheet keep the text; JSON output keeps the raw value.
    if ([string]::IsNullOrEmpty($Value)) { return $Value }
    if ([System.Array]::IndexOf($script:CsvRiskyLead, $Value[0]) -ge 0) { $Counter.n++; return "'" + $Value }
    return $Value
}

function ConvertTo-WbCompactJson([string]$Text) {
    # Validate and compact without re-typing values (ISO dates stay byte-identical strings).
    $doc = [System.Text.Json.JsonDocument]::Parse($Text)
    $ms = [System.IO.MemoryStream]::new()
    try {
        $wr = [System.Text.Json.Utf8JsonWriter]::new($ms, [System.Text.Json.JsonWriterOptions]::new())
        try { $doc.WriteTo($wr); $wr.Flush() } finally { $wr.Dispose() }
        return [System.Text.Encoding]::UTF8.GetString($ms.ToArray())
    }
    finally { $ms.Dispose(); $doc.Dispose() }
}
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

function Get-WbChild($Node) {
    $out = New-WbList
    if ($Node -is [System.Collections.IDictionary]) { foreach ($v in $Node.Values) { $out.Add($v) } }
    elseif ($Node -is [System.Collections.IList] -and $Node -isnot [string]) { foreach ($v in $Node) { $out.Add($v) } }
    return , $out
}

function Add-WbDescendant($Node, $Acc) {
    $Acc.Add($Node)
    foreach ($c in (Get-WbChild -Node $Node)) {
        if ($c -is [System.Collections.IDictionary] -or ($c -is [System.Collections.IList] -and $c -isnot [string])) { Add-WbDescendant -Node $c -Acc $Acc }
    }
}

function Invoke-WbJsonPath($Root, [string]$Path) {
    $steps = Split-WbJsonPath -Path $Path
    $nodes = New-WbList
    $nodes.Add($Root)
    foreach ($s in $steps) {
        $next = New-WbList
        foreach ($n in $nodes) {
            switch ($s.T) {
                'name' { if ($n -is [System.Collections.IDictionary] -and $n.Contains($s.V)) { $next.Add($n[$s.V]) } }
                'wild' { foreach ($c in (Get-WbChild -Node $n)) { $next.Add($c) } }
                'index' { if ($n -is [System.Collections.IList] -and $n -isnot [string] -and $s.V -lt $n.Count) { $next.Add($n[$s.V]) } }
                'desc' { Add-WbDescendant -Node $n -Acc $next }
                'has' {
                    foreach ($c in (Get-WbChild -Node $n)) {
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
    $tablePath = [string](Get-WbKey -Dict $Settings -Key 'tablePath')
    $cols = @(Get-WbKey -Dict $Settings -Key 'columns')
    $items = Invoke-WbJsonPath -Root $Root -Path $tablePath
    foreach ($r in $items) {
        $row = [ordered]@{}
        if ($cols.Count -eq 0 -or $null -eq $cols[0]) {
            if ($r -is [System.Collections.IDictionary]) { foreach ($k in $r.Keys) { $row[[string]$k] = $r[$k] } } else { $row['value'] = $r }
        }
        else {
            foreach ($c in $cols) {
                $vals = Invoke-WbJsonPath -Root $r -Path ([string]$c['path'])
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
    $reviewed = $script:ReviewedTemplates.ContainsKey($name) -and (@($script:ReviewedTemplates[$name]) -ccontains $sha)
    $canonical = $script:ReviewedTemplates.Keys | Where-Object { (@($script:ReviewedTemplates[$_]) -ccontains $sha) } | Sort-Object | Select-Object -First 1
    $anyReviewed = [bool]$canonical
    if ($anyReviewed -and -not $reviewed) { $name = $canonical + ' (renamed copy)' }
    $json = ConvertFrom-Json -InputObject ([System.Text.Encoding]::UTF8.GetString($bytes).TrimStart([char]0xFEFF)) -AsHashtable -Depth 200
    $identity = if ($anyReviewed -and $canonical -match '-workbook-v([0-9]+\.[0-9]+\.[0-9]+)-compact-(en-us|pt-br)\.json$') { @{ Release = $Matches[1]; Language = $Matches[2] } }
    if ($identity -and $script:ExpectedInventoryByRelease.ContainsKey($identity.Release)) { $script:ExpectedInventory = $script:ExpectedInventoryByRelease[$identity.Release] }
    if ($script:ExpectedInventoryBySha.ContainsKey($sha)) { $script:ExpectedInventory = $script:ExpectedInventoryBySha[$sha] }
    return @{ Path = $full; Name = $name; Sha256 = $sha; Reviewed = $anyReviewed; Json = $json; Identity = $identity }
}

function Get-WbTokenName([string]$Text, $Known) {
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

function Add-WbExport($Model, [string]$Param, [string]$Source, [string]$Field, $Default) {
    # Several grids can export the same parameter (for example the previous-month cost twins, shown one at a
    # time). The first definition stays canonical; later grids with the same field are alternative row sources.
    if ($Model.Exports.Contains($Param)) {
        $ex = $Model.Exports[$Param]
        if ($ex.Field -ceq $Field) { $ex.Sources.Add($Source) } else { $ex.Conflicts.Add($Source) }
        return
    }
    $src = New-WbList; $src.Add($Source)
    $Model.Exports[$Param] = @{ Name = $Param; Source = $Source; Sources = $src; Conflicts = (New-WbList); Field = $Field; Default = $Default; Class = 'export' }
}

function Add-WbNode {
    param($Items, $Conds, [string[]]$Path, [bool]$Explicit, $Model)
    foreach ($it in $Items) {
        $Model.Seq++
        $all = New-WbList
        foreach ($c in $Conds) { $all.Add($c) }
        $cv = Get-WbKey -Dict $it -Key 'conditionalVisibility'
        if ($cv) { $all.Add($cv) }
        $cvs = Get-WbKey -Dict $it -Key 'conditionalVisibilities'
        if ($cvs) { foreach ($c in $cvs) { $all.Add($c) } }
        $type = [int](Get-WbKey -Dict $it -Key 'type')
        $content = Get-WbKey -Dict $it -Key 'content'
        $name = [string](Get-WbKey -Dict $it -Key 'name')
        $node = @{ Seq = $Model.Seq; Name = $name; Type = $type; Item = $it; Content = $content; Conds = $all; Path = ($Path -join ' > '); Explicit = $Explicit; Kind = $null; Title = [string](Get-WbKey -Dict $content -Key 'title') }
        switch ($type) {
            9 {
                $node.Kind = 'ParamItem'
                $node.Params = New-WbList
                foreach ($p in @(Get-WbKey -Dict $content -Key 'parameters')) {
                    if ($null -eq $p) { continue }
                    $pd = @{ Name = [string]$p['name']; Type = [int]$p['type']; Def = $p; ItemName = $name; Seq = $Model.Seq; Conds = $all; Explicit = $Explicit
                        HasQuery = -not [string]::IsNullOrEmpty([string](Get-WbKey -Dict $p -Key 'query')); Class = $null; Label = [string](Get-WbKey -Dict $p -Key 'label') }
                    $node.Params.Add($pd)
                    $Model.Params[$pd.Name] = $pd
                }
            }
            3 {
                $qt = Get-WbKey -Dict $content -Key 'queryType'
                $node.Kind = switch ($qt) { 0 { 'Logs' } 1 { 'ARG' } 12 { 'ARM' } 7 { 'Merge' } default { 'Unsupported' } }
                $efn = Get-WbKey -Dict $content -Key 'exportFieldName'
                $epn = Get-WbKey -Dict $content -Key 'exportParameterName'
                if ($efn -and $epn) { Add-WbExport -Model $Model -Param ([string]$epn) -Source $name -Field ([string]$efn) -Default (Get-WbKey -Dict $content -Key 'exportDefaultValue') }
                foreach ($ep in @(Get-WbKey -Dict $content -Key 'exportedParameters')) {
                    if ($null -eq $ep) { continue }
                    Add-WbExport -Model $Model -Param ([string]$ep['parameterName']) -Source $name -Field ([string]$ep['fieldName']) -Default (Get-WbKey -Dict $ep -Key 'defaultValue')
                }
            }
            10 { $node.Kind = 'Metrics' }
            11 {
                $node.Kind = 'Links'
                $links = @(Get-WbKey -Dict $content -Key 'links' | Where-Object { $null -ne $_ -and [string]$_['linkTarget'] -eq 'parameter' -and -not [string]::IsNullOrEmpty([string]$_['cellValue']) })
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
            $isExplicit = $Explicit -or ([string](Get-WbKey -Dict $content -Key 'loadType') -eq 'explicit')
            Add-WbNode -Items @(Get-WbKey -Dict $content -Key 'items') -Conds $all -Path (@($Path) + $name) -Explicit $isExplicit -Model $Model
        }
    }
}

function Get-WbUnitText($Node) {
    if ($Node.Kind -eq 'Metrics') { return (ConvertTo-Json -InputObject @(Get-WbKey -Dict $Node.Content -Key 'resourceIds') -Compress) }
    return [string](Get-WbKey -Dict $Node.Content -Key 'query')
}

function Get-WbModel($Template) {
    $model = @{ Seq = 0; Nodes = (New-WbList); Params = [ordered]@{}; Exports = [ordered]@{}; Units = (New-WbList); Known = $null; SelectionDriven = $null; ArmIdParams = $null; Counts = [ordered]@{} }
    Add-WbNode -Items @($Template.Json['items']) -Conds @() -Path @() -Explicit $false -Model $model
    $known = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($k in $model.Params.Keys) { [void]$known.Add($k) }
    foreach ($k in $model.Exports.Keys) { [void]$known.Add($k) }
    $model.Known = $known
    foreach ($pd in $model.Params.Values) {
        $def = $pd.Def
        $dv = Get-WbKey -Dict $def -Key 'value'
        $pd.Class = if ($script:ScopeParams -contains $pd.Name) { 'scope' }
        elseif ($pd.Name -eq $script:EvidenceParam) { 'evidence-source' }
        elseif ($script:UiParams -contains $pd.Name -or $pd.Name -like 'Secao*') { 'ui' }
        elseif ($pd.Type -eq 10) { 'toggle' }
        elseif ($pd.HasQuery -and $pd.Type -eq 1) { 'derived' }
        elseif ($pd.HasQuery -and ($pd.Type -eq 2 -or $pd.Type -eq 5)) { if (@($dv) -contains 'value::all') { 'all' } else { 'selection' } }
        elseif ($pd.Type -eq 4) { 'timerange' }
        elseif ($pd.Type -eq 2) { 'dropdown' }
        else { 'text' }
        $pd.QueryTokens = if ($pd.HasQuery) { (Get-WbTokenName -Text ([string]$def['query']) -Known $known).Names } else { @() }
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
        if ($n.Kind -in @('ARG', 'Logs', 'ARM', 'Metrics', 'Merge', 'Unsupported')) {
            $id++
            $tok = Get-WbTokenName -Text (Get-WbUnitText -Node $n) -Known $known
            $u = @{ Id = ('U{0:D3}' -f $id); Node = $n; Kind = $n.Kind; Name = $n.Name; Tokens = $tok.Names; Formatted = $tok.Formatted; IsParam = $false; Param = $null }
            $n.Unit = $u
            $model.Units.Add($u)
            if ($n.Kind -eq 'ARM' -and -not $script:PortalOnlyUnits.ContainsKey($n.Name) -and $script:NonArmIdPathUnits -notcontains $n.Name) {
            try { $a = [string]$n.Content['query'] | ConvertFrom-Json -AsHashtable -Depth 50; if ([string]$a['path'] -match '^\{([A-Za-z0-9_]+)\}') { [void]$armIds.Add($Matches[1]) } } catch { $null = $_ }
            }
            if ($n.Kind -eq 'Metrics') { foreach ($r in @(Get-WbKey -Dict $n.Content -Key 'resourceIds')) { if ([string]$r -match '^\{([A-Za-z0-9_]+)\}$') { [void]$armIds.Add($Matches[1]) } } }
        }
        elseif ($n.Kind -eq 'ParamItem') {
            foreach ($pd in $n.Params) {
                if ($pd.HasQuery) {
                    $id++
                    $tok = Get-WbTokenName -Text ([string]$pd.Def['query']) -Known $known
                    $u = @{ Id = ('U{0:D3}' -f $id); Node = $n; Kind = 'ParamQuery'; Name = $pd.Name; Tokens = $tok.Names; Formatted = $tok.Formatted; IsParam = $true; Param = $pd }
                    $pd.Unit = $u
                    $model.Units.Add($u)
                }
            }
        }
    }
    $model.ArmIdParams = $armIds
    foreach ($u in @($model.Units | Where-Object { $_.Kind -eq 'Merge' })) {
        try { $mq = [string]$u.Node.Content['query'] | ConvertFrom-Json -AsHashtable -Depth 20 } catch { continue }
        foreach ($k in 'leftTable', 'rightTable') {
            $su = $model.Units | Where-Object { -not $_.IsParam -and $_.Name -ceq [string]@($mq['merges'])[0][$k] } | Select-Object -First 1
            if ($su) { $u.Tokens = @(@($u.Tokens) + @($su.Tokens) | Select-Object -Unique); $u.Formatted = @(@($u.Formatted) + @($su.Formatted) | Select-Object -Unique) }
        }
    }
    foreach ($k in @('ARG', 'Logs', 'ARM', 'Metrics', 'ParamQuery', 'Merge', 'Unsupported')) { $model.Counts[$k] = @($model.Units | Where-Object { $_.Kind -eq $k }).Count }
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
        $pd = Get-WbParamDef -Model $Model -Name $n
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
        $s = ConvertTo-WbScalarString -Value $v
        if ($s.Length -gt 1024) { return 'value too long' }
        if ($s -match $script:UnsafeValueRx) { return 'value contains quote, backslash, brace, backtick or newline' }
        if ($Model.ArmIdParams.Contains($Name)) {
            $r = Test-WbArmIdInScope -Id $s -ExpectedType ($script:ExpectedIdType[$Name])
            if ($r) { return $r }
        }
    }
    return $null
}

function Get-WbJsonDataValue($Pd) {
    $jd = Get-WbKey -Dict $Pd.Def -Key 'jsonData'
    if (-not $jd) { return @() }
    try { return @((ConvertFrom-Json -InputObject ([string]$jd) -AsHashtable) | ForEach-Object { [string]$_['value'] }) } catch { return @() }
}

function Test-WbOverride($Model, [string]$Name, $Value) {
    $pd = Get-WbParamDef -Model $Model -Name $Name
    if (-not $pd) { return "unknown parameter '$Name'" }
    switch ($pd.Class) {
        'scope' { return "scope parameter '$Name' must be set with -ManagementGroupId/-SubscriptionId/-WorkspaceResourceId" }
        'ui' { return "'$Name' is a UI selector (tabs/sections); all panels are exported regardless" }
        'toggle' { return "'$Name' is an on-demand toggle; use -IncludeOnDemand" }
        'derived' { return "'$Name' is computed by a template query and cannot be overridden" }
        'all' { return "'$Name' defaults to all values in scope and cannot be narrowed here" }
        'evidence-source' {
            if ($Value -isnot [string] -or (Get-WbJsonDataValue -Pd $pd) -cnotcontains $Value) { return "$Name must be one of: $((Get-WbJsonDataValue -Pd $pd) -join ', ')" }
            return $null
        }
        'dropdown' { $ok = Get-WbJsonDataValue -Pd $pd; if ($ok -notcontains [string]$Value) { return "'$Value' is not an allowed value for $Name ($($ok -join ', '))" }; return $null }
        'timerange' {
            $allowed = @(Get-WbKey -Dict (Get-WbKey -Dict $pd.Def -Key 'typeSettings') -Key 'selectableValues' | ForEach-Object { [long]$_['durationMs'] })
            if ($allowed -notcontains [long]$Value) { return "$Name must be one of (ms): $($allowed -join ', ')" }
            return $null
        }
        'text' {
            $dv = Get-WbKey -Dict $pd.Def -Key 'value'
            if (-not [string]::IsNullOrEmpty([string]$dv)) { return "'$Name' is static template text" }
            if ([string]$Value -match $script:UnsafeValueRx -or ([string]$Value).Length -gt 512) { return "unsafe value for $Name" }
            return $null
        }
        default { return (Test-WbSelectionValue -Model $Model -Name $Name -Value $Value) }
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
        $r = Test-WbArmPathScope -Path $path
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
    try { if ($t.ExpiresOn) { $exp = $t.ExpiresOn.UtcDateTime } } catch { $null = $_ }
    $script:TokenCache[$Resource] = @{ Token = $tok; Expires = $exp }
    return $tok
}

# Retry and pacing. Requests are sequential. Waits honour the service headers; every wait is
# capped and the run has a retry-wait budget, so a throttled run ends as error-throttled instead of hanging.
function Get-WbNow { return [datetime]::UtcNow.AddSeconds($script:ClockOffset) }

function Get-WbHeader($Headers, [string]$Name) {
    if ($null -eq $Headers) { return $null }
    foreach ($k in @($Headers.Keys)) {
        if ([string]$k -ieq $Name) { $v = @($Headers[$k]) | Select-Object -First 1; if ($null -ne $v) { return [string]$v } }
    }
    return $null
}

function ConvertTo-WbSecond([string]$Value) {
    # Seconds (Retry-After, Cost Management *-retry-after) or hh:mm:ss (Resource Graph x-ms-user-quota-resets-after).
    if ([string]::IsNullOrWhiteSpace($Value)) { return $null }
    $v = $Value.Trim(); $d = 0.0
    if ([double]::TryParse($v, [System.Globalization.NumberStyles]::Float, [cultureinfo]::InvariantCulture, [ref]$d)) { return [math]::Max(0.0, $d) }
    $ts = [timespan]::Zero
    if ($v -match '^\d+:\d{2}:\d{2}(\.\d+)?$' -and [timespan]::TryParse($v, [cultureinfo]::InvariantCulture, [ref]$ts)) { return [math]::Max(0.0, $ts.TotalSeconds) }
    $dt = [datetimeoffset]::MinValue
    if ([datetimeoffset]::TryParse($v, [cultureinfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::AssumeUniversal, [ref]$dt)) { return [math]::Max(0.0, ($dt.UtcDateTime - [datetime]::UtcNow).TotalSeconds) }
    return $null
}

function Get-WbThrottleSource([string]$Target) {
    switch ($Target) { 'arg' { return 'arg' } 'cost' { return 'cost' } 'cost-mg' { return 'cost' } 'logs' { return 'logs' } default { return 'arm' } }
}

function Get-WbRetryAfter([string]$Source, $Headers) {
    # Largest wait the service asked for (seconds), or $null when no applicable header is present.
    $vals = New-WbList
    $ra = ConvertTo-WbSecond -Value (Get-WbHeader -Headers $Headers -Name 'Retry-After'); if ($null -ne $ra) { $vals.Add($ra) }
    if ($null -ne $Headers) {
        foreach ($k in @($Headers.Keys)) {
            $name = ([string]$k).ToLowerInvariant()
            $hit = ($Source -eq 'cost' -and $name -match '^x-ms-ratelimit-microsoft\.(costmanagement|consumption)-(.+-)?retry-after$') -or ($Source -eq 'arg' -and $name -eq 'x-ms-user-quota-resets-after')
            if ($hit) { $s = ConvertTo-WbSecond -Value (Get-WbHeader -Headers $Headers -Name $name); if ($null -ne $s) { $vals.Add($s) } }
        }
    }
    if ($vals.Count -eq 0) { return $null }
    return [double](($vals | Measure-Object -Maximum).Maximum)
}

function Get-WbCostScope([string]$Uri) { return (([uri]$Uri).AbsolutePath.ToLowerInvariant() -replace '/providers/microsoft\.costmanagement/query$', '') }

function Update-WbQuota {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Updates in-process rate-limit bookkeeping ($script:ArgQuota / $script:CostQuota) only -- no external resource is changed.')]
    param([string]$Source, [string]$Uri, $Headers)
    $now = Get-WbNow
    if ($Source -eq 'arg') {
        $n = 0
        $left = Get-WbHeader -Headers $Headers -Name 'x-ms-user-quota-remaining'
        if ($null -ne $left -and [int]::TryParse($left, [ref]$n)) {
            $reset = ConvertTo-WbSecond -Value (Get-WbHeader -Headers $Headers -Name 'x-ms-user-quota-resets-after')
            $script:ArgQuota = @{ Remaining = $n; ResetUtc = $now.AddSeconds($(if ($null -ne $reset) { $reset } else { 5 })) }
        }
        return
    }
    if ($Source -ne 'cost') { return }
    $min = $null
    if ($null -ne $Headers) {
        foreach ($k in @($Headers.Keys)) {
            $name = ([string]$k).ToLowerInvariant()
            if ($name -match '^x-ms-ratelimit-remaining-microsoft\.(costmanagement|consumption)-' -or $name -match '^x-ms-ratelimit-microsoft\.(costmanagement|consumption)-.+-remaining$') {
                # Values are reported like "DefaultQuota:3"; the trailing integer is the remaining count.
                if ([string](Get-WbHeader -Headers $Headers -Name $name) -match '(\d+)\s*$') { $n = [int]$Matches[1]; if ($null -eq $min -or $n -lt $min) { $min = $n } }
            }
        }
    }
    $ra = Get-WbRetryAfter -Source 'cost' -Headers $Headers
    $script:CostLastAny = $now
    $script:CostQuota[(Get-WbCostScope -Uri $Uri)] = @{ Last = $now; Remaining = $min; ResetUtc = $now.AddSeconds($(if ($null -ne $ra) { $ra } else { $script:RetryPolicy.CostResetSeconds })) }
}

function Start-WbWait {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Internal rate-limit pacing helper around Start-Sleep; not a public tool where skipping the wait under -WhatIf would be meaningful.')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Source is consistently passed by all 4 call sites (arg/cost/retry context) but not yet read in the body -- kept on the signature for future diagnostics rather than dropped.')]
    param([double]$Seconds, [string]$Kind, [string]$Source)
    # Kind 'retry' (after a throttling or transport response) or 'pace' (before a request). Returns the seconds waited.
    $s = [math]::Round([math]::Min([double]$script:RetryPolicy.MaxWaitSeconds, [math]::Max(0.0, $Seconds)), 3)
    if ($s -le 0) { return 0.0 }
    $ms = [int][math]::Ceiling($s * $script:WaitScaleMs)
    Start-Sleep -Milliseconds $ms
    $script:ClockOffset += $s - ($ms / 1000.0)
    if ($Kind -eq 'pace') {
        $script:PaceWaitSpent += $s
        $e = $script:ActiveUnit
        if ($e) { $e['paceWaitSeconds'] = [math]::Round([double]$e['paceWaitSeconds'] + $s, 3) }
    }
    return $s
}

function Request-WbRetry([double]$Seconds, [string]$Source) {
    # One retry wait within the run budget; $false means stop retrying and return the response as is.
    $s = [math]::Min([double]$script:RetryPolicy.MaxWaitSeconds, [math]::Max(0.0, $Seconds))
    $e = $script:ActiveUnit
    if ($script:RetryWaitSpent + $s -gt $script:RetryPolicy.RunWaitBudgetSeconds) {
        if ($e) { $e['notes'] = @($e['notes']) + "retry not attempted: run retry-wait budget of $($script:RetryPolicy.RunWaitBudgetSeconds) s exhausted" }
        return $false
    }
    $w = Start-WbWait -Seconds $s -Kind 'retry' -Source $Source
    $script:RetryWaitSpent += $w
    if ($e) {
        $e['retries'] = 1 + [int]$e['retries']
        $e['retryWaitSeconds'] = [math]::Round([double]$e['retryWaitSeconds'] + $w, 3)
        $prev = [string]$e['throttleSource']
        if (-not $prev) { $e['throttleSource'] = $Source } elseif (@($prev -split ',') -notcontains $Source) { $e['throttleSource'] = $prev + ',' + $Source }
    }
    return $true
}

function Wait-WbWindowSlot([string]$Key, [int]$Max, [double]$WindowSeconds, [string]$Source) {
    $q = $script:RecentCalls[$Key]
    if ($null -eq $q) { $q = [System.Collections.Generic.Queue[datetime]]::new(); $script:RecentCalls[$Key] = $q }
    $now = Get-WbNow
    while ($q.Count -gt 0 -and ($now - $q.Peek()).TotalSeconds -ge $WindowSeconds) { [void]$q.Dequeue() }
    if ($q.Count -ge $Max) {
        [void](Start-WbWait -Seconds ($WindowSeconds - ($now - $q.Peek()).TotalSeconds) -Kind 'pace' -Source $Source)
        $now = Get-WbNow
        while ($q.Count -gt 0 -and ($now - $q.Peek()).TotalSeconds -ge $WindowSeconds) { [void]$q.Dequeue() }
    }
    $q.Enqueue((Get-WbNow))
}

function Invoke-WbPacing([string]$Source, [string]$Uri) {
    $now = Get-WbNow
    if ($Source -eq 'arg') {
        if ($script:ArgQuota -and $script:ArgQuota.Remaining -le 0) {
            $wait = ($script:ArgQuota.ResetUtc - $now).TotalSeconds
            $script:ArgQuota = $null
            if ($wait -gt 0) { [void](Start-WbWait -Seconds $wait -Kind 'pace' -Source 'arg') }
        }
    }
    elseif ($Source -eq 'cost') {
        $until = $null
        if ($script:CostLastAny) { $until = $script:CostLastAny.AddSeconds($script:RetryPolicy.CostAnySpacingSeconds) }
        $q = $script:CostQuota[(Get-WbCostScope -Uri $Uri)]
        if ($q) {
            $scopeUntil = $null
            if ($null -eq $q.Remaining) { $scopeUntil = $q.Last.AddSeconds($script:RetryPolicy.CostScopeSpacingSeconds) }
            elseif ($q.Remaining -le 0) { $scopeUntil = $q.ResetUtc }
            if ($null -ne $scopeUntil -and ($null -eq $until -or $scopeUntil -gt $until)) { $until = $scopeUntil }
        }
        if ($null -ne $until -and $until -gt $now) { [void](Start-WbWait -Seconds (($until - $now).TotalSeconds) -Kind 'pace' -Source 'cost') }
    }
    elseif ($Source -eq 'logs') { Wait-WbWindowSlot -Key 'logs' -Max $script:RetryPolicy.LogsMaxRequests -WindowSeconds $script:RetryPolicy.LogsWindowSeconds -Source 'logs' }
    if ($Source -eq 'arm' -and ([uri]$Uri).AbsolutePath -match '(?i)/providers/Microsoft\.Insights/eventtypes/management/values$') {
        Wait-WbWindowSlot -Key 'activitylog' -Max $script:RetryPolicy.ActivityLogMaxRequests -WindowSeconds $script:RetryPolicy.ActivityLogWindowSeconds -Source 'arm'
    }
}

function Invoke-WbTransport([string]$Method, [string]$Uri, [string]$Body, [string]$Resource) {
    if ($script:MockTransport) {
        $m = & $script:MockTransport $Method $Uri $Body
        $hdr = Get-WbKey -Dict $m -Key 'Headers'
        return @{ Status = [int]$m['Status']; Content = [string]$m['Content']; Headers = $(if ($null -ne $hdr) { $hdr } else { @{} }) }
    }
    $headers = @{ Authorization = 'Bearer ' + (Get-WbToken -Resource $Resource) }
    $p = @{ Method = $Method; Uri = $Uri; Headers = $headers; MaximumRedirection = 0; SkipHttpErrorCheck = $true; TimeoutSec = $script:Cfg.TimeoutSec; ErrorAction = 'Stop' }
    if ($Method -eq 'POST') { $p.Body = [System.Text.Encoding]::UTF8.GetBytes($Body); $p.ContentType = 'application/json; charset=utf-8' }
    try { $resp = Invoke-WebRequest @p }
    catch [System.Management.Automation.PipelineStoppedException] { throw }
    catch {
        $msg = $_.Exception.Message
        if ($msg -match 'redirect') { return @{ Status = 399; Content = '{"error":{"code":"RedirectRefused"}}'; Headers = @{} } }
        if ($msg -match 'time(d)? ?out|canceled') { return @{ Status = 408; Content = '{"error":{"code":"ClientTimeout"}}'; Headers = @{} } }
        return @{ Status = 599; Content = (ConvertTo-Json @{ error = @{ code = 'TransportError'; message = $msg } } -Compress); Headers = @{} }
    }
    $status = [int]$resp.StatusCode
    $content = $resp.Content
    if ($content -is [byte[]]) { $content = [System.Text.Encoding]::UTF8.GetString($content) }
    if ($status -ge 300 -and $status -lt 400) { return @{ Status = 399; Content = '{"error":{"code":"RedirectRefused"}}'; Headers = @{} } }
    return @{ Status = $status; Content = [string]$content; Headers = $resp.Headers }
}

function Invoke-WbHttp([string]$Method, [string]$Uri, [string]$Body) {
    $target = Assert-WbRequestAllowed -Method $Method -Uri $Uri -Body $Body
    if ($script:RequestCount -ge $script:Cfg.MaxRequests) { throw 'WB-BUDGET request budget exhausted' }
    $script:RequestCount++
    $request = [ordered]@{ n = $script:RequestCount; method = $Method; target = $target; host = ([uri]$Uri).Host; path = ([uri]$Uri).AbsolutePath }
    $script:RequestLog.Add($request)
    if ($script:Cfg.Zip) {
        if ($script:ActiveUnit) { $request.unit = $script:ActiveUnit.id; $request.variant = $script:ActiveUnit.variant }
        Add-WbJournal -Name 'requests' -Record $request
    }
    $source = Get-WbThrottleSource -Target $target
    $resource = if (([uri]$Uri).Host -eq $script:LaHost) { 'https://api.loganalytics.io' } else { 'https://management.azure.com/' }
    $retries = 0; $transportRetries = 0
    while ($true) {
        Invoke-WbPacing -Source $source -Uri $Uri
        $resp = Invoke-WbTransport -Method $Method -Uri $Uri -Body $Body -Resource $resource
        Update-WbQuota -Source $source -Uri $Uri -Headers $resp.Headers
        $status = $resp.Status
        if ($status -eq 599 -and $transportRetries -lt $script:RetryPolicy.TransportRetries) {
            $transportRetries++
            if (Request-WbRetry -Seconds $script:RetryPolicy.TransportBackoffSeconds -Source 'transport') { continue }
        }
        elseif (($status -eq 429 -or $status -eq 503) -and $retries -lt $script:RetryPolicy.MaxRetries) {
            # 400/401/403/404 never reach this branch: only throttling and service-unavailable are retried.
            $retries++
            $ra = Get-WbRetryAfter -Source $source -Headers $resp.Headers
            $wait = if ($null -ne $ra) { $ra } else { 5 * [math]::Pow(2, $retries - 1) }
            $wait += Get-Random -Minimum 0.0 -Maximum $(if ($source -eq 'cost') { 2.0 } else { 1.0 })
            if (Request-WbRetry -Seconds $wait -Source $source) { continue }
        }
        return @{ Status = $status; Content = $resp.Content; Headers = $resp.Headers }
    }
}

function Get-WbErrorState([int]$Status, [string]$Content) {
    $code = ''; $msg = ''
    try { $e = (ConvertFrom-Json -InputObject $Content -AsHashtable)['error']; $code = [string]$e['code']; $msg = [string]$e['message'] } catch { $null = $_ }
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

# Log Analytics error details. Logs query API "Common API errors" (learn.microsoft.com/azure/azure-monitor/logs/api/timeouts):
# a 400 BadArgumentError carries an innererror (nested in practice: SemanticError > SEM0100); a 200 can carry
# error.code PartialError with details[*].innererror (union isfuzzy=true resolution warnings, KQL union operator article).
# Only identifiers quoted by the service are kept; GUIDs are masked and control characters removed.
function Protect-WbServiceText([string]$Text, [int]$Max) {
    $t = (([string]$Text -replace '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}', '<guid>') -replace '[\x00-\x1F\x7F]+', ' ').Trim()
    if ($t.Length -gt $Max) { $t = $t.Substring(0, $Max) }
    return $t
}

function Get-WbDeepestInnerError($Node) {
    # Follows innererror to any depth (bounded); returns @{ Code; Message; Severity; Depth } or $null.
    $deep = $null; $cur = $Node; $depth = 0
    while ($depth -lt 64) {
        $ie = Get-WbKey -Dict $cur -Key 'innererror'
        if ($ie -isnot [System.Collections.IDictionary]) { break }
        $depth++; $deep = $ie; $cur = $ie
    }
    if (-not $deep) { return $null }
    return @{ Code = [string](Get-WbKey -Dict $deep -Key 'code'); Message = [string](Get-WbKey -Dict $deep -Key 'message'); Severity = [string](Get-WbKey -Dict $deep -Key 'severityName'); Depth = $depth }
}

function Get-WbLogsErrorReason([string]$Content, [string]$Reason) {
    # 400 from the Logs query API: names the missing table/column (SEM0100) or appends the deepest innererror.
    $err = $null
    try { $err = (ConvertFrom-Json -InputObject $Content -AsHashtable -Depth 100)['error'] } catch { $null = $_ }
    if ($err -isnot [System.Collections.IDictionary]) { return $Reason }
    $best = $null
    foreach ($n in @(@(, $err) + @(Get-WbKey -Dict $err -Key 'details'))) {
        if ($n -isnot [System.Collections.IDictionary]) { continue }
        $d = Get-WbDeepestInnerError -Node $n
        if ($d -and (-not $best -or $d.Depth -gt $best.Depth)) { $best = $d }
    }
    if (-not $best) { return $Reason }
    if ($best.Code -ceq 'SEM0100' -and $best.Message -match "Failed to resolve table or column expression named '([^']{1,256})'") {
        return "Log Analytics SEM0100: table or column '$(Protect-WbServiceText -Text $Matches[1] -Max 256)' not found or not accessible in this workspace"
    }
    if ($best.Message -match "fuzzy name '([^']{1,256})' does not refer to any known or currently accessible table") {
        return "Log Analytics: table '$(Protect-WbServiceText -Text $Matches[1] -Max 256)' not found or not accessible in this workspace"
    }
    if ($best.Code -ceq 'SEM0100' -and $best.Message -match "Failed to resolve scalar expression named '([^']{1,256})'") {
        return "Log Analytics SEM0100: column '$(Protect-WbServiceText -Text $Matches[1] -Max 256)' not found (table schema differs)"
    }
    return $Reason + ' | ' + (Protect-WbServiceText -Text ($best.Code + ' ' + $best.Message) -Max 300)
}

function Get-WbLogMissingTable($Err) {
    # Table names when EVERY details[*] deepest innererror is a resolution warning for a table ('table expression' from
    # union isfuzzy, or 'table or column expression' from the operator that reads it); otherwise $null.
    $details = @(Get-WbKey -Dict $Err -Key 'details' | Where-Object { $null -ne $_ })
    if ($details.Count -eq 0) { return $null }
    $names = [System.Collections.Generic.SortedSet[string]]::new([System.StringComparer]::Ordinal)
    foreach ($d in $details) {
        if ($d -isnot [System.Collections.IDictionary]) { return $null }
        $ie = Get-WbDeepestInnerError -Node $d
        if (-not $ie -or $ie.Severity -cne 'Warning') { return $null }
        $table = if ($ie.Message -match "Failed to resolve table (?:or column )?expression named '([^']{1,256})'") { $Matches[1] }
            elseif ($ie.Message -match "fuzzy name '([^']{1,256})' does not refer to any known or currently accessible table") { $Matches[1] }
        if (-not $table) { return $null }
        [void]$names.Add((Protect-WbServiceText -Text $table -Max 256))
    }
    return , @($names)
}

function Get-WbLogsPartialDetail($Err) {
    # First details[*] message (its deepest innererror when present), for the reason of a non-missing-table PartialError.
    $first = @(Get-WbKey -Dict $Err -Key 'details' | Where-Object { $_ -is [System.Collections.IDictionary] }) | Select-Object -First 1
    if (-not $first) { return '' }
    $ie = Get-WbDeepestInnerError -Node $first
    $txt = if ($ie -and $ie.Message) { $ie.Message } else { [string](Get-WbKey -Dict $first -Key 'message') }
    if (-not $txt) { return '' }
    return ' | ' + (Protect-WbServiceText -Text $txt -Max 300)
}

function Test-WbMissingTablesOnly($Entry) {
    # Partial whose only cause is a union isfuzzy skip of tables the workspace does not have.
    if ([string]$Entry.state -ne 'partial' -or $Entry.sourceTruncated) { return $false }
    if (-not ([string]$Entry.reason).StartsWith($script:LogsMissingTablesPrefix, [System.StringComparison]::Ordinal)) { return $false }
    return (@(@($Entry.notes) | Where-Object { [string]$_ -like 'incomplete query parameter*' }).Count -eq 0)
}

function Get-WbCrossScopeHit($Json) {
    # Logs grid queries (type 3, queryType 0) of a template that match the cross-scope guard, as 'item: match'.
    $hits = New-WbList
    $stack = [System.Collections.Generic.Stack[object]]::new(); $stack.Push($Json)
    while ($stack.Count -gt 0) {
        $n = $stack.Pop()
        if ($n -is [System.Collections.IDictionary]) {
            $c = Get-WbKey -Dict $n -Key 'content'
            if ([string](Get-WbKey -Dict $n -Key 'type') -eq '3' -and $c -is [System.Collections.IDictionary] -and [string](Get-WbKey -Dict $c -Key 'queryType') -in @('0', '') -and [string](Get-WbKey -Dict $c -Key 'query') -match $script:CrossScopeRx) {
                $hits.Add([string](Get-WbKey -Dict $n -Key 'name') + ': ' + $Matches[0])
            }
            foreach ($v in @($n.Values)) { if ($null -ne $v -and $v -isnot [string] -and $v -is [System.Collections.IEnumerable]) { $stack.Push($v) } }
        }
        elseif ($n -is [System.Collections.IList]) {
            foreach ($v in $n) { if ($null -ne $v -and $v -isnot [string] -and $v -is [System.Collections.IEnumerable]) { $stack.Push($v) } }
        }
    }
    return , $hits
}
#endregion

#region ---------- parameter state ----------
function New-WbState {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Returns a new in-memory hashtable only -- no external state is changed.')]
    param()
    return @{ Values = @{}; Rows = @{}; RowsComplete = @{} }
}

function Copy-WbState($State) {
    $n = New-WbState
    foreach ($k in $State.Values.Keys) { $n.Values[$k] = $State.Values[$k] }
    $n.Rows = $State.Rows; $n.RowsComplete = $State.RowsComplete
    return $n
}

function Set-WbValue {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Writes to an in-memory state hashtable passed in by the caller -- no external resource is changed.')]
    param($State, [string]$Name, $Raw, [string]$Status, [string]$Source)
    $State.Values[$Name] = @{ Raw = $Raw; Status = $Status; Source = $Source }
}

function Format-WbParamValue($Pd, $V) {
    $raw = $V.Raw
    if ($raw -is [System.Collections.IList] -and $raw -isnot [string]) {
        $q = [string](Get-WbKey -Dict $Pd.Def -Key 'quote'); if (-not (Get-WbKey -Dict $Pd.Def -Key 'quote') -and -not ($Pd.Def -is [System.Collections.IDictionary] -and $Pd.Def.Contains('quote'))) { $q = "'" }
        $d = [string](Get-WbKey -Dict $Pd.Def -Key 'delimiter'); if ([string]::IsNullOrEmpty($d)) { $d = ',' }
        return (@($raw | ForEach-Object { $q + (ConvertTo-WbScalarString -Value $_) + $q }) -join $d)
    }
    if ($raw -is [System.Collections.IDictionary]) { return [string](Get-WbKey -Dict $raw -Key 'durationMs') }
    return (ConvertTo-WbScalarString -Value $raw)
}

function Initialize-WbStaticValue($Model, $State, $Pd) {
    $def = $Pd.Def
    $dv = Get-WbKey -Dict $def -Key 'value'
    if ($null -eq $dv) {
        $jd = Get-WbKey -Dict $def -Key 'jsonData'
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
    Set-WbValue -State $State -Name $Pd.Name -Raw $dv -Status 'resolved' -Source $src
}
#endregion

#region ---------- unit resolution ----------
function Test-WbCondition($Cond, [string]$Actual) {
    $exp = [string](Get-WbKey -Dict $Cond -Key 'value')
    switch ([string](Get-WbKey -Dict $Cond -Key 'comparison')) {
        'isEqualTo' { return @{ Ok = $true; Result = ($Actual -eq $exp) } }
        'isNotEqualTo' { return @{ Ok = $true; Result = ($Actual -ne $exp) } }
        default { return @{ Ok = $false; Result = $false } }
    }
}

function Resolve-WbUnit($Model, $State, $Unit) {
    $r = @{ State = $null; Reason = $null; NeedsSelection = (New-WbList); Values = @{}; OnDemand = [bool]$Unit.Node.Explicit; EvidenceSource = $null }
    $conds = if ($Unit.IsParam) { $Unit.Param.Conds } else { $Unit.Node.Conds }
    $hidden = New-WbList; $runtime = New-WbList; $failed = New-WbList; $unsupported = New-WbList; $selHidden = New-WbList
    $branches = @($conds | Where-Object { $_['parameterName'] -eq $script:EvidenceParam })
    if ($branches.Count) {
        $pd = Get-WbParamDef -Model $Model -Name $script:EvidenceParam
        $source = [string]$branches[0]['value']
        $scope = @(Get-WbKey -Dict $Unit.Node.Content -Key 'crossComponentResources')
        if ($branches.Count -ne 1 -or $branches[0]['comparison'] -ne 'isEqualTo' -or
            $Unit.Kind -ne 'ARG' -or $scope.Count -ne 1 -or $scope[0] -ne '{Subscription}' -or
            $Unit.Tokens -contains $script:EvidenceParam -or $Unit.Formatted -contains $script:EvidenceParam -or
            -not $pd -or (Get-WbJsonDataValue -Pd $pd) -cnotcontains $source) {
            $r.State = 'blocked-unsupported'; $r.Reason = 'unsupported evidence-source branch definition'; return $r
        }
        $r.EvidenceSource = $source
    }
    foreach ($c in $conds) {
        $p = [string](Get-WbKey -Dict $c -Key 'parameterName')
        $pd = Get-WbParamDef -Model $Model -Name $p
        if ($pd -and $pd.Class -eq 'ui') { continue }
        $v = $State.Values[$p]
        if ($p -eq $script:EvidenceParam -and -not $script:Cfg.Overrides.ContainsKey($p)) {
            $v = @{ Raw = $r.EvidenceSource; Status = 'resolved'; Source = 'template-branch' }
        }
        if ($pd -and $pd.Class -eq 'toggle') {
            $actual = if ($v) { [string](Format-WbParamValue -Pd $pd -V $v) } else { '' }
            $t = Test-WbCondition -Cond $c -Actual $actual
            if (-not $t.Ok) { $unsupported.Add($p) } elseif (-not $t.Result) { $r.OnDemand = $true }
            continue
        }
        if (-not $v) { if ($Model.SelectionDriven.Contains($p)) { $r.NeedsSelection.Add($p) } else { $runtime.Add($p) }; continue }
        if ($v.Status -eq 'plan-unknown') { if ($Model.SelectionDriven.Contains($p)) { $r.NeedsSelection.Add($p) } else { $runtime.Add($p) }; continue }
        if ($v.Status -ne 'resolved') { $failed.Add($p); continue }
        $t = Test-WbCondition -Cond $c -Actual (Format-WbParamValue -Pd $pd -V $v)
        if (-not $t.Ok) { $unsupported.Add($p); continue }
        if (-not $t.Result) {
            # A concrete selection (variant, override) that the workbook hides is a combination it does not apply.
            if ($Model.SelectionDriven.Contains($p) -and $v.Source -in @('variant', 'override', 'auto') -and -not [string]::IsNullOrEmpty((Format-WbParamValue -Pd $pd -V $v))) { $selHidden.Add(('{0} {1} "{2}"' -f $p, $c['comparison'], $c['value'])) }
            elseif ($Model.SelectionDriven.Contains($p)) { $r.NeedsSelection.Add($p) }
            else { $hidden.Add(('{0} {1} "{2}"' -f $p, $c['comparison'], $c['value'])) }
        }
    }
    $unresolved = New-WbList
    foreach ($t in $Unit.Formatted) { $unsupported.Add('{' + $t + ':format}') }
    foreach ($t in $Unit.Tokens) {
        $pd = Get-WbParamDef -Model $Model -Name $t
        $v = $State.Values[$t]
        if (-not $v) { if ($Model.SelectionDriven.Contains($t)) { $r.NeedsSelection.Add($t) } else { $unresolved.Add($t) }; continue }
        if ($v.Status -eq 'plan-unknown') { if ($Model.SelectionDriven.Contains($t)) { $r.NeedsSelection.Add($t) } else { $runtime.Add($t) }; continue }
        if ($v.Status -ne 'resolved') { $failed.Add($t); continue }
        if ($Model.SelectionDriven.Contains($t) -and [string]::IsNullOrEmpty((Format-WbParamValue -Pd $pd -V $v))) { $r.NeedsSelection.Add($t); continue }
        if ($v.Source -in @('override', 'variant', 'auto') -or $Model.SelectionDriven.Contains($t)) {
            $bad = Test-WbSelectionValue -Model $Model -Name $t -Value $v.Raw
            if ($bad) { $r.State = 'blocked-invalid-value'; $r.Reason = "$t : $bad"; return $r }
        }
        $r.Values[$t] = Format-WbParamValue -Pd $pd -V $v
    }
    if ($unsupported.Count) { $r.State = 'blocked-unsupported'; $r.Reason = 'unsupported condition/token: ' + ($unsupported -join ', '); return $r }
    if ($hidden.Count) {
        $r.State = if (@($hidden | Where-Object { $_ -like 'Workspace isNotEqualTo*' }).Count) { 'skipped-no-workspace' } else { 'skipped-hidden-in-this-state' }
        $r.Reason = 'workbook hides this panel when: ' + ($hidden -join '; '); return $r
    }
    if ($selHidden.Count) { $r.State = 'not-applicable-selection'; $r.Reason = 'the workbook does not show this panel for this selection: ' + ($selHidden -join '; '); return $r }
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
function Get-WbScopeSub($Ccr) {
    $c = @($Ccr | ForEach-Object { [string]$_ })
    if ($c -contains '{Subscription}') { return @{ Subs = $script:Cfg.SubList; Note = $null } }
    if ($c -contains 'value::all') { return @{ Subs = $script:Cfg.SubList; Note = 'template scope is all visible subscriptions; ran against the explicit allowlist only (scoped variant, not portal parity)' } }
    return $null
}

# The workbook grids end with "| take 1000" (portal display cap). Under -Full that final operator is the
# only query change: it is dropped so the export is not capped. Any other row operator is kept.
$script:TemplateRowCap = 1000
function Remove-WbTemplateRowCap {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Pure string transform on a query -- returns a new value, changes nothing external.')]
    param([string]$Query)
    $m = [regex]::Match($Query, '(?s)^(.*\S)\s*\|\s*take\s+' + $script:TemplateRowCap + '\s*$')
    if ($m.Success) { return @{ Query = $m.Groups[1].Value; Removed = $true } }
    return @{ Query = $Query; Removed = $false }
}

function Build-WbRequest($Model, $Unit, $Resolved) {
    $content = if ($Unit.IsParam) { $Unit.Param.Def } else { $Unit.Node.Content }
    switch ($Unit.Kind) {
        { $_ -in 'ARG', 'ParamQuery' } {
            if ($Unit.Kind -eq 'ParamQuery' -and $script:RoleDefUnits.ContainsKey($Unit.Name) -and [int](Get-WbKey -Dict $content -Key 'queryType') -eq 12) { return (Build-WbRoleNameRequest -Content $content -Resolved $Resolved -Mode $script:RoleDefUnits[$Unit.Name] -PrefixParam ([string]$script:RoleTablePrefix[$Unit.Name])) }
            if ($Unit.Kind -eq 'ParamQuery' -and [int](Get-WbKey -Dict $content -Key 'queryType') -ne 1) { return @{ Error = 'blocked-unsupported'; Reason = 'parameter query type not supported' } }
            $sc = Get-WbScopeSub -Ccr (Get-WbKey -Dict $content -Key 'crossComponentResources')
            if (-not $sc) { return @{ Error = 'blocked-unsupported-scope'; Reason = 'crossComponentResources not {Subscription}/value::all' } }
            $q = Expand-WbText -Text ([string]$content['query']) -Values $Resolved.Values
            $capRemoved = $false
            if ($script:Cfg.Full) { $cap = Remove-WbTemplateRowCap -Query $q; $q = $cap.Query; $capRemoved = $cap.Removed }
            return @{ Type = 'ARG'; Query = $q; Subs = $sc.Subs; Note = $sc.Note; CapRemoved = $capRemoved; Hash = (Get-WbSha256Text -Text $q) }
        }
        'Logs' {
            $c = @(Get-WbKey -Dict $content -Key 'crossComponentResources' | ForEach-Object { [string]$_ })
            if ($c.Count -ne 1 -or $c[0] -ne '{Workspace}') { return @{ Error = 'blocked-unsupported-scope'; Reason = 'Logs scope is not exactly {Workspace}' } }
            if (-not $script:Cfg.WorkspaceCustomerId) { return @{ Error = 'blocked-workspace-unverified'; Reason = 'workspace was not verified by ARM GET' } }
            $q = Expand-WbText -Text ([string]$content['query']) -Values $Resolved.Values
            if ($q -match $script:CrossScopeRx) { return @{ Error = 'blocked-cross-scope'; Reason = "query uses $($Matches[1])() which can widen scope" } }
            $capRemoved = $false
            if ($script:Cfg.Full) { $cap = Remove-WbTemplateRowCap -Query $q; $q = $cap.Query; $capRemoved = $cap.Removed }
            return @{ Type = 'Logs'; Query = $q; CapRemoved = $capRemoved; Hash = (Get-WbSha256Text -Text $q) }
        }
        'ARM' {
            if ($script:RoleDefUnits.ContainsKey($Unit.Name)) { return (Build-WbRoleNameRequest -Content $content -Resolved $Resolved -Mode $script:RoleDefUnits[$Unit.Name] -PrefixParam ([string]$script:RoleTablePrefix[$Unit.Name])) }
            try { $a = [string]$content['query'] | ConvertFrom-Json -AsHashtable -Depth 50 } catch { return @{ Error = 'blocked-unsupported'; Reason = 'ARM definition is not JSON' } }
            if ([string]$a['version'] -ne 'ARMEndpoint/1.0') { return @{ Error = 'blocked-unsupported'; Reason = 'ARM endpoint version' } }
            if (@($a['headers'] | Where-Object { $_ }).Count -gt 0) { return @{ Error = 'blocked-unsafe'; Reason = 'template defines custom headers' } }
            $method = [string]$a['method']
            if ($method -notin @('GET', 'GETARRAY', 'POST')) { return @{ Error = 'blocked-unsafe'; Reason = "method $method" } }
            $path = Expand-WbText -Text ([string]$a['path']) -Values $Resolved.Values
            if ($path -match '[{}]') { return @{ Error = 'blocked-unresolved-token'; Reason = 'path still has tokens' } }
            $scopeErr = $null
            if ($method -eq 'POST' -and $path -match '^/providers/Microsoft\.Management/managementGroups/([^/]+)/providers/Microsoft\.CostManagement/query$') {
                if (-not $script:Cfg.AllowMg) { return @{ Error = 'blocked-scope-widening'; Reason = 'management-group cost query reads the whole management group; use -AllowManagementGroupScope only if that is authorized' } }
                if ($Matches[1] -ne $script:Cfg.MG) { return @{ Error = 'blocked-scope'; Reason = 'management group differs from -ManagementGroupId' } }
            }
            else { $scopeErr = Test-WbArmPathScope -Path $path }
            if ($scopeErr) { return @{ Error = 'blocked-scope'; Reason = $scopeErr } }
            $pairs = New-WbList; $api = $null
            foreach ($kv in @($a['urlParams'])) {
                if ($null -eq $kv) { continue }
                $k = [string]$kv['key']; $v = Expand-WbText -Text ([string]$kv['value']) -Values $Resolved.Values
                if ($script:ArmUrlParamKeys -notcontains $k) { return @{ Error = 'blocked-unsafe'; Reason = "URL parameter $k" } }
                if ($v -match '[{}]') { return @{ Error = 'blocked-unresolved-token'; Reason = "URL parameter $k still has tokens" } }
                if ($k -eq 'api-version') { if ($v -notmatch '^\d{4}-\d{2}-\d{2}(-preview)?$') { return @{ Error = 'blocked-unsafe'; Reason = 'api-version' } }; $api = $v }
                $pairs.Add(([uri]::EscapeDataString($k) + '=' + [uri]::EscapeDataString($v)))
            }
            if (-not $api) { return @{ Error = 'blocked-unsafe'; Reason = 'no api-version' } }
            $body = $null
            if ($method -eq 'POST') {
                if ($path -notmatch '/providers/Microsoft\.CostManagement/query$' -or $api -ne '2023-11-01') { return @{ Error = 'blocked-unsafe'; Reason = 'POST target is not an exact known read-only target' } }
                $body = Expand-WbText -Text ([string]$a['data']) -Values $Resolved.Values
                if ($body -match '\{[A-Za-z_][A-Za-z0-9_]*\}') { return @{ Error = 'blocked-unresolved-token'; Reason = 'body still has tokens' } }
                try { $body = ConvertTo-WbCompactJson -Text $body } catch { return @{ Error = 'blocked-unsupported'; Reason = 'body is not JSON' } }
            }
            $tr = @($a['transformers'] | Where-Object { $_ })
            if ($tr.Count -gt 1 -or ($tr.Count -eq 1 -and [string]$tr[0]['type'] -ne 'jsonpath')) { return @{ Error = 'blocked-unsupported'; Reason = 'transformer not supported' } }
            try { if ($tr.Count -eq 1) { [void](Split-WbJsonPath -Path ([string]$tr[0]['settings']['tablePath'])); foreach ($c in @($tr[0]['settings']['columns'])) { if ($c) { [void](Split-WbJsonPath -Path ([string]$c['path'])) } } } }
            catch { return @{ Error = 'blocked-unsupported'; Reason = $_.Exception.Message } }
            $uri = 'https://' + $script:ArmHost + $path + '?' + ($pairs -join '&')
            return @{ Type = 'ARM'; Method = $method; Uri = $uri; Path = $path; Body = $body; Transformer = $(if ($tr.Count) { $tr[0]['settings'] } else { $null }); Hash = (Get-WbSha256Text -Text ($method + ' ' + $uri + ' ' + $body)) }
        }
        'Metrics' {
            $rt = ([string](Get-WbKey -Dict $content -Key 'resourceType')).ToLowerInvariant()
            $ids = New-WbList
            foreach ($r in @(Get-WbKey -Dict $content -Key 'resourceIds')) {
                $s = [string]$r
                if ($s -match '^\{([A-Za-z0-9_]+)\}$') { $v = $script:State_ForMetrics.Values[$Matches[1]]; foreach ($x in @($v.Raw)) { if (-not [string]::IsNullOrEmpty([string]$x) -and [string]$x -ne 'value::all') { $ids.Add([string]$x) } } }
                else { $ids.Add($s) }
            }
            foreach ($x in $ids) { $bad = Test-WbArmIdInScope -Id $x -ExpectedType $rt; if ($bad) { return @{ Error = 'blocked-invalid-value'; Reason = "metrics resource: $bad" } } }
            $metrics = New-WbList
            foreach ($m in @(Get-WbKey -Dict $content -Key 'metrics')) {
                if ([int]$m['aggregation'] -ne 1) { return @{ Error = 'blocked-unsupported'; Reason = "metric aggregation code $($m['aggregation']) not mapped" } }
                $metrics.Add(@{ Namespace = [string]$m['namespace']; Name = (([string]$m['metric']) -split '--')[-1]; SplitBy = [string](Get-WbKey -Dict $m -Key 'splitBy'); Top = [int](Get-WbKey -Dict $m -Key 'splitByLimit') })
            }
            $tp = [string](Get-WbKey -Dict $content -Key 'timeContextFromParameter')
            $dur = $null
            if ($tp) { $dur = [long](Get-WbKey -Dict $script:State_ForMetrics.Values[$tp].Raw -Key 'durationMs') } else { $dur = [long](Get-WbKey -Dict (Get-WbKey -Dict $content -Key 'timeContext') -Key 'durationMs') }
            if (-not $dur) { return @{ Error = 'blocked-unresolved-token'; Reason = 'metrics time range' } }
            $end = $script:Cfg.RunStartUtc; $start = $end.AddMilliseconds(-$dur)
            $isTable = ([string](Get-WbKey -Dict $content -Key 'visualization') -eq 'table') -or ([int](Get-WbKey -Dict $content -Key 'chartType') -eq 0)
            $interval = if ($isTable) { 'FULL' } elseif ($dur -le 604800000) { 'PT1H' } else { 'P1D' }
            return @{ Type = 'Metrics'; Ids = $ids; Metrics = $metrics; Timespan = ($start.ToString("yyyy-MM-dd'T'HH:mm:ss'Z'") + '/' + $end.ToString("yyyy-MM-dd'T'HH:mm:ss'Z'")); Interval = $interval; Hash = (Get-WbSha256Text -Text (($ids -join ',') + $dur)) }
        }
        'Merge' {
            try { $m = [string]$content['query'] | ConvertFrom-Json -AsHashtable -Depth 20 } catch { return @{ Error = 'blocked-unsupported'; Reason = 'merge definition is not JSON' } }
            $mg = @($m['merges'])
            if ([string]$m['version'] -ne 'Merge/1.0' -or $mg.Count -ne 1 -or [string]$mg[0]['mergeType'] -ne 'leftouter') { return @{ Error = 'blocked-unsupported'; Reason = 'only one left outer Merge/1.0 join is supported' } }
            $sides = @{}
            foreach ($k in 'leftTable', 'rightTable') {
                $su = $Model.Units | Where-Object { -not $_.IsParam -and $_.Name -ceq [string]$mg[0][$k] } | Select-Object -First 1
                if (-not $su) { return @{ Error = 'blocked-unsupported'; Reason = "merge source $($mg[0][$k]) not found" } }
                $sr = Build-WbRequest -Model $Model -Unit $su -Resolved $Resolved
                if ($sr.Error) { return @{ Error = $sr.Error; Reason = "merge source $($su.Name): $($sr.Reason)" } }
                $sides[$k] = @{ Unit = $su; Req = $sr }
            }
            return @{ Type = 'Merge'; Left = $sides['leftTable']; Right = $sides['rightTable']; LeftColumn = [string]$mg[0]['leftColumn']; RightColumn = [string]$mg[0]['rightColumn']
                Project = @($m['projectRename']); Hash = (Get-WbSha256Text -Text ('MERGE ' + $sides['leftTable'].Req.Hash + ' ' + $sides['rightTable'].Req.Hash)) }
        }
        default { return @{ Error = 'blocked-unsupported'; Reason = "unit kind $($Unit.Kind)" } }
    }
}

# Role-name lookup (v1.0.10). The template parameter reads role definitions with Resource Graph at tenant scope;
# here only the reviewed definition is accepted and it is replaced by GET roleDefinitions on each allowlisted
# subscription. The GUIDs in use only filter the response (they are never sent), so non-GUID values are ignored.
function Build-WbRoleNameRequest($Content, $Resolved, [string]$Mode = 'names', [string]$PrefixParam = '') {
    try { $a = [string]$Content['query'] | ConvertFrom-Json -AsHashtable -Depth 50 } catch { return @{ Error = 'blocked-unsupported'; Reason = 'role-name lookup definition is not JSON' } }
    if ([string]$a['version'] -ne 'ARMEndpoint/1.0' -or [string]$a['method'] -cne 'POST' -or [string]$a['path'] -cne '/providers/Microsoft.ResourceGraph/resources' -or @($a['headers'] | Where-Object { $_ }).Count -gt 0) {
        return @{ Error = 'blocked-unsupported'; Reason = 'role-name lookup is not the reviewed Resource Graph read of role definitions' }
    }
    try { $kql = [string](ConvertFrom-Json -InputObject ([string]$a['data']) -AsHashtable)['query'] } catch { $kql = '' }
    if ($kql -notmatch "^authorizationresources \| where type =~ 'microsoft\.authorization/roledefinitions' ") { return @{ Error = 'blocked-unsupported'; Reason = 'role-name lookup does not read role definitions only' } }
    $guids = New-WbList; $ignored = 0
    foreach ($g in ([string]$Resolved.Values[$script:RoleUsedParam] -split ',')) {
        $x = $g.Trim().ToLowerInvariant()
        if ($x -match '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') { if (-not $guids.Contains($x)) { $guids.Add($x) } }
        elseif ($x -and $x -ne 'none') { $ignored++ }
    }
    $prefix = ''
    if ($Mode -eq 'table') {
        foreach ($g in $script:PrivilegedRoleGuids) { if (-not $guids.Contains($g)) { $guids.Add($g) } }
        $pp = if ($PrefixParam) { $PrefixParam } else { $script:RoleTablePrefixParam }
        $prefix = [string]$Resolved.Values[$pp]
        if ($prefix -notmatch '^/subscriptions/[0-9a-fA-F-]{36}$') { return @{ Error = 'blocked-invalid-value'; Reason = "$($pp): not a subscription ID" } }
    }
    $note = "role definitions read with GET roleDefinitions on each allowlisted subscription instead of the template's tenant-scope Resource Graph request (no scope widening); mode $Mode; $($guids.Count) role GUID(s)"
    if ($ignored) { $note += "; $ignored non-GUID value(s) ignored" }
    return @{ Type = 'RoleNames'; Mode = $Mode; Prefix = $prefix; Guids = $guids; Subs = @($script:Cfg.SubList); Note = $note; Hash = (Get-WbSha256Text -Text ("RoleNames $Mode $prefix " + (@($script:Cfg.SubList) -join ',') + ' ' + ($guids -join ','))) }
}

# Same rule as the template's PermDados query: [write/delete, other actions, read] over every DataActions block.
function Get-WbDataActionCount($Actions) {
    $w = 0; $a = 0; $r = 0
    foreach ($x in @($Actions)) {
        $d = ([string]$x).ToLowerInvariant(); if (-not $d) { continue }
        if ($d.EndsWith('/write') -or $d.EndsWith('/delete') -or $d -eq '*' -or ($d.EndsWith('/*') -and -not $d.EndsWith('*/read'))) { $w++ }
        if ($d.EndsWith('/action')) { $a++ }
        if ($d.EndsWith('/read')) { $r++ }
    }
    return @($w, $a, $r)
}

# Workbook Merge/1.0 (left outer, exact match on one column, projectRename "[source].Column" -> merged name).
function Invoke-WbMerge($Req) {
    $res = New-WbResult
    $sides = @{}
    foreach ($k in 'Left', 'Right') {
        $q = $Req[$k].Req
        $r = switch ($q.Type) { 'RoleNames' { Invoke-WbRoleName -Req $q } 'ARG' { Invoke-WbArg -Req $q } 'ARM' { Invoke-WbArm -Req $q } default { $x = New-WbResult; $x.State = 'blocked-unsupported'; $x.Reason = "merge source type $($q.Type)"; $x } }
        $res.Pages += $r.Pages; foreach ($n in $r.Notes) { $res.Notes.Add("$($Req[$k].Unit.Name): $n") }
        if ($r.State -notin @('ok', 'partial', 'empty')) { $res.State = $r.State; $res.Reason = "merge source $($Req[$k].Unit.Name): $($r.Reason)"; $res.Http = $r.Http; return $res }
        if ($r.State -eq 'partial' -or $r.SourceTruncated) { $res.SourceTruncated = $true; $res.Notes.Add("merge source $($Req[$k].Unit.Name) incomplete") }
        $sides[$k] = $r.Rows
    }
    $index = @{}
    foreach ($row in $sides['Right']) { $key = [string]$row[$Req.RightColumn]; if (-not $index.ContainsKey($key)) { $index[$key] = $row } }
    $ln = $Req.Left.Unit.Name; $rn = $Req.Right.Unit.Name; $matched = 0
    foreach ($row in $sides['Left']) {
        $hit = $index[[string]$row[$Req.LeftColumn]]; if ($hit) { $matched++ }
        $o = [ordered]@{}
        foreach ($p in $Req.Project) {
            if ([string]$p['originalName'] -match '^\[([^\]]+)\]\.(.+)$') {
                $src = if ($Matches[1] -ceq $ln) { $row } elseif ($Matches[1] -ceq $rn) { $hit } else { $null }
                $o[[string]$p['mergedName']] = if ($src) { $src[$Matches[2]] } else { $null }
            }
        }
        $res.Rows.Add($o)
    }
    $res.Notes.Add(('merge {0} + {1}: {2} row(s), {3} matched on {4} = {5}' -f $ln, $rn, $sides['Left'].Count, $matched, $Req.LeftColumn, $Req.RightColumn))
    return $res
}

function ConvertTo-WbRoleNameText([string]$Name) {
    # Same replacements as the template (the value is placed inside a '...' KQL string), plus control characters.
    return ([regex]::Replace($Name, '[\x00-\x1f]', ' ')).Replace('\', '/').Replace("'", [string][char]0x2019).Replace('"', [string][char]0x201D)
}

function Invoke-WbRoleName($Req) {
    $res = New-WbResult
    $want = [System.Collections.Generic.HashSet[string]]::new([string[]]@($Req.Guids), [StringComparer]::OrdinalIgnoreCase)
    $names = @{}; $perm = @{}; $failed = New-WbList; $okSubs = 0; $firstFail = $null
    foreach ($sub in @($Req.Subs)) {
        $path = "/subscriptions/$sub/providers/Microsoft.Authorization/roleDefinitions"
        $r = Invoke-WbArm -Req @{ Method = 'GET'; Uri = ('https://' + $script:ArmHost + $path + '?api-version=2022-04-01'); Path = $path; Body = $null
            Transformer = @{ tablePath = '$.value[*]'; columns = @(@{ path = '$.name'; columnid = 'g' }, @{ path = '$.properties.roleName'; columnid = 'n' }, @{ path = '$.properties.permissions[*].dataActions[*]'; columnid = 'd' }) } }
        $res.Pages += $r.Pages; $res.Http = $r.Http
        foreach ($x in $r.Notes) { $res.Notes.Add($x) }
        if ($r.State -notin @('ok', 'partial')) { $failed.Add(('{0} ({1})' -f $sub, $(if ($r.Reason) { $r.Reason } else { $r.State }))); if (-not $firstFail) { $firstFail = $r }; continue }
        if ($r.State -eq 'partial' -or $r.SourceTruncated) { $res.SourceTruncated = $true; $failed.Add(('{0} (partial)' -f $sub)) }
        $okSubs++
        foreach ($row in $r.Rows) {
            $g = ([string]$row['g']).ToLowerInvariant(); $n = ConvertTo-WbRoleNameText -Name ([string]$row['n'])
            if (-not $want.Contains($g) -or [string]::IsNullOrWhiteSpace($n)) { continue }
            if (-not $perm.ContainsKey($g)) { $perm[$g] = Get-WbDataActionCount -Actions @($row['d']) }
            if (-not $names.ContainsKey($g)) { $names[$g] = [System.Collections.Generic.List[string]]::new() }
            if (-not $names[$g].Contains($n) -and $names[$g].Count -lt 3) { $names[$g].Add($n) }
        }
    }
    if ($okSubs -eq 0 -and $firstFail) { $res.State = $firstFail.State; $res.Reason = 'role definitions not read: ' + ($failed -join '; '); $res.Http = $firstFail.Http; return $res }
    $keys = [string[]]@($names.Keys); [Array]::Sort($keys, [StringComparer]::Ordinal)
    # Names are already free of quotes, backslashes and control characters, so they are written verbatim.
    $parts = foreach ($g in $keys) { '"' + $g + '":[' + ((@($names[$g]) | ForEach-Object { '"' + [string]$_ + '"' }) -join ',') + ']' }
    if ($Req.Mode -eq 'perm') {
        $pk = [string[]]@($perm.Keys); [Array]::Sort($pk, [StringComparer]::Ordinal)
        $res.Rows.Add([ordered]@{ m = ('{' + ((@($pk) | ForEach-Object { '"' + $_ + '":[' + ($perm[$_] -join ',') + ']' }) -join ',') + '}') })
    }
    elseif ($Req.Mode -eq 'table') {
        foreach ($g in $keys) { foreach ($p in @($Req.Prefix, '')) { $res.Rows.Add([ordered]@{ rid = ($p + '/providers/Microsoft.Authorization/roleDefinitions/' + $g); Funcao = [string]$names[$g][0] }) } }
    }
    else { $res.Rows.Add([ordered]@{ m = ('{' + (@($parts) -join ',') + '}') }) }
    $res.Notes.Add(('{0} of {1} role GUID(s) in use named from role definitions visible on the allowlisted subscription(s)' -f $names.Count, $want.Count))
    if ($failed.Count) { $res.State = 'partial'; $res.SourceTruncated = $true; $res.Reason = 'role definitions not read for: ' + ($failed -join '; ') }
    return $res
}

function New-WbResult {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Returns a new in-memory result hashtable only -- no external state is changed.')]
    param()
    return @{ Rows = (New-WbList); State = 'ok'; Reason = $null; Http = 200; Pages = 0; SourceTruncated = $false; Notes = (New-WbList) }
}

function Stop-WbPage {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only sets fields on an in-memory result hashtable passed in by the caller -- no external resource is changed.')]
    param($Result, [string]$Reason)
    $Result.State = 'partial'; $Result.SourceTruncated = $true; $Result.Reason = $Reason
}

function Invoke-WbArg($Req) {
    $res = New-WbResult
    # Resource Graph troubleshooting: more than 1,000 subscriptions cannot be read in one call; batching would change
    # summarize/dcount totals, so the unit is blocked instead of returning a silent partial result.
    if (@($Req.Subs).Count -gt 1000) {
        $res.State = 'blocked-scope-too-large'; $res.Http = 0
        $res.Reason = 'more than 1,000 subscriptions in one Resource Graph request (not batched: totals would change); see learn.microsoft.com/azure/governance/resource-graph/troubleshoot/general'
        return $res
    }
    $key = "ARG|$($script:Cfg.Full)|$($script:Cfg.MaxRows)|" + $Req.Hash + '|' + (($Req.Subs) -join ',')
    if ($script:ArgCache.ContainsKey($key)) { return $script:ArgCache[$key] }
    $skip = $null; $total = $null; $reportedTruncated = $false; $subLimitHit = $false
    $seenTokens = [System.Collections.Generic.HashSet[string]]::new()
    do {
        $top = if ($script:Cfg.Full) { 1000 } else { [math]::Min(1000, $script:Cfg.MaxRows - $res.Rows.Count) }
        $opts = [ordered]@{ resultFormat = 'objectArray'; '$top' = $top }
        if ($skip) { $opts['$skipToken'] = $skip }
        $body = [ordered]@{ subscriptions = @($Req.Subs); query = $Req.Query; options = $opts } | ConvertTo-Json -Depth 10 -Compress
        try {
            $h = Invoke-WbHttp -Method 'POST' -Uri ('https://' + $script:ArmHost + '/providers/Microsoft.ResourceGraph/resources?api-version=2024-04-01') -Body $body
        }
        catch [System.Management.Automation.PipelineStoppedException] { throw }
        catch {
            if (-not $script:Cfg.Full -or -not $res.Pages) { throw }
            Stop-WbPage -Result $res -Reason 'later ARG page could not be requested (budget, policy, or client failure)'
            if ($_.Exception.Message -like 'WB-BUDGET*') { $res.Reason = 'later ARG page: request budget exhausted' }
            break
        }
        $res.Http = $h.Status; $res.Pages++
        if ($h.Status -ne 200) {
            $e = Get-WbErrorState -Status $h.Status -Content $h.Content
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
        $data = $j['data']
        $skip = Get-WbKey -Dict $j -Key '$skipToken'
        if ($data.Count -gt $top -or
            ($j.Contains('count') -and ($j['count'] -isnot [long] -or $j['count'] -ne $data.Count)) -or
            @($data | Where-Object { $_ -isnot [System.Collections.IDictionary] }).Count -ne 0 -or
            ($skip -and $data.Count -eq 0)) {
            if ($res.Pages -eq 1) { $res.State = 'error-response'; $res.Reason = 'Invalid ARG page rows/count or continuation' }
            else { Stop-WbPage -Result $res -Reason 'Later ARG page has invalid rows/count or continuation' }
            break
        }
        if ([string](Get-WbHeader -Headers $h.Headers -Name 'x-ms-tenant-subscription-limit-hit') -eq 'true') { $subLimitHit = $true }
        if ($j.Contains('totalRecords')) {
            $pageTotal = [long]$j['totalRecords']
            if ($pageTotal -lt ($res.Rows.Count + $data.Count) -or ($null -ne $total -and $pageTotal -ne $total)) {
                Stop-WbPage -Result $res -Reason 'ARG totalRecords is inconsistent across pages or with returned rows'
                break
            }
            $total = $pageTotal
        }
        foreach ($row in $data) { $res.Rows.Add($row) }
        $reportedTruncated = [string](Get-WbKey -Dict $j -Key 'resultTruncated') -eq 'true'
        if ($skip -and -not $seenTokens.Add([string]$skip)) {
            $res.State = 'partial'; $res.SourceTruncated = $true; $res.Reason = 'ARG repeated a continuation token'; break
        }
    } while ($skip -and ($script:Cfg.Full -or $res.Rows.Count -lt $script:Cfg.MaxRows))
    if ($res.State -eq 'ok' -and $skip) { $res.SourceTruncated = $true; $res.Notes.Add("fetch cap -MaxRows $($script:Cfg.MaxRows) reached; more rows exist") }
    elseif ($res.State -eq 'ok' -and ($reportedTruncated -or ($null -ne $total -and $res.Rows.Count -lt $total))) {
        $res.SourceTruncated = $true; $res.Notes.Add('ARG reported incomplete results without a continuation token')
    }
    if ($subLimitHit -and $res.State -eq 'ok') {
        $res.State = 'partial'; $res.SourceTruncated = $true
        $res.Reason = 'x-ms-tenant-subscription-limit-hit: Resource Graph limited the query scope to the first 10,000 subscriptions'
    }
    if ($script:Cfg.Full -and $res.Pages -gt 1) { $res.Notes.Add('ARG continuation is not a snapshot; source changes and ties in sort order can affect results') }
    $script:ArgCache[$key] = $res
    return $res
}

function Invoke-WbLog($Req) {
    $res = New-WbResult
    if ($script:Cfg.Full) { $res.Notes.Add('Logs query API has no continuation; service row/size/time limits apply. No time slicing or query rewrite.') }
    $body = @{ query = $Req.Query } | ConvertTo-Json -Compress
    $h = Invoke-WbHttp -Method 'POST' -Uri ('https://' + $script:LaHost + '/v1/workspaces/' + $script:Cfg.WorkspaceCustomerId + '/query') -Body $body
    $res.Http = $h.Status; $res.Pages = 1
    if ($h.Status -ne 200) {
        $e = Get-WbErrorState -Status $h.Status -Content $h.Content; $res.State = $e.State; $res.Reason = $e.Reason
        if ($h.Status -eq 400) { $res.Reason = Get-WbLogsErrorReason -Content $h.Content -Reason $e.Reason }
        return $res
    }
    $j = ConvertFrom-Json -InputObject $h.Content -AsHashtable -Depth 100
    # Cells are mapped by column name (a grouping key can come first); the PrimaryResult table is preferred.
    $tables = @($j['tables'] | Where-Object { $null -ne $_ })
    $t = @($tables | Where-Object { [string]$_['name'] -ceq 'PrimaryResult' }) | Select-Object -First 1
    if (-not $t -and $tables.Count -eq 1) { $t = $tables[0] }
    $ragged = $false
    if ($t) {
        $cols = @($t['columns'] | ForEach-Object { [string]$_['name'] })
        foreach ($r in @($t['rows'])) {
            if ($null -eq $r) { continue }
            if (@($r).Count -ne $cols.Count) { $ragged = $true; break }
            $o = [ordered]@{}
            for ($i = 0; $i -lt $cols.Count; $i++) { $o[$cols[$i]] = $r[$i] }
            $res.Rows.Add($o)
        }
    }
    $err = Get-WbKey -Dict $j -Key 'error'
    if ($err) {
        $res.State = 'partial'
        $missing = if ($err -is [System.Collections.IDictionary]) { Get-WbLogMissingTable -Err $err } else { $null }
        if ($missing) { $res.SourceTruncated = $false; $res.Reason = $script:LogsMissingTablesPrefix + ($missing -join ', ') }
        else { $res.SourceTruncated = $true; $res.Reason = 'Logs partial result: ' + [string]$err['code'] + $(if ($err -is [System.Collections.IDictionary]) { Get-WbLogsPartialDetail -Err $err } else { '' }) }
    }
    elseif (-not $t -or $t['rows'] -isnot [System.Collections.IList]) { $res.State = 'error-response'; $res.Reason = 'Logs response lacks a PrimaryResult table with a rows array' }
    elseif ($ragged) { $res.Rows.Clear(); $res.State = 'error-response'; $res.Reason = 'Logs row width differs from the column list' }
    elseif ($script:Cfg.Full -and $res.Rows.Count -ge 500000) { Stop-WbPage -Result $res -Reason 'Logs reached the published 500,000-record query limit; completeness cannot be established' }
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
            $h = Invoke-WbHttp -Method ($(if ($Req.Method -eq 'POST') { 'POST' } else { 'GET' })) -Uri $uri -Body $Req.Body
        }
        catch [System.Management.Automation.PipelineStoppedException] { throw }
        catch {
            if (-not $script:Cfg.Full -or -not $pages.Count) { throw }
            Stop-WbPage -Result $res -Reason 'later ARM/Cost page could not be requested (budget, policy, or client failure)'
            if ($_.Exception.Message -like 'WB-BUDGET*') { $res.Reason = 'later ARM/Cost page: request budget exhausted' }
            break
        }
        $res.Http = $h.Status; $res.Pages++
        if ($h.Status -eq 204 -and $Req.Method -eq 'POST') { break }
        if ($h.Status -ne 200) {
            $e = Get-WbErrorState -Status $h.Status -Content $h.Content
            if ($res.Pages -gt 1) { $res.State = 'partial'; $res.SourceTruncated = $true; $res.Reason = 'later page failed: ' + $e.Reason } else { $res.State = $e.State; $res.Reason = $e.Reason }
            break
        }
        try { $j = ConvertFrom-Json -InputObject $h.Content -AsHashtable -Depth 100 }
        catch [System.Management.Automation.PipelineStoppedException] { throw }
        catch { if (-not $script:Cfg.Full) { throw }; $j = $null }
        if ($script:Cfg.Full) {
            $invalid = $j -isnot [System.Collections.IDictionary]
            if (-not $invalid -and $Req.Method -eq 'POST') {
                $props = Get-WbKey -Dict $j -Key 'properties'
                $invalid = $props -isnot [System.Collections.IDictionary] -or $props['rows'] -isnot [System.Collections.IList]
                if (-not $invalid) {
                    $schema = ConvertTo-Json -InputObject $props['columns'] -Compress -Depth 10
                    if ($null -ne $columns -and $columns -cne $schema) { $invalid = $true }
                    $columns = $schema
                }
            }
            if ($invalid) {
                if ($pages.Count) { Stop-WbPage -Result $res -Reason 'later ARM/Cost page had an invalid response or a changed Cost column schema' }
                else { $res.State = 'error-response'; $res.Reason = 'invalid ARM/Cost response' }
                break
            }
        }
        $pages.Add($j)
        $next = Get-WbKey -Dict $j -Key 'nextLink'; if (-not $next) { $next = Get-WbKey -Dict $j -Key '@odata.nextLink' }
        if (-not $next -and $Req.Method -eq 'POST') { $next = Get-WbKey -Dict $j['properties'] -Key 'nextLink' }
        if (-not $next) { break }
        if ($script:Cfg.Full) {
            $refusal = Test-WbArmContinuation -Req $Req -Next $next -Seen $seen
            if ($refusal) { Stop-WbPage -Result $res -Reason $refusal; break }
        }
        else {
            if ($Req.Method -ne 'GETARRAY') { $res.SourceTruncated = $true; $res.Notes.Add('first page only; nextLink present'); break }
            $nu = [uri]$next
            if ($nu.Scheme -ne 'https' -or $nu.Host -ne $script:ArmHost -or $nu.AbsolutePath -ne $Req.Path) { Stop-WbPage -Result $res -Reason 'nextLink to another host/path refused'; break }
            if ($res.Pages -ge $maxPages) { Stop-WbPage -Result $res -Reason "page cap $maxPages reached"; break }
        }
        $uri = $next
    }
    if ($pages.Count -gt 0) {
        $root = if ($Req.Method -eq 'GETARRAY') { , $pages.ToArray() } else { $pages[0] }
        if ($script:Cfg.Full -and $Req.Method -ne 'GETARRAY' -and $Req.Transformer) {
            foreach ($page in $pages) { foreach ($row in (Convert-WbJsonPathTable -Root $page -Settings $Req.Transformer)) { $res.Rows.Add($row) } }
        }
        elseif ($Req.Transformer) { foreach ($row in (Convert-WbJsonPathTable -Root $root -Settings $Req.Transformer)) { $res.Rows.Add($row) } }
        elseif ($script:Cfg.Full -and $Req.Method -ne 'GETARRAY') {
            foreach ($page in $pages) { $res.Rows.Add([ordered]@{ json = (ConvertTo-Json -InputObject $page -Depth 50 -Compress) }) }
        }
        else { $res.Rows.Add([ordered]@{ json = (ConvertTo-Json -InputObject $root -Depth 50 -Compress) }) }
    }
    return $res
}

function Invoke-WbMetric($Req) {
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
            try { $h = Invoke-WbHttp -Method 'GET' -Uri ('https://' + $script:ArmHost + $id + '/providers/Microsoft.Insights/metrics?' + $qs) -Body $null }
            catch [System.Management.Automation.PipelineStoppedException] { throw }
            catch {
                if (-not $script:Cfg.Full -or -not $res.Pages) { throw }
                Stop-WbPage -Result $res -Reason "metrics stopped after $($res.Pages) of $($ids.Count * $Req.Metrics.Count) requests"
                if ($_.Exception.Message -like 'WB-BUDGET*') { $res.Reason += ': request budget exhausted' }
                break resources
            }
            $res.Pages++
            if ($h.Status -ne 200) { $errors++; $e = Get-WbErrorState -Status $h.Status -Content $h.Content; $res.Notes.Add("$($m.Name): $($e.Reason)"); $res.Http = $h.Status; continue }
            try { $j = ConvertFrom-Json -InputObject $h.Content -AsHashtable -Depth 100 }
            catch [System.Management.Automation.PipelineStoppedException] { throw }
            catch { if (-not $script:Cfg.Full) { throw }; $j = $null }
            if ($script:Cfg.Full -and ($j -isnot [System.Collections.IDictionary] -or $j['value'] -isnot [System.Collections.IList])) {
                Stop-WbPage -Result $res -Reason 'Azure Monitor returned an invalid response; see notes'
                $res.Notes.Add("$($m.Name): missing metrics response array")
                continue
            }
            foreach ($mv in @($j['value'])) {
                if ($null -eq $mv) { continue }
                if ($script:Cfg.Full -and $mv['errorCode'] -and $mv['errorCode'] -ne 'Success') {
                    Stop-WbPage -Result $res -Reason 'Azure Monitor reported an error for a metric; see notes'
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
        else { $e = Get-WbErrorState -Status $res.Http -Content ''; $res.State = $e.State; $res.Reason = "all metric requests failed" }
    }
    return $res
}
#endregion

# Change-history panels with a fixed window (hidden HistInicio/HistFim parameters). Under -Full, when Resource Graph
# reports truncation without a continuation token, the same window is split into UTC days (6-hour windows once more
# for a day that still truncates), merged, de-duplicated by full row and compared with <unit>_tot.Linhas.
function Test-WbFixedWindowUnit($Unit) {
    if ($Unit.IsParam -or $Unit.Kind -ne 'ARG') { return $false }
    if ($Unit.Tokens -notcontains $script:WindowStartParam -or $Unit.Tokens -notcontains $script:WindowEndParam) { return $false }
    $q = [string]$Unit.Node.Content['query']
    return ($q.Contains('>= datetime({' + $script:WindowStartParam + '})') -and $q.Contains('< datetime({' + $script:WindowEndParam + '})'))
}

function ConvertTo-WbUtc([string]$Text) {
    $d = [datetime]::MinValue
    $styles = [System.Globalization.DateTimeStyles]::AdjustToUniversal -bor [System.Globalization.DateTimeStyles]::AssumeUniversal
    if ([datetime]::TryParse($Text, [cultureinfo]::InvariantCulture, $styles, [ref]$d)) { return $d }
    return $null
}

function Format-WbUtc([datetime]$D) { return $D.ToString("yyyy-MM-dd'T'HH:mm:ss.fffffff'Z'", [cultureinfo]::InvariantCulture) }

function Get-WbWindowSlice([datetime]$Start, [datetime]$End, [double]$Hours) {
    # Consecutive UTC windows [a, b) that partition [Start, End), cut at multiples of $Hours after midnight; latest first.
    $out = New-WbList
    $a = $Start
    while ($a -lt $End) {
        $base = $a.Date
        $k = [math]::Floor(($a - $base).TotalHours / $Hours) + 1
        $b = $base.AddHours($k * $Hours)
        if ($b -gt $End) { $b = $End }
        $out.Insert(0, @{ Start = $a; End = $b })
        $a = $b
    }
    return , $out
}

function Invoke-WbWindowSlice($Model, $Unit, $Resolved, [datetime]$A, [datetime]$B) {
    $vals = @{}
    foreach ($k in $Resolved.Values.Keys) { $vals[$k] = $Resolved.Values[$k] }
    $vals[$script:WindowStartParam] = Format-WbUtc -D $A
    $vals[$script:WindowEndParam] = Format-WbUtc -D $B
    $req = Build-WbRequest -Model $Model -Unit $Unit -Resolved @{ Values = $vals }
    if ($req.Error) { $x = New-WbResult; $x.State = $req.Error; $x.Reason = $req.Reason; return $x }
    return (Invoke-WbArg -Req $req)
}

function Test-WbSliceComplete($Part) { return ($Part.State -eq 'ok' -and -not $Part.SourceTruncated) }

function Get-WbRowKey($Row) { return (Get-WbSha256Text -Text (ConvertTo-Json -InputObject $Row -Compress -Depth 20)) }

function Get-WbCompanionTotal($State, $Unit, [string]$Variant) {
    # Language-agnostic: only the numeric Linhas column of <unit>_tot is read, never its (PT-BR or EN-US) text.
    if ($Variant) { return $null }
    $n = $Unit.Name + '_tot'
    if (-not $State.RowsComplete.ContainsKey($n) -or -not $State.RowsComplete[$n]) { return $null }
    $rows = @($State.Rows[$n])
    if ($rows.Count -ne 1) { return $null }
    $x = 0L
    if ([long]::TryParse((ConvertTo-WbScalarString -Value (Get-WbKey -Dict $rows[0] -Key 'Linhas')), [System.Globalization.NumberStyles]::None, [cultureinfo]::InvariantCulture, [ref]$x)) { return $x }
    return $null
}

function Invoke-WbWindowSplit($Model, $Unit, $Resolved, $First, $Total) {
    $start = ConvertTo-WbUtc -Text ([string]$Resolved.Values[$script:WindowStartParam])
    $end = ConvertTo-WbUtc -Text ([string]$Resolved.Values[$script:WindowEndParam])
    if ($null -eq $start -or $null -eq $end -or $end -le $start) {
        $First.Notes.Add('fixed-window split not attempted: HistInicio/HistFim are not UTC timestamps')
        return $First
    }
    $res = New-WbResult
    $res.Pages = $First.Pages
    $res.Notes.Add(('first request: {0} row(s) in {1} page(s) and Resource Graph reported incomplete results; the same fixed window {2} to {3} (UTC) was split' -f $First.Rows.Count, $First.Pages, (Format-WbUtc -D $start), (Format-WbUtc -D $end)))
    $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $days = Get-WbWindowSlice -Start $start -End $end -Hours 24
    $sub = 0; $dups = 0
    $gaps = New-WbList
    foreach ($d in $days) {
        $parts = New-WbList
        $p = Invoke-WbWindowSlice -Model $Model -Unit $Unit -Resolved $Resolved -A $d.Start -B $d.End
        $res.Pages += $p.Pages
        if (Test-WbSliceComplete -Part $p) { $parts.Add($p) }
        else {
            foreach ($h in (Get-WbWindowSlice -Start $d.Start -End $d.End -Hours 6)) {
                $sub++
                $q = Invoke-WbWindowSlice -Model $Model -Unit $Unit -Resolved $Resolved -A $h.Start -B $h.End
                $res.Pages += $q.Pages
                $parts.Add($q)
                if (-not (Test-WbSliceComplete -Part $q)) { $gaps.Add(('{0} to {1} ({2}{3})' -f (Format-WbUtc -D $h.Start), (Format-WbUtc -D $h.End), $q.State, $(if ($q.Reason) { ': ' + $q.Reason } else { '' }))) }
            }
        }
        foreach ($part in $parts) { foreach ($row in $part.Rows) { if ($seen.Add((Get-WbRowKey -Row $row))) { $res.Rows.Add($row) } else { $dups++ } } }
    }
    $res.Notes.Add(('fixed window split into {0} daily window(s) (UTC){1}; merged {2} row(s); {3} duplicate row(s) removed (full-row comparison)' -f $days.Count, $(if ($sub) { " and $sub 6-hour window(s)" } else { '' }), $res.Rows.Count, $dups))
    if ($gaps.Count) {
        $res.State = 'partial'; $res.SourceTruncated = $true
        $res.Reason = 'fixed-window split incomplete; windows still truncated or failed: ' + ($gaps -join '; ')
    }
    elseif ($null -ne $Total -and $Total -ne $res.Rows.Count) {
        $res.State = 'partial'; $res.SourceTruncated = $true
        $res.Reason = ('split into {0} daily windows; merged {1} row(s) but {2}_tot reports {3} (gap {4})' -f $days.Count, $res.Rows.Count, $Unit.Name, $Total, ($Total - $res.Rows.Count))
        $res.Notes.Add('a gap can come from changes leaving the 14-day retention or arriving late during the run; a re-run with a shorter -Period confirms it')
    }
    else {
        # The reason is set on success too, so summary.csv and Origem_Execucao show that the daily split was used.
        $res.Reason = if ($null -ne $Total) { "split into $($days.Count) daily windows; merged count equals $($Unit.Name)_tot ($Total)" } else { "split into $($days.Count) daily windows; every window complete (no companion total to compare)" }
        $res.Notes.Add($res.Reason)
    }
    return $res
}

# Re-run command for the units that ended incomplete in this run (existing parameters only; -Include narrows the run).
function Get-WbRerunPlan($Model, $Entries) {
    $units = [System.Collections.Generic.List[string]]::new()
    $reasons = [ordered]@{}
    $failedParams = [System.Collections.Generic.List[string]]::new()
    $missingTables = [System.Collections.Generic.List[string]]::new()
    foreach ($e in $Entries) {
        if ($script:RerunStates -notcontains [string]$e.state) { continue }
        if (Test-WbMissingTablesOnly -Entry $e) { if (-not $missingTables.Contains([string]$e.name)) { $missingTables.Add([string]$e.name) }; continue }
        $n = [string]$e.name
        if ($e.kind -eq 'ParamQuery') {
            if ($Model.Params.Contains($n) -and $Model.Params[$n].Class -ne 'scope' -and -not $failedParams.Contains($n)) { $failedParams.Add($n) }
            continue
        }
        if (-not $units.Contains($n)) { $units.Add($n); $reasons[$n] = [string]$e.state }
    }
    if ($failedParams.Count) {
        foreach ($u in $Model.Units) {
            if ($u.IsParam -or $units.Contains($u.Name)) { continue }
            if (@($Entries | Where-Object { $_.name -eq $u.Name -and $_.state -eq 'blocked-dependency' }).Count -eq 0) { continue }
            $cl = Get-WbUnitClosure -Model $Model -Unit $u
            if (@($failedParams | Where-Object { $cl.Contains($_) }).Count) { $units.Add($u.Name); $reasons[$u.Name] = 'blocked-dependency' }
        }
    }
    $support = [System.Collections.Generic.List[string]]::new()
    $queue = [System.Collections.Generic.Queue[string]]::new()
    foreach ($n in $units) { $queue.Enqueue($n) }
    while ($queue.Count -gt 0) {
        $n = $queue.Dequeue()
        $u = $Model.Units | Where-Object { $_.Name -eq $n -and -not $_.IsParam } | Select-Object -First 1
        if (-not $u) { continue }
        $need = New-WbList
        foreach ($p in (Get-WbUnitClosure -Model $Model -Unit $u)) { if ($Model.Exports.Contains($p)) { foreach ($s in @($Model.Exports[$p].Sources)) { $need.Add([string]$s) } } }
        if (Test-WbFixedWindowUnit -Unit $u) { $t = $n + '_tot'; if (@($Model.Units | Where-Object { $_.Name -eq $t }).Count) { $need.Add($t) } }
        foreach ($s in $need) { if (-not $units.Contains($s) -and -not $support.Contains($s)) { $support.Add($s); $queue.Enqueue($s) } }
    }
    return @{ Units = $units; Reasons = $reasons; Support = $support; Params = $failedParams; MissingTables = @($missingTables | Where-Object { -not $units.Contains($_) }) }
}

function ConvertTo-WbPsLiteral([string]$Value) { return "'" + ($Value -replace "'", "''") + "'" }

function Format-WbRerunCommand($Plan, $Run) {
    # $Run holds the run's own options: IDs and switches only, never tokens or secrets.
    if ($Plan.Units.Count -eq 0) { return $null }
    $parts = New-WbList
    $parts.Add('& ' + (ConvertTo-WbPsLiteral -Value $Run.ScriptPath)); $parts.Add('-Execute')
    if ($Run.Full) { $parts.Add('-Full') }
    if ($Run.Zip) { $parts.Add('-Zip') }
    if ($Run.TemplatePath) { $parts.Add('-TemplatePath ' + (ConvertTo-WbPsLiteral -Value $Run.TemplatePath)) } else { $parts.Add('-Release ' + $Run.Release) }
    $parts.Add('-Language ' + $Run.Language)
    $parts.Add('-TenantId ' + (ConvertTo-WbPsLiteral -Value $Run.TenantId))
    $parts.Add('-ManagementGroupId ' + (ConvertTo-WbPsLiteral -Value $Run.ManagementGroupId))
    $parts.Add('-SubscriptionId ' + ((@($Run.SubscriptionId) | ForEach-Object { ConvertTo-WbPsLiteral -Value $_ }) -join ','))
    $parts.Add('-Period ' + $Run.Period)
    if ($Run.WorkspaceResourceId) { $parts.Add('-WorkspaceResourceId ' + (ConvertTo-WbPsLiteral -Value $Run.WorkspaceResourceId)) }
    if ($Run.Overrides -and $Run.Overrides.Count) { $parts.Add('-Override ' + (ConvertTo-WbPsLiteral -Value (ConvertTo-Json -InputObject $Run.Overrides -Compress -Depth 5))) }
    if ($Run.SelectionVariants) { $parts.Add('-SelectionVariants ' + $Run.SelectionVariants) }
    if ($Run.IncludeOnDemand) { $parts.Add('-IncludeOnDemand') }
    if ($Run.AllowManagementGroupScope) { $parts.Add('-AllowManagementGroupScope') }
    foreach ($k in @('MaxRows', 'SampleRows', 'MaxRequests', 'TimeoutSec')) { if (@($Run.Bound) -contains $k) { $parts.Add("-$k " + $Run[$k]) } }
    if ($Run.AcknowledgeCloudShellStorage) { $parts.Add('-AcknowledgeCloudShellStorage') }
    $parts.Add('-Include ' + ((@($Plan.Units) + @($Plan.Support) | ForEach-Object { ConvertTo-WbPsLiteral -Value $_ }) -join ','))
    $parts.Add('-OutputDirectory ' + (ConvertTo-WbPsLiteral -Value $Run.OutputDirectory))
    return ($parts -join ' ')
}

function Write-WbRerunFile($Model, $Entries, $Run) {
    $plan = Get-WbRerunPlan -Model $Model -Entries $Entries
    $cmd = Format-WbRerunCommand -Plan $plan -Run $Run
    $lines = New-WbList
    $lines.Add('# PT-BR: reexecute somente as unidades incompletas desta coleta (error-throttled, error-service, error-timeout, partial) com o mesmo escopo, periodo, idioma e opcoes. Ficam de fora blocked-scope-widening e os estados nao aplicaveis (not-applicable-*). Partial por tabela nao encontrada ou inacessivel nao gera unidade elegivel: confira acesso e ingestao antes de decidir se reexecutar. Somente leitura; sem segredos.')
    $lines.Add('# EN-US: re-run only the incomplete units of this run (error-throttled, error-service, error-timeout, partial) with the same scope, period, language and options. blocked-scope-widening and not-applicable-* states are excluded. A partial caused only by tables not found or inaccessible in the workspace is not eligible: check access and ingestion before deciding whether to rerun. Read-only; no secrets.')
    if ($plan.MissingTables.Count) { $lines.Add('# Partial por tabela nao encontrada ou inacessivel (fora) / Partial, tables not found or inaccessible (excluded): ' + (@($plan.MissingTables) -join ', ')) }
    if ($cmd) {
        $lines.Add('# Unidades / Units: ' + ((@($plan.Units) | ForEach-Object { '{0} ({1})' -f $_, $plan.Reasons[$_] }) -join ', '))
        if ($plan.Support.Count) { $lines.Add('# Incluidas para selecao ou total / Included for selection or total: ' + (@($plan.Support) -join ', ')) }
        if ($plan.Params.Count) { $lines.Add('# Parametros com falha (sempre executados) / Failed parameters (always run): ' + (@($plan.Params) -join ', ')) }
        $lines.Add($cmd)
    }
    else {
        if ($plan.MissingTables.Count) { $lines.Add('# Nenhuma unidade elegivel para reexecucao nesta coleta. / No eligible units to rerun in this run.') }
        else { $lines.Add('# Nenhuma unidade incompleta nesta coleta. / No incomplete units in this run.') }
    }
    $text = ($lines -join "`n") + "`n"
    [System.IO.File]::WriteAllText((Join-Path $script:Cfg.OutDir 'rerun-incompletos.txt'), $text, [System.Text.UTF8Encoding]::new($false))
    $script:RerunInfo = @{ Text = $text; Command = $cmd; Plan = $plan }
    return $script:RerunInfo
}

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
    $base = '{0}_{1}{2}' -f $Entry.id, (Get-WbSafeName -Name $Entry.name), $(if ($Entry.variant) { '__' + (Get-WbSafeName -Name $Entry.variant) } else { '' })
    $limit = if (-not $script:Cfg.Full -and $script:Cfg.SampleRows -gt 0) { [math]::Min($script:Cfg.SampleRows, $Rows.Count) } else { $Rows.Count }
    $cols = New-WbList
    $seen = [System.Collections.Generic.HashSet[string]]::new()
    for ($i = 0; $i -lt $limit; $i++) { foreach ($k in $Rows[$i].Keys) { if ($seen.Add([string]$k)) { $cols.Add([string]$k) } } }
    $objs = New-WbList
    $neutralized = @{ n = 0 }
    for ($i = 0; $i -lt $limit; $i++) {
        $o = [ordered]@{}
        foreach ($c in $cols) { $o[$c] = ConvertTo-WbCsvCell -Value (ConvertTo-WbScalarString -Value $Rows[$i][$c]) -Counter $neutralized }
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
    $Entry.csvNeutralizedCells = $neutralized.n
}

function New-WbEntry {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Returns a new in-memory ordered hashtable only -- no external state is changed.')]
    param($Unit, [string]$Variant, $Selection)
    $title = if ($Unit.IsParam) { $Unit.Param.Label } else { $Unit.Node.Title }
    return [ordered]@{ id = $Unit.Id; name = $Unit.Name; kind = $Unit.Kind; title = $title; group = $Unit.Node.Path; variant = $Variant; selection = $Selection
        state = $null; reason = $null; parity = $(if ($Variant) { 'variant' } else { 'template-default' }); evidenceSource = $null; scope = $null; request = $null; requestHash = $null
        rowsReturned = 0; rowsFetched = 0; rowsWritten = 0; clippedAfterFetch = $false; sourceTruncated = $false; templateRowCapRemoved = $null; pages = 0; httpStatus = $null; durationMs = 0; notes = @(); files = @(); csvNeutralizedCells = 0
        retries = 0; retryWaitSeconds = 0; paceWaitSeconds = 0; throttleSource = $null }
}

function Invoke-WbUnit($Model, $State, $Unit, [string]$Variant, $Selection) {
    $entry = New-WbEntry -Unit $Unit -Variant $Variant -Selection $Selection
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $script:ActiveUnit = $entry
    try {
        if ($script:Cfg.Full) {
            $rowLimit = Get-WbKey -Dict (Get-WbKey -Dict $Unit.Node.Content -Key 'gridSettings') -Key 'rowLimit'
            if ($rowLimit) { $entry.workbookRowLimit = $rowLimit }
        }
        if (-not $Unit.IsParam -and $script:PortalOnlyUnits.ContainsKey($Unit.Name)) { $entry.state = 'skipped-portal-only'; $entry.reason = $script:PortalOnlyUnits[$Unit.Name]; $entry.parity = 'portal-only'; return @{ Entry = $entry; Rows = $null } }
        if (-not (Test-WbFilter -Unit $Unit)) { $entry.state = 'skipped-filtered'; $entry.reason = 'excluded by -Include/-Kind'; return @{ Entry = $entry; Rows = $null } }
        $res = Resolve-WbUnit -Model $Model -State $State -Unit $Unit
        $entry.evidenceSource = $res.EvidenceSource
        if ($entry.evidenceSource) { $entry.parity = 'evidence-source-branch' }
        $dependencies = Get-WbUnitClosure -Model $Model -Unit $Unit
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
        $req = Build-WbRequest -Model $Model -Unit $Unit -Resolved $res
        if ($req.Error) { $entry.state = $req.Error; $entry.reason = $req.Reason; return @{ Entry = $entry; Rows = $null } }
        if ($req.CapRemoved) {
            $entry.templateRowCapRemoved = $script:TemplateRowCap
            $entry.notes += "workbook grid cap '| take $($script:TemplateRowCap)' removed under -Full; every row requested"
        }
        if ($script:Cfg.Full -and $req.Type -in @('ARG', 'Logs') -and $req.Query -match '(?i)\|\s*(?:top(?:-nested)?|take|limit|sample(?:-distinct)?)\s+\d+') {
            $entry.notes += 'other KQL row operator retained (for example top N by or a chart/tile limit); output follows the original query semantics'
        }
        $entry.requestHash = $req.Hash
        $entry.scope = switch ($req.Type) { 'Merge' { 'merge' } 'RoleNames' { 'subscriptions:' + @($req.Subs).Count } 'ARG' { 'subscriptions:' + $req.Subs.Count } 'Logs' { 'workspace' } 'ARM' { 'arm' } 'Metrics' { 'resources:' + $req.Ids.Count } }
        $entry.request = switch ($req.Type) { 'Merge' { 'MERGE ' + $req.Left.Unit.Name + ' + ' + $req.Right.Unit.Name } 'RoleNames' { 'GET roleDefinitions x' + @($req.Subs).Count } 'ARG' { 'POST ARG' } 'Logs' { 'POST Logs query' } 'ARM' { $req.Method + ' ' + ($req.Uri -replace '^https://[^/]+', '') } 'Metrics' { "GET metrics x$($req.Ids.Count * $req.Metrics.Count) $($req.Timespan) $($req.Interval)" } }
        if ($req.Note) { $entry.notes += $req.Note; $entry.parity = 'scoped-variant' }
        if ($script:Cfg.Mode -eq 'Plan') { $entry.state = 'planned'; return @{ Entry = $entry; Rows = $null } }
        $r = switch ($req.Type) { 'Merge' { Invoke-WbMerge -Req $req } 'RoleNames' { Invoke-WbRoleName -Req $req } 'ARG' { Invoke-WbArg -Req $req } 'Logs' { Invoke-WbLog -Req $req } 'ARM' { Invoke-WbArm -Req $req } 'Metrics' { Invoke-WbMetric -Req $req } }
        if ($req.Type -eq 'ARG' -and $script:Cfg.Full -and $r.SourceTruncated -and $r.State -in @('ok', 'partial') -and (Test-WbFixedWindowUnit -Unit $Unit)) {
            $r = Invoke-WbWindowSplit -Model $Model -Unit $Unit -Resolved $res -First $r -Total (Get-WbCompanionTotal -State $State -Unit $Unit -Variant $Variant)
        }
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
        if ($entry.state -in @('ok', 'partial', 'empty')) { Write-WbOutput -Entry $entry -Rows $rows }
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

function Set-WbParamFromResult {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only sets fields on in-memory Model/State objects passed in by the caller -- no external resource is changed.')]
    param($Model, $State, $Pd, $Out)
    $name = $Pd.Name
    if ($Pd.Class -eq 'scope') { return }
    $e = $Out.Entry
    if ($script:Cfg.Overrides.ContainsKey($name) -and $Pd.Class -eq 'selection') { Set-WbValue -State $State -Name $name -Raw $script:Cfg.Overrides[$name] -Status 'resolved' -Source 'override'; return }
    if ($script:Cfg.Mode -eq 'Plan') { if ($e.state -in @('planned', 'planned-runtime-dependent', 'needs-selection')) { Set-WbValue -State $State -Name $name -Raw $null -Status 'plan-unknown' -Source 'query' } else { Set-WbValue -State $State -Name $name -Raw $null -Status 'failed' -Source 'query' }; return }
    if ($e.state -eq 'needs-selection' -and $Pd.Class -eq 'derived' -and $Model.SelectionDriven.Contains($name)) { Set-WbValue -State $State -Name $name -Raw $null -Status 'plan-unknown' -Source 'query'; return }
    if ($e.state -notin @('ok', 'empty', 'partial')) { Set-WbValue -State $State -Name $name -Raw $null -Status 'failed' -Source 'query'; return }
    $rows = $Out.Rows
    $State.Rows[$name] = $rows; $State.RowsComplete[$name] = ($e.state -ne 'partial')
    if ($Pd.Type -eq 1) {
        $v = ''
        if ($rows.Count -gt 0) { $first = $rows[0]; foreach ($k in $first.Keys) { $v = ConvertTo-WbScalarString -Value $first[$k]; break } }
        Set-WbValue -State $State -Name $name -Raw $v -Status 'resolved' -Source 'query'; return
    }
    $dv = Get-WbKey -Dict $Pd.Def -Key 'value'
    if (@($dv) -contains 'value::all') {
        $all = @($rows | ForEach-Object { ConvertTo-WbScalarString -Value (Get-WbKey -Dict $_ -Key 'value') } | Where-Object { $_ })
        Set-WbValue -State $State -Name $name -Raw $all -Status 'resolved' -Source 'query-all'
        if ($e.state -eq 'partial') { $State.Values[$name].Status = 'resolved'; $e.notes += 'value::all built from a partial row set' }
        return
    }
    if ($null -ne $dv -and -not ($dv -is [string] -and $dv -eq '')) { Set-WbValue -State $State -Name $name -Raw $dv -Status 'resolved' -Source 'default'; return }
    $selRows = @($rows | Where-Object { $Out.Complete -and (Get-WbKey -Dict $_ -Key 'selected') -eq $true })
    if ($selRows.Count -gt 0) {
        $vals = @($selRows | ForEach-Object { ConvertTo-WbScalarString -Value $_['value'] })
        if ((Get-WbKey -Dict $Pd.Def -Key 'multiSelect') -eq $true) { Set-WbValue -State $State -Name $name -Raw $vals -Status 'resolved' -Source 'query-selected' } else { Set-WbValue -State $State -Name $name -Raw $vals[0] -Status 'resolved' -Source 'query-selected' }
        return
    }
    Set-WbValue -State $State -Name $name -Raw '' -Status 'resolved' -Source 'default'
}

function Invoke-WbParamItem($Model, $State, $Node, $Entries, [string]$Variant, $OnlyNames) {
    foreach ($pd in $Node.Params) {
        if ($OnlyNames -and -not $OnlyNames.Contains($pd.Name)) { continue }
        if ($pd.HasQuery) {
            $out = Invoke-WbUnit -Model $Model -State $State -Unit $pd.Unit -Variant $Variant -Selection $null
            if ($pd.Class -eq 'scope') { $out.Entry.parity = 'scoped-variant'; $out.Entry.notes += 'scope parameter: value fixed by the explicit run scope, query result kept for review' }
            Set-WbParamFromResult -Model $Model -State $State -Pd $pd -Out $out
            Add-WbEntry -Entries $Entries -Entry $out.Entry
        }
        elseif ($pd.Class -ne 'scope') { Initialize-WbStaticValue -Model $Model -State $State -Pd $pd }
    }
}

function Get-WbCandidate($Model, $State, [string[]]$Needed) {
    # group needed selection params by source (export grid or selection parameter); derived params are recomputed
    $sources = [ordered]@{}
    foreach ($n in $Needed) {
        $pd = Get-WbParamDef -Model $Model -Name $n
        if (-not $pd) { continue }
        if ($pd.Class -eq 'export') {
            $src = $pd.Source
            foreach ($alt in @($pd.Sources)) { if ($null -ne $State.Rows[$alt]) { $src = $alt; break } }
            if (-not $sources.Contains($src)) { $sources[$src] = New-WbList }; $sources[$src].Add(@{ Param = $n; Field = $pd.Field; Default = [string]$pd.Default })
        }
        elseif ($pd.Class -eq 'selection') { if (-not $sources.Contains($n)) { $sources[$n] = New-WbList }; $sources[$n].Add(@{ Param = $n; Field = 'value'; Default = [string](Get-WbKey -Dict $pd.Def -Key 'value') }) }
        elseif ($pd.Class -eq 'derived') {
            foreach ($t in $pd.QueryTokens) { if ($Model.SelectionDriven.Contains($t)) { $sub = Get-WbCandidate -Model $Model -State $State -Needed @($t); if ($sub.Error) { return $sub }; foreach ($k in $sub.Sources.Keys) { if (-not $sources.Contains($k)) { $sources[$k] = $sub.Sources[$k] } } } }
        }
    }
    return @{ Sources = $sources }
}

function Get-WbVariantPlan($Model, $State, $Entry) {
    $needed = @($Entry.needs)
    $g = Get-WbCandidate -Model $Model -State $State -Needed $needed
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
                $v = ConvertTo-WbScalarString -Value (Get-WbKey -Dict $row -Key $f.Field)
                if ([string]::IsNullOrEmpty($v) -or $v -eq $f.Default) { $ok = $false; break }
                if (Test-WbSelectionValue -Model $Model -Name $f.Param -Value $v) { $ok = $false; $rejected++; break }
                $a[$f.Param] = $v
            }
            if (-not $ok) { continue }
            $k = (@($a.Keys | Sort-Object | ForEach-Object { $_ + '=' + $a[$_] }) -join '|')
            if ($seen.Add($k)) { $list.Add($a) }
        }
        if ($list.Count -eq 0) {
            if ($rejected -eq 0 -and [bool]$State.RowsComplete[$src]) { return @{ Error = "no valid candidate in '$src': the source was read completely ($(@($rows).Count) row(s)) and has no selectable value"; NoCandidate = $true } }
            return @{ Error = "no valid candidate in '$src' ($rejected rejected by validation)" }
        }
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

# A derived parameter used by several selection panels (and evaluated as a panel of its own) is recomputed for each of
# them; the same id, variant and selection is recorded once, and a different selection under the same label gets a
# distinct label so the manifest keys and data files never collide.
function Test-WbEntrySeen($Entries, [string]$Id, [string]$Variant, $Selection) {
    $sel = ConvertTo-Json -InputObject $Selection -Compress -Depth 5
    foreach ($x in $Entries) { if ($x.id -ceq $Id -and [string]$x.variant -ceq $Variant) { if ((ConvertTo-Json -InputObject $x.selection -Compress -Depth 5) -ceq $sel) { return 'same' }; return 'other' } }
    return $null
}

function Invoke-WbVariant($Model, $State, $Unit, $Combo, [int]$Index, $Entries) {
    $vs = Copy-WbState -State $State
    $label = 'v{0}' -f $Index
    foreach ($k in $Combo.Values.Keys) {
        $src = if ($script:Cfg.Overrides.ContainsKey($k)) { 'override' } else { 'variant' }
        Set-WbValue -State $vs -Name $k -Raw $Combo.Values[$k] -Status 'resolved' -Source $src
    }
    # recompute derived parameters of the closure that depend on the chosen values (document order)
    $closure = Get-WbUnitClosure -Model $Model -Unit $Unit
    $derived = @($Model.Params.Values | Where-Object { $_.Class -eq 'derived' -and $closure.Contains($_.Name) -and $Model.SelectionDriven.Contains($_.Name) } | Sort-Object { $_.Seq })
    foreach ($pd in $derived) {
        $seen = Test-WbEntrySeen -Entries $Entries -Id $pd.Unit.Id -Variant $label -Selection $Combo.Values
        $out = Invoke-WbUnit -Model $Model -State $vs -Unit $pd.Unit -Variant $(if ($seen -eq 'other') { "$label-$($Unit.Id)" } else { $label }) -Selection $Combo.Values
        $out.Entry.parity = 'variant'
        Set-WbParamFromResult -Model $Model -State $vs -Pd $pd -Out $out
        if ($seen -ne 'same') { Add-WbEntry -Entries $Entries -Entry $out.Entry }
    }
    $seenU = Test-WbEntrySeen -Entries $Entries -Id $Unit.Id -Variant $label -Selection $Combo.Values
    if ($seenU -eq 'same') { return }
    if ($seenU -eq 'other') { $label = "$label-$($Unit.Id)" }
    $o = Invoke-WbUnit -Model $Model -State $vs -Unit $Unit -Variant $label -Selection $Combo.Values
    $o.Entry.parity = if ($Combo.Labels -match 'auto-unambiguous' -and -not ($Combo.Labels -match ':variant')) { 'auto-unambiguous-selection' } elseif (-not ($Combo.Labels -match ':variant|auto')) { 'override-selection' } else { 'variant-selection (exporter-chosen, not the user selection)' }
    $o.Entry.notes += ('selection: ' + ($Combo.Labels -join '; '))
    if ($o.Entry.state -eq 'needs-selection') { $o.Entry.state = 'blocked-selection-chain'; $o.Entry.reason = 'still needs: ' + (@($o.Entry.needs) -join ', ') }
    Add-WbEntry -Entries $Entries -Entry $o.Entry
}

function Invoke-WbRun($Model) {
    $state = New-WbState
    $entries = New-WbList
    # scope values
    Set-WbValue -State $state -Name 'ManagementGroup' -Raw $script:Cfg.MG -Status 'resolved' -Source 'scope'
    Set-WbValue -State $state -Name 'Subscription' -Raw @($script:Cfg.SubList | ForEach-Object { '/subscriptions/' + $_ }) -Status 'resolved' -Source 'scope'
    Set-WbValue -State $state -Name 'Workspace' -Raw $(if ($script:Cfg.WorkspaceIdOriginal) { $script:Cfg.WorkspaceIdOriginal } else { '' }) -Status 'resolved' -Source 'scope'
    foreach ($ex in $Model.Exports.Values) {
        if ($script:Cfg.Overrides.ContainsKey($ex.Name)) { Set-WbValue -State $state -Name $ex.Name -Raw $script:Cfg.Overrides[$ex.Name] -Status 'resolved' -Source 'override' }
        else { Set-WbValue -State $state -Name $ex.Name -Raw ([string]$ex.Default) -Status 'resolved' -Source 'default' }
    }
    foreach ($n in $Model.Nodes) {
        if ($n.Kind -eq 'ParamItem') { Invoke-WbParamItem -Model $Model -State $state -Node $n -Entries $entries -Variant $null -OnlyNames $null; continue }
        if ($n.Kind -notin @('ARG', 'Logs', 'ARM', 'Metrics', 'Merge', 'Unsupported')) { continue }
        $u = $n.Unit
        $out = Invoke-WbUnit -Model $Model -State $state -Unit $u -Variant $null -Selection $null
        Add-WbEntry -Entries $entries -Entry $out.Entry
        if ($null -ne $out.Rows) { $state.Rows[$u.Name] = $out.Rows; $state.RowsComplete[$u.Name] = [bool]$out.Complete }
    }
    # selection-dependent panels
    $base = @($entries | Where-Object { $_.state -eq 'needs-selection' -and -not $_.variant })
    foreach ($e in $base) {
        $u = $Model.Units | Where-Object { $_.Id -eq $e.id } | Select-Object -First 1
        if ($script:Cfg.Mode -eq 'Plan') {
            $srcs = (Get-WbCandidate -Model $Model -State $state -Needed @($e.needs)).Sources.Keys -join ', '
            $e.reason += " (runtime candidates from: $srcs)"
            Add-WbJournal -Name 'entries' -Record $e
            continue
        }
        $vp = Get-WbVariantPlan -Model $Model -State $state -Entry $e
        if ($vp.Error) { $e.state = $(if ($vp.NoCandidate) { 'not-applicable-no-candidate' } else { 'blocked-selection-required' }); $e.reason = $vp.Error; Add-WbJournal -Name 'entries' -Record $e; continue }
        $e.state = 'blocked-selection-required'
        $e.reason = 'template default has no selection; see variant entries ' + $e.id + ' v1..v' + $vp.Combos.Count
        Add-WbJournal -Name 'entries' -Record $e
        $i = 0
        foreach ($c in $vp.Combos) { $i++; Invoke-WbVariant -Model $Model -State $state -Unit $u -Combo $c -Index $i -Entries $entries }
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
    $script:ArgQuota = $null; $script:CostQuota = @{}; $script:CostLastAny = $null; $script:RecentCalls = @{}; $script:ClockOffset = 0.0
    $script:RetryWaitSpent = 0.0; $script:PaceWaitSpent = 0.0; $script:RerunInfo = $null
    $script:ActiveUnit = $null
}

function Assert-WbScopeArgument($Model) {
    if (-not $script:Cfg.Tenant -or $script:Cfg.Tenant -notmatch $script:GuidRx) { throw '-TenantId (GUID) is required.' }
    if (-not $script:Cfg.MG -or $script:Cfg.MG -notmatch '^[A-Za-z0-9._()\-]{1,90}$') { throw '-ManagementGroupId is required (management group name/ID).' }
    if ($script:Cfg.SubList.Count -lt 1) { throw '-SubscriptionId is required (explicit allowlist; "All" is never assumed).' }
    $periodPd = $Model.Params['Periodo']
    $allowed = Get-WbJsonDataValue -Pd $periodPd
    if ($allowed -notcontains $Period) { throw "-Period must be one of: $($allowed -join ', ')" }
    $script:Cfg.Overrides['Periodo'] = $Period
    foreach ($k in @($script:Cfg.Overrides.Keys)) {
        if ($k -eq 'Periodo') { continue }
        $bad = Test-WbOverride -Model $Model -Name $k -Value $script:Cfg.Overrides[$k]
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
        $h = Invoke-WbHttp -Method 'GET' -Uri ("https://$($script:ArmHost)/subscriptions/$s" + '?api-version=2022-12-01') -Body $null
        if ($h.Status -ne 200) { throw "Subscription $s not readable (HTTP $($h.Status)); fail closed." }
        $j = ConvertFrom-Json -InputObject $h.Content -AsHashtable
        if (([string]$j['tenantId']).ToLowerInvariant() -ne $script:Cfg.Tenant) { throw "Subscription $s belongs to another tenant; fail closed." }
        $pre.Add([ordered]@{ check = 'subscription'; id = $s; state = [string]$j['state']; name = [string]$j['displayName'] })
    }
    $subPd = $Model.Params['Subscription']
    $q = Expand-WbText -Text ([string]$subPd.Def['query']) -Values @{ ManagementGroup = $script:Cfg.MG }
    $r = Invoke-WbArg -Req @{ Query = $q; Subs = $script:Cfg.SubList; Hash = (Get-WbSha256Text -Text $q) }
    if ($r.State -ne 'ok' -or $r.SourceTruncated) { throw "Management group membership check incomplete ($($r.State) $($r.Reason)); fail closed." }
    $found = @($r.Rows | ForEach-Object { ([string]$_['value']).ToLowerInvariant() -replace '^/subscriptions/', '' })
    $missing = @($script:Cfg.SubList | Where-Object { $found -notcontains $_ })
    if ($missing.Count) { throw "Subscription(s) not under management group '$($script:Cfg.MG)': $($missing -join ', '); fail closed." }
    $pre.Add([ordered]@{ check = 'managementGroupMembership'; id = $script:Cfg.MG; state = 'ok' })
    if ($script:Cfg.MG -eq $script:Cfg.Tenant -and $script:Cfg.AllowMg) { Write-Warning 'Management group is the tenant root: the MG cost query reads tenant-wide costs.' }
    if ($script:Cfg.WorkspaceId) {
        $h = Invoke-WbHttp -Method 'GET' -Uri ('https://' + $script:ArmHost + $script:Cfg.WorkspaceIdOriginal + '?api-version=2023-09-01') -Body $null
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
    Add-WbJournal -Name 'entries' -Record $Entry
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
        exporter = $script:ExporterVersion; exporterRevision = $script:ExporterRevision; mode = $script:Cfg.Mode; generatedUtc = [datetime]::UtcNow.ToString('o'); runStartUtc = $script:Cfg.RunStartUtc.ToString('o')
        powershell = $PSVersionTable.PSVersion.ToString()
        template = [ordered]@{ name = $Template.Name; sha256 = $Template.Sha256; reviewed = $Template.Reviewed }
        scope = [ordered]@{ tenant = $script:Cfg.Tenant; managementGroup = $script:Cfg.MG; subscriptions = $script:Cfg.SubList; workspace = $script:Cfg.WorkspaceIdOriginal; workspaceVerified = ($script:Cfg.Mode -eq 'Execute' -and [bool]$script:Cfg.WorkspaceCustomerId)
            note = 'ARG uses only the explicit subscriptions; Logs use only the workspace (not filtered by subscription); RG-only authorization is not supported' }
        options = [ordered]@{ period = $Period; overrides = @($script:Cfg.Overrides.Keys | Sort-Object); evidenceSource = $(if ($script:Cfg.Overrides.ContainsKey($script:EvidenceParam)) { $script:Cfg.Overrides[$script:EvidenceParam] } else { 'all' }); selectionVariants = $script:Cfg.SelectionVariants; includeOnDemand = $script:Cfg.IncludeOnDemand; allowManagementGroupScope = $script:Cfg.AllowMg; full = $script:Cfg.Full; sampleRows = $script:Cfg.SampleRows; maxRows = $script:Cfg.MaxRows; maxRequests = $script:Cfg.MaxRequests }
        inventory = $Model.Counts; expectedInventory = $script:ExpectedInventory
        preflight = $Pre; requests = $script:RequestCount
        baseUnitsByKind = $byKind; entriesByState = $byState
        completeness = 'Not a portal parity claim: compare matching scope, actual time windows, evidence source and selection. Runs evaluate their own time-dependent inputs and are not a common snapshot. Partial entries are incomplete; sample clipping is separate. Blocked/skipped entries were not executed, and empty does not prove absence. not-applicable-* entries are selection combinations the workbook does not show or selection sources with no selectable row; they are not failures.'
        entries = $Entries
    }
    if ($script:Cfg.Full) {
        $m.options.maxRows = $null; $m.options.sampleRows = 0
        $m.sourceLimits = [ordered]@{
            ARG = 'Official skip tokens only; KQL caps stay. Azure can omit a token even when it reports truncation. Pages do not form a snapshot. Fixed-window change-history panels are then split by UTC day and compared with their *_tot count (see entry notes).'
            ParamQuery = 'Same ARG limits; selection-dependent coverage is not a Cartesian product. Existing visibility and selection constraints apply.'
            Logs = 'No official continuation for the Logs Query API. Native KQL and service limits remain.'
            ARM = 'Official nextLink only, on the same endpoint and reviewed API version. Cost uses POST with the same body; incompatible links are reported as partial.'
            Metrics = 'All resolved and authorized resources are attempted within the shared request budget. Workbook split limits remain. Export grain may differ from the portal.'
            Workbook = 'Workbook display settings stay in the template and are reported as workbookRowLimit where applicable. API rows beyond a display limit are not a claim about what the portal grid shows.'
        }
    }
    if ($script:Cfg.Zip) { $m.options.zip = $true }
    $sumCount = @{ n = 0 }
    $summaryRows = @($Entries | ForEach-Object { [pscustomobject][ordered]@{ id = (ConvertTo-WbCsvCell -Value $_.id -Counter $sumCount); name = (ConvertTo-WbCsvCell -Value $_.name -Counter $sumCount); kind = (ConvertTo-WbCsvCell -Value $_.kind -Counter $sumCount); variant = (ConvertTo-WbCsvCell -Value $_.variant -Counter $sumCount); evidenceSource = (ConvertTo-WbCsvCell -Value $_.evidenceSource -Counter $sumCount); state = (ConvertTo-WbCsvCell -Value $_.state -Counter $sumCount); parity = (ConvertTo-WbCsvCell -Value $_.parity -Counter $sumCount); rowsReturned = $_.rowsReturned; rowsFetched = $_.rowsFetched; rowsWritten = $_.rowsWritten; clippedAfterFetch = $_.clippedAfterFetch; sourceTruncated = $_.sourceTruncated; httpStatus = $_.httpStatus; reason = (ConvertTo-WbCsvCell -Value $_.reason -Counter $sumCount); group = (ConvertTo-WbCsvCell -Value $_.group -Counter $sumCount); title = (ConvertTo-WbCsvCell -Value $_.title -Counter $sumCount) } })
    $perFile = [ordered]@{}
    $dataCells = 0
    foreach ($e in $Entries) { $c = [int](Get-WbKey -Dict $e -Key 'csvNeutralizedCells'); if ($c -gt 0 -and @($e.files).Count -gt 0) { $perFile[[string]@($e.files)[0]] = $c; $dataCells += $c } }
    $m['csvFormulaNeutralization'] = [ordered]@{
        applied = $true
        rule = "CSV values whose first character is = + - @ TAB CR (or full-width = + - @) or an apostrophe get one leading apostrophe (')."
        scope = 'Values in data/*.csv and in summary.csv/inventory.csv; column headers unchanged'
        rawEvidence = 'data/*.json keep the raw, unmodified values and are the authoritative evidence'
        restore = 'Remove exactly one leading apostrophe from a CSV value to recover the raw value; -PrepareExcel does this and refuses values not in this form'
        dataCells = $dataCells; summaryCells = $sumCount.n; perFile = $perFile
    }
    $m['throttling'] = [ordered]@{
        policy = 'Sequential requests. HTTP 429/503: at most 3 retries per request after the largest of Retry-After, x-ms-user-quota-resets-after (ARG) or the Cost Management *-retry-after headers, plus jitter; 400/401/403/404 never retried; HTTP 599 transport errors retried once after 5 s; each wait capped at 120 s; 900 s of retry waits per run. Pacing: ARG waits for the quota reset at x-ms-user-quota-remaining 0; Cost Management >= 3 s between calls and 20 s per scope without quota headers, reset wait at remaining 0 (exporter heuristics, not Microsoft values; the Query API documents QPU quotas per tenant); Logs <= 200 requests/30 s; Activity Log <= 50/30 s.'
        retryWaitSeconds = [math]::Round([double]$script:RetryWaitSpent, 3); paceWaitSeconds = [math]::Round([double]$script:PaceWaitSpent, 3)
        retriedEntries = @($Entries | Where-Object { [int](Get-WbKey -Dict $_ -Key 'retries') -gt 0 }).Count
        throttledEntries = @($Entries | Where-Object { $_.state -eq 'error-throttled' }).Count
    }
    if ($script:RerunInfo) { $m['rerun'] = [ordered]@{ file = 'rerun-incompletos.txt'; units = @($script:RerunInfo.Plan.Units); support = @($script:RerunInfo.Plan.Support); command = $script:RerunInfo.Command } }
    ConvertTo-Json -InputObject $m -Depth 12 | Set-Content -LiteralPath (Join-Path $script:Cfg.OutDir 'manifest.json') -Encoding utf8NoBOM
    $summaryRows | Export-Csv -LiteralPath (Join-Path $script:Cfg.OutDir $(if ($script:Cfg.Mode -eq 'Plan') { 'inventory.csv' } else { 'summary.csv' })) -Encoding utf8
    if ($script:Cfg.Mode -eq 'Plan') { Copy-Item -LiteralPath (Join-Path $script:Cfg.OutDir 'manifest.json') -Destination (Join-Path $script:Cfg.OutDir 'plan.json') }
    return $m
}

function Show-WbSummary($M) {
    Write-Host ("Template {0} sha256 {1} reviewed={2}" -f $M.template.name, $M.template.sha256, $M.template.reviewed)
    Write-Host ("Inventory: " + (($M.inventory.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' '))
    Write-Host ("Entries by state: " + (($M.entriesByState.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' '))
    $na = @($M.entries | Where-Object { [string]$_.state -like 'not-applicable-*' }).Count
    if ($na) { Write-Host "Not applicable (not failures): $na" }
    $thr = @($M.entries | Where-Object { [int](Get-WbKey -Dict $_ -Key 'retries') -gt 0 })
    if ($thr.Count) {
        $srcs = @($thr | ForEach-Object { ([string](Get-WbKey -Dict $_ -Key 'throttleSource')) -split ',' } | Where-Object { $_ } | Sort-Object -Unique) -join ','
        Write-Host ("Retried entries: {0} (sources: {1}); retry waits {2:N0} s; pacing waits {3:N0} s" -f $thr.Count, $srcs, $script:RetryWaitSpent, $script:PaceWaitSpent)
    }
    Write-Host ("Requests: {0}. Output (private): {1}" -f $M.requests, $script:Cfg.OutDir)
}
#endregion

#region ---------- self-test ----------
function Invoke-WbSelfTest {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Several mock transport scriptblocks in this function declare -Method/-Uri/-Body to match the real transport signature at the call site, even when a specific mock body only needs one or two of them.')]
    param([string]$TplPath)
    $fails = New-WbList
    function Check([bool]$Cond, [string]$Name) { if ($Cond) { $script:stPass++ } else { $script:stFails.Add($Name); Write-Host "FAIL $Name" -ForegroundColor Red } }
    $script:stPass = 0; $script:stFails = $fails
    $tpl = Get-WbTemplate -Path $TplPath
    Check -Cond $tpl.Reviewed -Name 'template sha256 in reviewed allowlist'
    $guardFiles = New-WbList; $guardFiles.Add($tpl.Path)
    $sibling = if ($tpl.Path -match '-pt-br\.json$') { $tpl.Path -replace '-pt-br\.json$', '-en-us.json' } elseif ($tpl.Path -match '-en-us\.json$') { $tpl.Path -replace '-en-us\.json$', '-pt-br.json' } else { $null }
    if ($sibling -and (Test-Path -LiteralPath $sibling)) { $guardFiles.Add($sibling) }
    $guardHits = New-WbList
    foreach ($gf in $guardFiles) {
        $gj = if ($gf -eq $tpl.Path) { $tpl.Json } else { ConvertFrom-Json -InputObject ([System.IO.File]::ReadAllText($gf, [System.Text.Encoding]::UTF8).TrimStart([char]0xFEFF)) -AsHashtable -Depth 200 }
        foreach ($h in (Get-WbCrossScopeHit -Json $gj)) { $guardHits.Add([System.IO.Path]::GetFileName($gf) + ' ' + $h) }
    }
    Check -Cond ($guardHits.Count -eq 0) -Name ("no Logs query of the reviewed template(s) matches the cross-scope guard ($($guardFiles.Count) file(s)): " + (@($guardHits) -join '; '))
    $model = Get-WbModel -Template $tpl
    foreach ($k in $script:ExpectedInventory.Keys) { Check -Cond ($model.Counts[$k] -eq $script:ExpectedInventory[$k]) -Name "inventory $k = $($script:ExpectedInventory[$k]) (got $($model.Counts[$k]))" }
    Check -Cond ($model.Counts['Unsupported'] -eq 0) -Name 'no unsupported query types'
    Check -Cond ($model.Params.Contains('Aba') -and $model.Params['Aba'].Class -eq 'ui' -and @($model.Params.Values | Where-Object { $_.Name -like 'Secao*' -and $_.Class -eq 'ui' }).Count -eq 10) -Name 'portal tabs declare Aba and the 10 Secao* parameters as UI selectors'
    $capA = Remove-WbTemplateRowCap -Query "resources | order by id asc | take 1000"
    $capB = Remove-WbTemplateRowCap -Query "resources | take 1000 | project id"
    $capC = Remove-WbTemplateRowCap -Query "resources | take 100"
    $capD = Remove-WbTemplateRowCap -Query "resources | where name == 'x | take 1000'"
    Check -Cond ($capA.Removed -and $capA.Query -ceq 'resources | order by id asc' -and -not $capB.Removed -and -not $capC.Removed -and -not $capD.Removed) -Name '-Full removes only a final | take 1000'
    $capT = @($model.Units | Where-Object { $_.Kind -in @('ARG', 'Logs') -and -not $_.IsParam -and (Remove-WbTemplateRowCap -Query ([string]$_.Node.Content['query'])).Removed }).Count
    Check -Cond ($capT -gt 0) -Name "template grids with a final | take 1000 found ($capT)"
    # PrepareExcel pure helpers
    $pxCsv = ConvertFrom-PxCsv -Text ('"a","b"' + "`r`n" + '"1","x,""y""' + "`r`n" + 'z"' + "`r`n" + '"",""' + "`r`n") -Label 'selftest'
    Check -Cond ($pxCsv.Count -eq 3 -and $pxCsv[1][1] -ceq ('x,"y"' + "`r`n" + 'z') -and $pxCsv[2].Count -eq 2 -and $pxCsv[2][0] -eq '') -Name 'PrepareExcel CSV reader keeps quotes, commas, line breaks and empty fields'
    Check -Cond ((ConvertFrom-PxCsv -Text '' -Label 'selftest').Count -eq 0 -and (ConvertFrom-PxCsv -Text ('"only"' + "`n") -Label 'selftest')[0].Count -eq 1) -Name 'PrepareExcel CSV reader handles empty files and one column'
    $threw = $false; try { [void](ConvertFrom-PxCsv -Text ('"a","b"' + "`n" + '"1"x,"2"') -Label 'selftest') } catch { $threw = $true }; Check -Cond $threw -Name 'PrepareExcel CSV reader rejects malformed quoting'
    $pxWs = ConvertFrom-PxCsv -Text ('a,b,c' + "`r`n" + ' x ,"  y' + "`r`n" + 'z  ",' + "`r`n" + ',,') -Label 'selftest'
    Check -Cond ($pxWs.Count -eq 3 -and $pxWs[1][0] -ceq ' x ' -and $pxWs[1][1] -ceq ("  y`r`nz  ") -and $pxWs[1][2] -ceq '' -and $pxWs[2].Count -eq 3 -and ($pxWs[2] -join '|') -ceq '||') -Name 'PrepareExcel CSV reader keeps whitespace, CRLF inside quotes and trailing empty fields'
    foreach ($bad in @('"a,b', 'a"b,c', '"a"b,c', '"a",b"')) { $threw = $false; try { [void](ConvertFrom-PxCsv -Text $bad -Label 'selftest') } catch { $threw = $true }; Check -Cond $threw -Name "PrepareExcel CSV reader rejects malformed input: $bad" }
    $pxBig = ConvertFrom-PxCsv -Text ('"' + ('x' * 5000000) + '","' + ('y""' * 1000000) + '"' + "`n") -Label 'selftest'
    Check -Cond ($pxBig.Count -eq 1 -and $pxBig[0][0].Length -eq 5000000 -and $pxBig[0][1].Length -eq 2000000) -Name 'PrepareExcel CSV reader is linear on large quoted fields'
    Check -Cond ((Protect-PxCellText -Value '=1+1') -ceq "'=1+1" -and (Protect-PxCellText -Value "'a") -ceq "''a" -and (Protect-PxCellText -Value '@x') -ceq "'@x" -and (Protect-PxCellText -Value 'a=b') -ceq 'a=b' -and $null -eq (Protect-PxCellText -Value '')) -Name 'PrepareExcel prefixes only risky leading characters'
    $pxSave = (Get-Command Save-PxWorkbook).ScriptBlock.ToString()
    $pxA = [System.Collections.Generic.List[string[]]]::new(); $pxA.Add([string[]]@('a', 'b')); $pxA.Add([string[]]@('1', '2'))
    $pxB = [System.Collections.Generic.List[string[]]]::new(); $pxB.Add([string[]]@('B', 'c')); $pxB.Add([string[]]@('3', '4'))
    $pxJ = Join-PxExtraTable -Parts @(@{ Header = [string[]]@('a', 'b'); Csv = $pxA; File = 'f1'; Variant = ''; Selection = '' }, @{ Header = [string[]]@('B', 'c'); Csv = $pxB; File = 'f2'; Variant = 'v2'; Selection = 'Sel=x' })
    Check -Cond (($pxJ.Header -join ',') -ceq 'a,b,c,Variante,Selecao,ArquivoOrigem' -and $pxJ.Rows.Count -eq 2 -and (($pxJ.Rows[0] | ForEach-Object { [string]$_ }) -join '|') -ceq '1|2||||f1' -and (($pxJ.Rows[1] | ForEach-Object { [string]$_ }) -join '|') -ceq '|3|4|v2|Sel=x|f2') -Name 'PrepareExcel supplementary sheet: column union, then Variante, Selecao and ArquivoOrigem'
    $pxSel = [System.Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal); $pxSel['b'] = '2'; $pxSel['a'] = '/subscriptions/x'
    Check -Cond ((ConvertTo-PxSelectionText -Selection $pxSel) -ceq 'a=/subscriptions/x; b=2' -and (ConvertTo-PxSelectionText -Selection $null) -ceq '') -Name 'PrepareExcel selection text: sorted key=value pairs'
    $pxM = ConvertFrom-PxJsonText -Text '{"scope":{"tenant":"t1","subscriptions":["s1","s2"]},"options":{"period":"7d"},"runStartUtc":"2026-12-22T00:00:00Z","preflight":[{"check":"subscription","id":"s1","state":"Enabled","name":"Sub One"}]}' -Label 'selftest'
    $pxS = New-PxScopeTable -Manifest $pxM -Exporter '9.9.9' -Template 'tpl.json'
    $pxSv = @{}; foreach ($r in $pxS.Rows) { $pxSv[$r[0]] = $r[1] }
    Check -Cond (($pxS.Header -join ',') -ceq 'Campo,Valor,ArquivoOrigem' -and $pxSv['Subscriptions'] -ceq 's1, s2' -and $pxSv['Tenant'] -ceq 't1' -and $pxSv['Period'] -ceq '7d' -and $pxSv['Workspace'] -ceq '' -and $pxSv['Exporter'] -ceq '9.9.9' -and $pxSv['RunStartUtc'] -ceq '2026-12-22T00:00:00Z' -and $pxSv['SubscriptionName'] -ceq 'Sub One = /subscriptions/s1') -Name 'PrepareExcel Origem_Escopo reads the manifest scope and options (missing fields empty)'
    $pxScopeOptions = New-PxScopeTable -Manifest (ConvertFrom-PxJsonText -Text '{"options":{"full":true,"sampleRows":0}}') -Exporter '1.0.15' -Template 'mock'
    $pxScopeValues = @{}; foreach ($pr in $pxScopeOptions.Rows) { $pxScopeValues[$pr[0]] = $pr[1] }
    Check -Cond ($pxScopeValues['Full'] -ceq 'true' -and $pxScopeValues['SampleRows'] -ceq '0' -and $pxSv['Full'] -ceq '') -Name 'PrepareExcel records Full and SampleRows without inferring missing values'
    $pxLegacy = Get-PxExtraUnitIndex -Entries (ConvertFrom-PxJsonText -Text '[{"name":"priv_herdadas","variant":"v1"}]')
    $pxModern = Get-PxExtraUnitIndex -Entries (ConvertFrom-PxJsonText -Text '[{"name":"priv_herdadas","variant":"v1"},{"name":"herd","state":"blocked-selection-required"},{"name":"herd","variant":"v1","state":"ok"}]')
    Check -Cond ($pxLegacy['priv_herdadas'] -ceq 'Origem_Herdadas' -and $pxModern['herd'] -ceq 'Origem_Herdadas' -and -not $pxModern.ContainsKey('priv_herdadas')) -Name 'PrepareExcel maps legacy inherited variants without double counting modern Merge results'
    $pxCap = Get-PxTemplateRowCap -Entry (ConvertFrom-PxJsonText -Text '{"templateRowCapRemoved":1000}')
    Check -Cond ($pxCap -ceq '1000' -and (Get-PxTemplateRowCap -Entry (ConvertFrom-PxJsonText -Text '{"templateRowCapRemoved":null}')) -ceq '' -and (Get-PxTemplateRowCap -Entry (ConvertFrom-PxJsonText -Text '{}')) -ceq '') -Name 'PrepareExcel preserves the removed cap without inferring it for older manifests'
    $pxAuto = $pxSave.LastIndexOf('$xl.Calculation = -4105'); $pxManual = $pxSave.IndexOf('$xl.Calculation = -4135'); $pxSaveAs = $pxSave.IndexOf('$wb.SaveAs(')
    Check -Cond ($pxManual -ge 0 -and $pxAuto -gt $pxManual -and $pxSaveAs -gt $pxAuto -and $pxSave.Substring($pxAuto, $pxSaveAs - $pxAuto) -notmatch 'Calculation\s*=\s*-4135') -Name 'PrepareExcel saves the workbook in automatic calculation (-4105 set after the manual phase, before SaveAs)'
    $pxJson = ConvertFrom-PxJsonText -Text '{"a":[1,null,true,"2026-01-01T00:00:00Z"],"b":{}}' -Label 'selftest'
    Check -Cond ($pxJson['a'].Count -eq 4 -and $pxJson['a'][0] -ceq '1' -and $null -eq $pxJson['a'][1] -and $pxJson['a'][2] -eq $true -and $pxJson['a'][3] -ceq '2026-01-01T00:00:00Z' -and $pxJson['b'].Count -eq 0) -Name 'PrepareExcel JSON keeps raw numbers and date-like text'
    $threw = $false; try { [void](ConvertFrom-PxJsonText -Text '{"a":1,"a":2}' -Label 'selftest') } catch { $threw = $true }; Check -Cond $threw -Name 'PrepareExcel JSON rejects duplicate properties'
    $pxD = [System.Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal); $pxD['v'] = ''; $pxD['n'] = $null; $pxD['i'] = '5'; $pxD['s'] = 'x'; $pxD['b'] = $true
    Check -Cond ((Get-PxText -Dict $pxD -Key 'v' -Label 'selftest' -AllowNull -AllowEmpty) -ceq '' -and (Get-PxText -Dict $pxD -Key 'v' -Label 'selftest' -AllowEmpty) -ceq '' -and $null -eq (Get-PxText -Dict $pxD -Key 'n' -Label 'selftest' -AllowNull -AllowEmpty) -and (Get-PxText -Dict $pxD -Key 's' -Label 'selftest' -AllowNull -AllowEmpty) -ceq 'x') -Name 'PrepareExcel text accepts empty, null and text when explicitly allowed'
    $threw = $false; try { [void](Get-PxText -Dict $pxD -Key 'v' -Label 'selftest') } catch { $threw = $true }; Check -Cond $threw -Name 'PrepareExcel text rejects empty by default'
    $threw = $false; try { [void](Get-PxText -Dict $pxD -Key 'n' -Label 'selftest' -AllowEmpty) } catch { $threw = $true }; Check -Cond $threw -Name 'PrepareExcel text rejects null unless AllowNull'
    $threw = $false; try { [void](Get-PxText -Dict $pxD -Key 'missing' -Label 'selftest' -AllowNull -AllowEmpty) } catch { $threw = $true }; Check -Cond $threw -Name 'PrepareExcel text rejects a missing key even when empty or null is allowed'
    $threw = $false; try { [void](Get-PxText -Dict $pxD -Key 'b' -Label 'selftest' -AllowNull -AllowEmpty) } catch { $threw = $true }; Check -Cond $threw -Name 'PrepareExcel text rejects a wrong type even when empty or null is allowed'
    # JSONPath
    $doc = ConvertFrom-Json -InputObject '{"value":[{"name":"a","properties":{"logs":[{"category":"x"},{"category":"y"}]}},{"name":"b","properties":{"logs":[]}}],"properties":{"rows":[[1.5,"r1"],[2,"r2"]]}}' -AsHashtable
    Check -Cond ((Invoke-WbJsonPath -Root $doc -Path '$.value[*]').Count -eq 2) -Name 'jsonpath $.value[*]'
    Check -Cond ((Invoke-WbJsonPath -Root $doc -Path '$.value[*].properties.logs[*]').Count -eq 2) -Name 'jsonpath nested wildcard'
    $t = Convert-WbJsonPathTable -Root $doc -Settings @{ tablePath = '$.properties.rows[*]'; columns = @(@{ path = '$[0]'; columnid = 'c' }, @{ path = '$[1]'; columnid = 'r' }) }
    Check -Cond ($t.Count -eq 2 -and $t[1]['r'] -eq 'r2') -Name 'jsonpath index columns'
    $pages = ConvertFrom-Json -InputObject '[{"value":[{"eventTimestamp":"t1","caller":"c"}]},{"value":[{"eventTimestamp":"t2"}]}]' -AsHashtable
    Check -Cond ((Invoke-WbJsonPath -Root (, $pages) -Path '$..[?(@.eventTimestamp)]').Count -eq 2) -Name 'jsonpath recursive filter over pages'
    $threw = $false; try { [void](Split-WbJsonPath -Path '$.a[?(@.x>1)]') } catch { $threw = $true }; Check -Cond $threw -Name 'jsonpath rejects unsupported filter'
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
            # Advisor stays empty (empty-state coverage) except the retirement pair, which needs rows for the key chain.
            if ($q -match '^\s*advisorresources' -and $q -notmatch 'retirementFeatureName') { return (& $ok @{ data = @(); totalRecords = 0 }) }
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
            # SubDoPrincipal (v1.0.11): subscription with the most assignments of the selected principal.
            if ($q -match "project v=strcat\('/subscriptions/', subscriptionId\)") { return (& $ok @{ data = @(@{ v = "/subscriptions/$($T.Sub)" }); totalRecords = 1 }) }
            # Hidden date parameters (CustoDe, CustoAte, InicioPeriodo, HistFim, HistInicio) return one UTC timestamp.
            if ($q -match '^\s*resourcecontainers .*\| take 1 \| project v=') { return (& $ok @{ data = @(@{ v = '2026-12-16T17:00:00Z' }); totalRecords = 1 }) }
            $rid = "/subscriptions/$($T.Sub)/resourceGroups/rg1/providers/Microsoft.Storage/storageAccounts/st1"
            if ($q -match 'microsoft.keyvault/vaults') { $rid = "/subscriptions/$($T.Sub)/resourceGroups/rg1/providers/Microsoft.KeyVault/vaults/kv1" }
            elseif ($q -match 'microsoft.cognitiveservices/accounts') { $rid = "/subscriptions/$($T.Sub)/resourceGroups/rg1/providers/Microsoft.CognitiveServices/accounts/ai1" }
            elseif ($q -match 'microsoft.containerregistry') { $rid = "/subscriptions/$($T.Sub)/resourceGroups/rg1/providers/Microsoft.ContainerRegistry/registries/acr1" }
            elseif ($q -match 'userassignedidentities') { $rid = "/subscriptions/$($T.Sub)/resourceGroups/rg1/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id1" }
            if ($q -match '^\s*resourcecontainers') { $rid = "/subscriptions/$($T.Sub)" }
            $rows = @(); for ($i = 1; $i -le 12; $i++) {
                $rows += [ordered]@{ value = $rid; label = "row$i"; v = '2026-12-16T17:00:00Z'
                    Subscription = "/subscriptions/$($T.Sub)"; ResourceGroup = '(todos)'; Recurso = $rid; Verificacao = "Check $($i % 3)"; Area = 'A'; Familia = 'F'; Tatica = 'T'; Recomendacao = 'R'; Funcionalidade = 'X'; Chave = 'S | X | 2026-12-31 | A'; Situacao = 'S'; Principal = 'p1'; IPAddress = '10.0.0.1'; Tipo = 'k'; Plano = 'pl'; Cluster = 'aks1' }
            }
            return (& $ok @{ data = $rows; totalRecords = 12 })
        }
        if ($Method -eq 'POST' -and $u.Host -eq 'api.loganalytics.io') {
            $q = [string](ConvertFrom-Json -InputObject $Body -AsHashtable)['query']
            if ($q -match 'SigninLogs') { return @{ Status = 403; Content = '{"error":{"code":"InsufficientAccessError","message":"denied"}}' } }
            if ($q -eq 'mock-partial-logs') { return @{ Status = 200; Content = '{"tables":[{"columns":[{"name":"A"}],"rows":[["x"]]}],"error":{"code":"PartialError"}}' } }
            if ($q -eq 'mock-logs-reordered') { return @{ Status = 200; Content = '{"tables":[{"name":"PrimaryResult","columns":[{"name":"JobStatus","type":"string"},{"name":"Linhas","type":"long"}],"rows":[["Completed",5],["Failed",0]]}]}' } }
            if ($q -eq 'mock-logs-zero') { return @{ Status = 200; Content = '{"tables":[{"name":"PrimaryResult","columns":[{"name":"JobStatus","type":"string"},{"name":"Linhas","type":"long"}],"rows":[]}]}' } }
            if ($q -eq 'mock-logs-partial-zero') { return @{ Status = 200; Content = '{"tables":[{"name":"PrimaryResult","columns":[{"name":"Linhas","type":"long"}],"rows":[]}],"error":{"code":"PartialError"}}' } }
            if ($q -eq 'mock-logs-ragged') { return @{ Status = 200; Content = '{"tables":[{"name":"PrimaryResult","columns":[{"name":"JobStatus","type":"string"},{"name":"Linhas","type":"long"}],"rows":[["x"]]}]}' } }
            # sem-table, sem-column and fuzzy-missing: Log Analytics bodies captured from a lab workspace (GUIDs masked).
            # sem-other and partial-mixed are synthetic (other innererror; a PartialError with one non-missing-table detail).
            if ($q -eq 'mock-logs-sem-table') { return @{ Status = 400; Content = '{"error":{"message":"The request had some invalid properties","code":"BadArgumentError","correlationId":"<guid>","innererror":{"code":"SemanticError","message":"A semantic error occurred.","innererror":{"code":"SEM0100","message":"''take'' operator: Failed to resolve table or column expression named ''DeviceNetworkEvents''"}}}}' } }
            if ($q -eq 'mock-logs-fuzzy-unavailable') { return @{ Status = 400; Content = '{"error":{"code":"BadArgumentError","innererror":{"code":"SemanticError","message":"The fuzzy name ''AADRiskyServicePrincipals'' does not refer to any known or currently accessible table."}}}' } }
            if ($q -eq 'mock-logs-fuzzy-unavailable-partial') { return @{ Status = 200; Content = '{"tables":[{"name":"PrimaryResult","columns":[{"name":"Linhas","type":"long"}],"rows":[]}],"error":{"code":"PartialError","details":[{"innererror":{"message":"The fuzzy name ''AuditLogs'' does not refer to any known or currently accessible table.","severityName":"Warning"}}]}}' } }
            if ($q -eq 'mock-logs-sem-column') { return @{ Status = 400; Content = '{"error":{"message":"The request had some invalid properties","code":"BadArgumentError","correlationId":"<guid>","innererror":{"code":"SemanticError","message":"A semantic error occurred.","innererror":{"code":"SEM0100","message":"''project'' operator: Failed to resolve scalar expression named ''ColunaQueNaoExiste''"}}}}' } }
            if ($q -eq 'mock-logs-sem-other') { return @{ Status = 400; Content = '{"error":{"message":"The request had some invalid properties","code":"BadArgumentError","correlationId":"<guid>","innererror":{"code":"SemanticError","message":"A semantic error occurred.","innererror":{"code":"SEM0001","message":"Mock semantic error for workspace 00000000-0000-0000-0000-000000000000"}}}}' } }
            if ($q -eq 'mock-logs-fuzzy-missing') { return @{ Status = 200; Content = '{"tables":[{"name":"PrimaryResult","columns":[{"name":"Linhas","type":"long"}],"rows":[]}],"error":{"code":"PartialError","message":"There were some errors when processing your query.","details":[{"code":"EngineError","message":"Something went wrong processing your query on the server.","innererror":{"code":"-2133196790","message":"''union'' operator: Failed to resolve table expression named ''SentinelHealth''","severity":3,"severityName":"Warning"}}]}}' } }
            # fuzzy-where: shape of real responses where the operator that reads a missing table reports it (synthetic).
            if ($q -eq 'mock-logs-fuzzy-where') { return @{ Status = 200; Content = '{"tables":[{"name":"PrimaryResult","columns":[{"name":"Linhas","type":"long"}],"rows":[]}],"error":{"code":"PartialError","message":"There were some errors when processing your query.","details":[{"code":"EngineError","message":"Something went wrong processing your query on the server.","innererror":{"code":"-2133196790","message":"''where'' operator: Failed to resolve table or column expression named ''SecurityIncident''","severity":3,"severityName":"Warning"}},{"code":"EngineError","message":"Something went wrong processing your query on the server.","innererror":{"code":"-2133196790","message":"''union'' operator: Failed to resolve table expression named ''SentinelHealth''","severity":3,"severityName":"Warning"}}]}}' } }
            if ($q -eq 'mock-logs-partial-mixed') { return @{ Status = 200; Content = '{"tables":[{"name":"PrimaryResult","columns":[{"name":"Linhas","type":"long"}],"rows":[[3]]}],"error":{"code":"PartialError","message":"There were some errors when processing your query.","details":[{"code":"EngineError","message":"Something went wrong processing your query on the server.","innererror":{"code":"MockEngineError","message":"Mock engine error (not a missing table).","severity":2,"severityName":"Error"}},{"code":"EngineError","message":"Something went wrong processing your query on the server.","innererror":{"code":"-2133196790","message":"''union'' operator: Failed to resolve table expression named ''SentinelHealth''","severity":3,"severityName":"Warning"}}]}}' } }
            if ($q -eq 'mock-logs-two-tables') { return @{ Status = 200; Content = '{"tables":[{"name":"Other","columns":[{"name":"Z","type":"string"}],"rows":[["z"]]},{"name":"PrimaryResult","columns":[{"name":"Linhas","type":"long"}],"rows":[[7]]}]}' } }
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
    Initialize-WbConfig -Mode 'Execute'
    $script:WaitScaleMs = 1
    $script:Cfg.AckCloudShell = $true
    Assert-WbScopeArgument -Model $model
    $script:Cfg.OutDir = Assert-WbOutputDirectory -Dir $outDir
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
    foreach ($pc in $policyCases) { $threw = $false; try { [void](Assert-WbRequestAllowed -Method $pc[0] -Uri $pc[1] -Body '{}') } catch { $threw = $true }; Check -Cond $threw -Name "policy refuses $($pc[0]) $($pc[1])" }
    $threw = $false; try { [void](Assert-WbRequestAllowed -Method 'POST' -Uri 'https://management.azure.com/providers/Microsoft.ResourceGraph/resources?api-version=2024-04-01' -Body '{"query":"resources","managementGroups":["mg-test"]}') } catch { $threw = $true }; Check -Cond $threw -Name 'policy refuses ARG managementGroups scope'
    $threw = $false; try { [void](Assert-WbRequestAllowed -Method 'POST' -Uri 'https://management.azure.com/providers/Microsoft.ResourceGraph/resources?api-version=2024-04-01' -Body '{"query":"resources"}') } catch { $threw = $true }; Check -Cond $threw -Name 'policy refuses ARG tenant scope'
    Check -Cond ((Assert-WbRequestAllowed -Method 'POST' -Uri 'https://management.azure.com/providers/Microsoft.ResourceGraph/resources?api-version=2024-04-01' -Body ('{"query":"resources","subscriptions":["' + $sub + '"]}')) -eq 'arg') -Name 'policy allows ARG on allowlist'
    Check -Cond ((Assert-WbRequestAllowed -Method 'POST' -Uri ("https://api.loganalytics.io/v1/workspaces/$cid/query") -Body '{}') -eq 'logs') -Name 'policy allows verified workspace'
    Check -Cond ($null -ne (Test-WbSelectionValue -Model $model -Name 'Sel_tatica' -Value "x' or 1==1")) -Name 'selection rejects quote injection'
    Check -Cond ($null -ne (Test-WbSelectionValue -Model $model -Name 'KeyVaultSel' -Value "/subscriptions/$other/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv")) -Name 'selection rejects out-of-scope ARM ID'
    Check -Cond ($null -ne (Test-WbSelectionValue -Model $model -Name 'KeyVaultSel' -Value "/subscriptions/$sub/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/s")) -Name 'selection rejects wrong resource type'
    Check -Cond ($null -eq (Test-WbSelectionValue -Model $model -Name 'KeyVaultSel' -Value "/subscriptions/$sub/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv")) -Name 'selection accepts in-scope vault'
    Check -Cond ($null -ne (Test-WbOverride -Model $model -Name 'Subscription' -Value 'x')) -Name 'override refuses scope parameter'
    Check -Cond ($null -ne (Test-WbOverride -Model $model -Name 'JanelaBase' -Value '999d')) -Name 'override refuses value outside jsonData'
    Check -Cond ($null -ne (Test-WbOverride -Model $model -Name 'FontePlano' -Value 'invalid')) -Name 'evidence-source override refuses non-template values'
    Check -Cond ($null -ne (Test-WbOverride -Model $model -Name 'FontePlano' -Value @('rede', 'rbac'))) -Name 'evidence-source override requires one value'
    Check -Cond ($null -eq (Test-WbOverride -Model $model -Name 'FontePlano' -Value 'rede')) -Name 'evidence-source override accepts template value'
    # mock execute
    $pre = Invoke-WbPreflight -Model $model
    $entries = Invoke-WbRun -Model $model
    $m = Write-WbManifest -Template $tpl -Model $model -Entries $entries -Pre @()
    Check -Cond (@($entries | Where-Object { $_.state -eq 'error-internal' }).Count -eq 0) -Name ("no internal errors: " + ((@($entries | Where-Object { $_.state -eq 'error-internal' }) | Select-Object -First 3 | ForEach-Object { "$($_.name): $($_.reason)" }) -join ' | '))
    Check -Cond (@($entries | Where-Object { $_.state -eq 'blocked-policy' }).Count -eq 0) -Name ("no policy violations from template requests: " + ((@($entries | Where-Object { $_.state -eq 'blocked-policy' }) | Select-Object -First 3 | ForEach-Object { "$($_.name): $($_.reason)" }) -join ' | '))
    Check -Cond (@($entries | Where-Object { $_.state -eq 'ok' -and $_.kind -eq 'ARG' }).Count -gt 150) -Name 'most ARG units ok in mock'
    Check -Cond (@($entries | Where-Object { $_.state -eq 'empty' }).Count -gt 0) -Name 'empty state present'
    Check -Cond (@($entries | Where-Object { $_.state -eq 'denied' -and $_.kind -eq 'Logs' }).Count -gt 0) -Name 'denied state present for Logs'
    Check -Cond (@($entries | Where-Object { $_.clippedAfterFetch -and $_.rowsWritten -le 2 -and $_.rowsFetched -gt $_.rowsWritten }).Count -gt 0) -Name 'sample clipping distinct from fetch'
    $sources = @($entries | Where-Object { $_.evidenceSource -and $_.request -eq 'POST ARG' -and $_.scope -eq 'subscriptions:1' } | ForEach-Object { $_.evidenceSource } | Sort-Object -Unique)
    Check -Cond ($sources.Count -eq 9) -Name 'all nine evidence branches execute against the same explicit subscription'
    Check -Cond (@($entries | Where-Object { $_.name -eq 'dados_guardrails' -and $_.state -eq 'ok' -and $_.rowsFetched -eq 1 }).Count -eq 1) -Name 'Guardrails grid exports one mock finding'
    Check -Cond (@($entries | Where-Object { $_.name -eq 'N_guardrails' -and $_.state -eq 'ok' -and $_.rowsFetched -eq 1 }).Count -eq 1) -Name 'Guardrails count exports one scalar mock row'
    $script:Cfg.Mode = 'Plan'
    $script:Cfg.Overrides['FontePlano'] = 'rede'
    $onlyRede = @(Invoke-WbRun -Model $model | Where-Object { $_.evidenceSource })
    Check -Cond ($onlyRede.Count -eq 9 -and @($onlyRede | Where-Object { $_.evidenceSource -eq 'rede' -and $_.state -eq 'planned' }).Count -eq 1 -and
        @($onlyRede | Where-Object { $_.state -eq 'skipped-hidden-in-this-state' }).Count -eq 8) -Name 'explicit evidence source narrows one branch; other eight are reported'
    [void]$script:Cfg.Overrides.Remove('FontePlano')
    $script:Cfg.Mode = 'Execute'
    $normalMaxRows = $script:Cfg.MaxRows
    $script:Cfg.MaxRows = 2
    $paged = Invoke-WbArg -Req @{ Hash = 'mock-page-complete'; Query = 'mock-page-complete'; Subs = @($sub) }
    Check -Cond ($paged.Pages -eq 2 -and $paged.Rows.Count -eq 2 -and -not $paged.SourceTruncated) -Name 'ARG complete continuation is not partial'
    $laterError = Invoke-WbArg -Req @{ Hash = 'mock-page-error'; Query = 'mock-page-error'; Subs = @($sub) }
    Check -Cond ($laterError.State -eq 'partial' -and $laterError.Rows.Count -eq 1 -and $laterError.SourceTruncated) -Name 'ARG keeps rows when a later page fails'
    $script:Cfg.MaxRows = 1
    $capped = Invoke-WbArg -Req @{ Hash = 'mock-page-cap'; Query = 'mock-page-cap'; Subs = @($sub) }
    Check -Cond ($capped.Pages -eq 1 -and $capped.Rows.Count -eq 1 -and $capped.SourceTruncated) -Name 'ARG stops at MaxRows and records truncation'
    $script:Cfg.MaxRows = $normalMaxRows
    Check -Cond (@($entries | Where-Object { $_.name -eq 'iacusto_mg' -and $_.state -eq 'blocked-scope-widening' }).Count -eq 1) -Name 'MG cost query blocked without -AllowManagementGroupScope'
    Check -Cond (@($entries | Where-Object { $_.variant }).Count -gt 0) -Name 'selection variants executed'
    Check -Cond (@($entries | Where-Object { $_.name -eq 'n0' -and $_.variant -and $_.pages -eq 2 }).Count -ge 1) -Name 'GETARRAY follows same-path nextLink'
    $lockDiag = (@($entries | Where-Object { $_.name -in @('LockSubscription', 'LockSubscriptionValidated', 'm8_3_locks') } | ForEach-Object { "$($_.name)[$($_.variant)]=$($_.state) $($_.reason) $($_.request)" }) -join ' | ')
    Check -Cond (@($entries | Where-Object { $_.name -eq 'm8_3_locks' -and $_.variant -and $_.state -eq 'ok' }).Count -ge 1) -Name ('derived selection (locks) resolved through variant: ' + $lockDiag)
    Check -Cond (@($entries | Where-Object { $_.name -eq 'm8_3_locks' -and -not $_.variant -and $_.state -eq 'blocked-selection-required' -and -not $_.request }).Count -eq 1) -Name ('locks template default (__nenhuma__) sends no ARM request: ' + $lockDiag)
    $lockReq = @($entries | Where-Object { $_.name -eq 'm8_3_locks' -and $_.request } | ForEach-Object { $_.request })
    Check -Cond ($lockReq.Count -ge 1 -and @($lockReq | Where-Object { $_ -notlike "GET /subscriptions/$sub/providers/Microsoft.Authorization/locks[?]*" }).Count -eq 0) -Name ('locks ARM GET only on the allowlisted subscription: ' + ($lockReq -join ' | '))
    Check -Cond (@($script:RequestLog | Where-Object { $_.path -like '*/providers/Microsoft.Authorization/locks' -and $_.path -ne "/subscriptions/$sub/providers/Microsoft.Authorization/locks" }).Count -eq 0) -Name 'no locks request outside the allowlist'
    Check -Cond ($null -ne (Test-WbSelectionValue -Model $model -Name 'LockSubscriptionValidated' -Value "/subscriptions/$other") -and $null -ne (Test-WbSelectionValue -Model $model -Name 'LockSubscriptionValidated' -Value '__nenhuma__') -and $null -eq (Test-WbSelectionValue -Model $model -Name 'LockSubscriptionValidated' -Value "/subscriptions/$sub")) -Name 'locks subscription accepts only the allowlist'
    # v1.0.9: portal-only inherited-assignment grid; shared Sel_privsub keeps "*" valid for priv/priv_tot
    $poNames = @($model.Units | Where-Object { -not $_.IsParam -and $script:PortalOnlyUnits.ContainsKey($_.Name) } | ForEach-Object { $_.Name })
    if ($tpl.Identity -and [version]$tpl.Identity.Release -ge [version]'1.0.9') {
        $poUnit = $model.Units | Where-Object { $_.Name -eq 'priv_herdadas' } | Select-Object -First 1
        $poDef = if ($poUnit) { [string]$poUnit.Node.Content['query'] | ConvertFrom-Json -AsHashtable -Depth 50 } else { $null }
        Check -Cond ($poNames.Count -eq 0 -and $poUnit.Kind -eq 'ARM' -and [string]$poDef['method'] -ceq 'GET' -and [string]$poDef['path'] -ceq '{Sel_privsub}/providers/Microsoft.Authorization/roleAssignments' -and @($poDef['urlParams'] | Where-Object { $_['key'] -eq '$filter' -and $_['value'] -eq 'atScope()' }).Count -eq 1) -Name 'inherited grid is the atScope() role-assignment GET on the selected subscription and is no longer portal-only'
        Check -Cond (-not $model.ArmIdParams.Contains('Sel_privsub') -and $model.SelectionDriven.Contains('Sel_privsub')) -Name 'Sel_privsub stays a non-ARM-ID selection (shared "*" of priv/priv_tot)'
        $herdOn = [version]$tpl.Identity.Release -ge [version]'1.0.13'
        $poE = @($entries | Where-Object { $_.name -eq $(if ($herdOn) { 'herd' } else { 'priv_herdadas' }) })
        Check -Cond (@($poE | Where-Object { -not $_.variant -and $_.state -eq 'blocked-selection-required' -and -not $_.request }).Count -eq 1 -and @($poE | Where-Object { $_.variant -and $_.state -in @('ok', 'empty') -and ($_.request -like "GET /subscriptions/$sub/providers/Microsoft.Authorization/roleAssignments?*" -or $_.request -ceq 'MERGE priv_herdadas + herd_nomes') }).Count -ge 1) -Name ('inherited grid runs only for a selected allowlisted subscription: ' + (@($poE | ForEach-Object { "$($_.variant) $($_.state) $($_.request)" }) -join ' | '))
        Check -Cond (@($script:RequestLog | Where-Object { $_.path -like '*/providers/Microsoft.Authorization/role*' -and $_.path -notlike "/subscriptions/$sub/*" }).Count -eq 0) -Name 'role assignment, schedule and definition reads only on the allowlisted subscription path'
        Check -Cond (@($entries | Where-Object { $_.name -in @('priv', 'priv_tot') -and -not $_.variant -and $_.state -eq 'ok' }).Count -eq 2) -Name ('priv and priv_tot run with the "*" default as in v1.0.8: ' + (@($entries | Where-Object { $_.name -in @('priv', 'priv_tot') } | ForEach-Object { "$($_.name)=$($_.state) $($_.reason)" }) -join ' | '))
        $ancE = @($entries | Where-Object { $_.name -eq 'priv_ancestrais' })
        Check -Cond (@($ancE | Where-Object { -not $_.variant -and $_.state -eq 'blocked-selection-required' -and -not $_.request }).Count -eq 1 -and @($ancE | Where-Object { $_.variant -and $_.state -eq 'ok' -and $_.scope -eq 'subscriptions:1' -and $_.parity -eq 'auto-unambiguous-selection' }).Count -eq 1) -Name ('ancestor grid runs only on the selected allowlisted subscription (ARG): ' + (@($ancE | ForEach-Object { "$($_.variant)=$($_.state) $($_.parity) $($_.scope)" }) -join ' | '))
        $ancU = $model.Units | Where-Object { $_.Name -eq 'priv_ancestrais' } | Select-Object -First 1
        $bucket = [string](@($ancU.Node.Conds | Where-Object { $_['parameterName'] -eq 'Sel_privsub' -and [string]$_['value'] -ne '*' }) | Select-Object -First 1)['value']
        $sb = New-WbState; Set-WbValue -State $sb -Name 'Sel_privsub' -Raw $bucket -Status 'resolved' -Source 'override'
        $ss = New-WbState; Set-WbValue -State $ss -Name 'Sel_privsub' -Raw '*' -Status 'resolved' -Source 'default'
        Check -Cond ($bucket -and (Resolve-WbUnit -Model $model -State $sb -Unit $ancU).State -eq 'not-applicable-selection' -and (Resolve-WbUnit -Model $model -State $ss -Unit $ancU).State -eq 'needs-selection') -Name 'ancestor grid is not run for the management-group/root bucket or for "*"'
        $sp = New-WbState; Set-WbValue -State $sp -Name 'Sel_privsub' -Raw "/subscriptions/$sub" -Status 'resolved' -Source 'override'
        $nBefore = $script:RequestCount
        if ($herdOn) {
            $hdReq = Build-WbRequest -Model $model -Unit ($model.Units | Where-Object { $_.Name -eq 'herd' } | Select-Object -First 1) -Resolved @{ Values = @{ Sel_privsub = "/subscriptions/$sub"; RolesEmUso = '8e3af657-a8ff-443c-a75c-2fe8c4bcb635' } }
            Check -Cond ($hdReq.Type -eq 'Merge' -and $hdReq.Left.Req.Type -eq 'ARM' -and $hdReq.Left.Req.Uri -like "*/subscriptions/$sub/providers/Microsoft.Authorization/roleAssignments?*" -and $hdReq.Right.Req.Type -eq 'ARM' -and $hdReq.Right.Req.Uri -like "*/subscriptions/$sub/providers/Microsoft.Authorization/roleDefinitions?*") -Name ('inherited grid (v1.0.13) merges the atScope GET with the role definitions GET, both on the explicit allowlisted subscription: ' + [string]$hdReq.Error + ' ' + [string]$hdReq.Reason)
        }
        else {
            $poRun = Invoke-WbUnit -Model $model -State $sp -Unit $poUnit -Variant $null -Selection $null
            Check -Cond ($poRun.Entry.state -in @('ok', 'empty') -and $script:RequestCount -eq $nBefore + 1 -and $poRun.Entry.request -like "GET /subscriptions/$sub/providers/Microsoft.Authorization/roleAssignments?*") -Name 'inherited grid sends one GET on the explicit allowlisted subscription'
        }
        Check -Cond ($null -eq (Test-WbOverride -Model $model -Name 'Sel_privsub' -Value "/subscriptions/$sub") -and $null -ne (Test-WbOverride -Model $model -Name 'Sel_privsub' -Value "/subscriptions/$sub"" or 1==1")) -Name 'Sel_privsub override accepts a subscription ID and refuses quote injection'
    }
    else { Check -Cond ($poNames.Count -eq 0) -Name 'no portal-only unit in templates before v1.0.9' }
    # v1.0.10: role names; the tenant-scope lookup of the template is served per allowlisted subscription
    $rnPd = $model.Params[$script:RoleNameParam]; $ruPd = $model.Params[$script:RoleUsedParam]
    if ($tpl.Identity -and [version]$tpl.Identity.Release -ge [version]'1.0.10') {
        $rnDef = [string]$rnPd.Def['query'] | ConvertFrom-Json -AsHashtable -Depth 50
        Check -Cond ($ruPd.Class -eq 'derived' -and [int]$ruPd.Def['queryType'] -eq 1 -and (@($ruPd.Def['crossComponentResources']) -join ',') -ceq '{Subscription}' -and $rnPd.Class -eq 'derived' -and [int]$rnPd.Def['queryType'] -eq 12 -and
            [string]$rnDef['method'] -ceq 'POST' -and [string]$rnDef['path'] -ceq '/providers/Microsoft.ResourceGraph/resources' -and -not (ConvertFrom-Json -InputObject ([string]$rnDef['data']) -AsHashtable).Contains('subscriptions') -and @($rnPd.QueryTokens) -contains $script:RoleUsedParam) -Name 'v1.0.10 role-name parameters: GUIDs in use from ARG on {Subscription}; names from a tenant-scope Resource Graph POST in the template'
        $rnE = @($entries | Where-Object { $_.name -eq $script:RoleNameParam })
        $rnLog = @($script:RequestLog | Where-Object { $_.path -like '*/providers/Microsoft.Authorization/roleDefinitions' })
        Check -Cond ($rnE.Count -eq 1 -and $rnE[0].state -eq 'ok' -and $rnE[0].parity -eq 'scoped-variant' -and $rnE[0].request -ceq 'GET roleDefinitions x1' -and $rnLog.Count -ge 1 -and @($rnLog | Where-Object { $_.method -ne 'GET' -or $_.path -ne "/subscriptions/$sub/providers/Microsoft.Authorization/roleDefinitions" }).Count -eq 0) -Name ('role-name lookup runs as GET roleDefinitions on the allowlisted subscription only (the policy gate refuses tenant-scope Resource Graph): ' + (@($rnE | ForEach-Object { "$($_.state) $($_.parity) $($_.request) $($_.reason)" }) -join ' | '))
        $rnUnits = @('int3', 'spr', 'spr_at', 'p3_tot', 'p3', 'pnf', 'pnf_at', 'o9_tot', 'o9', 'spr_rbac_patterns')
        $rnBad = @($entries | Where-Object { $_.name -in $rnUnits -and ($_.state -in @('blocked-dependency', 'blocked-unresolved-token', 'error-internal', 'blocked-unsupported') -or ($_.reason -and $_.reason -match $script:RoleNameParam)) })
        Check -Cond (@($entries | Where-Object { $_.name -in $rnUnits }).Count -ge 10 -and $rnBad.Count -eq 0 -and @($entries | Where-Object { $_.name -eq 'pnf' -and -not $_.variant -and $_.state -eq 'ok' }).Count -eq 1) -Name ('role-name grids resolve NomesPapeis (no dependency or token block): ' + (@($rnBad | ForEach-Object { "$($_.name)=$($_.state) $($_.reason)" }) -join ' | '))
        $g1 = 'acdd72a7-3385-48ef-bd42-f606fba81ae7'; $g2 = '11111111-0000-4000-8000-0000000000a1'
        $rs = New-WbState; $rs.Values[$script:RoleUsedParam] = @{ Raw = "none,$g1,x' or 1==1,$($g2.ToUpperInvariant()),$g1"; Status = 'resolved'; Source = 'query' }
        $rq = Build-WbRoleNameRequest -Content $rnPd.Def -Resolved @{ Values = @{ $script:RoleUsedParam = [string]$rs.Values[$script:RoleUsedParam].Raw } }
        $savedRn = $script:MockTransport; $rnSeen = New-WbList
        $script:MockTransport = { param($Method, $Uri, $Body) $rnSeen.Add("$Method $Uri"); return @{ Status = 200; Content = (ConvertTo-Json -Depth 10 -Compress -InputObject @{ value = @(
                        @{ name = $g1; properties = @{ roleName = 'Reader' } }, @{ name = $g2; properties = @{ roleName = "Team's ""Ops"" \ role" } }, @{ name = $g2; properties = @{ roleName = 'Ops B' } },
                        @{ name = '22222222-0000-4000-8000-0000000000b2'; properties = @{ roleName = 'Not in use' } }) }) } }.GetNewClosure()
        $rr = Invoke-WbRoleName -Req $rq
        $want = '{"' + $g2 + '":["Team' + [char]0x2019 + 's ' + [char]0x201D + 'Ops' + [char]0x201D + ' / role","Ops B"],"' + $g1 + '":["Reader"]}'
        Check -Cond ($rq.Type -eq 'RoleNames' -and (@($rq.Guids) -join ',') -ceq "$g1,$g2" -and $rq.Note -match '1 non-GUID value' -and $rr.State -eq 'ok' -and $rr.Rows.Count -eq 1 -and [string]$rr.Rows[0]['m'] -ceq $want -and $rnSeen.Count -eq 1 -and $rnSeen[0] -ceq "GET https://management.azure.com/subscriptions/$sub/providers/Microsoft.Authorization/roleDefinitions?api-version=2022-04-01") -Name ('role-name value: GUIDs only filter, quotes and backslash replaced, ambiguous kept, unused omitted: ' + [string]$rr.Rows[0]['m'] + ' ' + ($rnSeen -join ' | '))
        $script:MockTransport = { param($Method, $Uri, $Body) return @{ Status = 403; Content = '{"error":{"code":"AuthorizationFailed","message":"denied"}}' } }
        $rd = Invoke-WbRoleName -Req $rq
        $script:MockTransport = $savedRn
        Check -Cond ($rd.State -eq 'denied' -and $rd.Rows.Count -eq 0 -and $rd.Reason -like 'role definitions not read:*') -Name ('role-name lookup denied on every subscription leaves no value (grids report the dependency): ' + $rd.State + ' ' + $rd.Reason)
    }
    else { Check -Cond ($null -eq $rnPd -and $null -eq $ruPd) -Name 'no role-name lookup parameters in templates before v1.0.10' }
    # v1.0.11: PIM, self-assignments, data-plane roles and the per-identity merge
    if ($tpl.Identity -and [version]$tpl.Identity.Release -ge [version]'1.0.11') {
        $pdE = @($entries | Where-Object { $_.name -eq 'PermDados' })
        Check -Cond ($pdE.Count -eq 1 -and $pdE[0].state -eq 'ok' -and $pdE[0].parity -eq 'scoped-variant' -and $pdE[0].request -ceq 'GET roleDefinitions x1') -Name ('PermDados is read per allowlisted subscription: ' + (@($pdE | ForEach-Object { "$($_.state) $($_.parity) $($_.request) $($_.reason)" }) -join ' | '))
        Check -Cond ((@(Get-WbDataActionCount -Actions @('Microsoft.Storage/x/blobs/read', 'Microsoft.Storage/x/blobs/write', 'Microsoft.Compute/virtualMachines/login/action', 'Microsoft.KeyVault/vaults/secrets/*', 'Microsoft.X/*/read')) -join ',') -ceq '2,1,2') -Name 'data-action counts follow the template rule (write/delete, other actions, read)'
        $pimE = @($entries | Where-Object { $_.name -in @('pim0', 'pim_ativ') -and $_.variant })
        Check -Cond (@($pimE | Where-Object { $_.state -in @('ok', 'empty') -and $_.request -like "GET /subscriptions/$sub/providers/Microsoft.Authorization/role*ScheduleInstances?*" }).Count -ge 2) -Name ('PIM eligible and active grids run per selected allowlisted subscription: ' + (@($pimE | ForEach-Object { "$($_.name) $($_.state) $($_.request)" }) -join ' | '))
        Check -Cond (@($entries | Where-Object { $_.name -in @('auto', 'dados') -and -not $_.variant -and $_.state -in @('ok', 'empty') }).Count -eq 2) -Name 'self-assignment and data-plane grids run'
        $idvE = @($entries | Where-Object { $_.name -eq 'idv' -and $_.variant })
        Check -Cond ($model.Counts['Merge'] -ge 1 -and @($idvE | Where-Object { $_.state -in @('ok', 'empty') -and $_.request -ceq 'MERGE idv_atrib + idv_nomes' -and $_.scope -eq 'merge' }).Count -ge 1) -Name ('per-identity merge runs both sources and joins them: ' + (@($entries | Where-Object { $_.name -like 'idv*' } | ForEach-Object { "$($_.name)[$($_.variant)]=$($_.state) $($_.request) $($_.reason)" }) -join ' | '))
        $dupE = @($entries | Group-Object { "$($_.id)|$($_.variant)" } | Where-Object Count -gt 1 | ForEach-Object { $_.Name + ' ' + $_.Group[0].name })
        Check -Cond ($dupE.Count -eq 0) -Name ('derived parameters shared by several selection panels are recorded once per id and variant: ' + ($dupE -join ', '))
        $mreq = @{ Left = @{ Unit = @{ Name = 'L' } }; Right = @{ Unit = @{ Name = 'R' } }; LeftColumn = 'Papel'; RightColumn = 'rid'
            Project = @(@{ originalName = '[L].Escopo'; mergedName = 'Escopo' }, @{ originalName = '[R].Funcao'; mergedName = 'Funcao' }) }
        $ls = New-WbList; $ls.Add([ordered]@{ Escopo = '/x'; Papel = '/p/a' }); $ls.Add([ordered]@{ Escopo = '/y'; Papel = '/p/b' })
        $rs = New-WbList; $rs.Add([ordered]@{ rid = '/p/a'; Funcao = 'Reader' })
        $j = @{}; foreach ($row in $rs) { $j[[string]$row['rid']] = $row }
        $out = foreach ($row in $ls) { $h = $j[[string]$row['Papel']]; [ordered]@{ Escopo = $row['Escopo']; Funcao = $(if ($h) { $h['Funcao'] } else { $null }) } }
        Check -Cond ((@($out | ForEach-Object { "$($_.Escopo)=$($_.Funcao)" }) -join ',') -ceq '/x=Reader,/y=') -Name 'left outer merge keeps unmatched rows with an empty role name'
        if ([version]$tpl.Identity.Release -ge [version]'1.0.13') {
            $apU = $model.Units | Where-Object { $_.Name -eq 'apid' } | Select-Object -First 1; $kvU = $model.Units | Where-Object { $_.Name -eq 'e3' } | Select-Object -First 1
            if ([version]$tpl.Identity.Release -ge [version]'1.0.14') {
                $dq = (@($model.Units | Where-Object { $_.Name -like 'dados_*' } | ForEach-Object { [string]$_.Node.Content['query'] }) -join ' ')
                Check -Cond ($dq -notmatch "'Identidade'|'Seguran\u00e7a'|Crit\u00e9rio local do plano" -and $dq -match "EquipeSugerida='Identity'") -Name 'v1.0.14 Plan data: one team vocabulary (Identity, Security) and criterion text in both editions'
            }
            Check -Cond ([string]$apU.Node.Content['query'] -match 'entryPointEntityInternalId' -and [string]$apU.Node.Content['query'] -match 'PontoEntrada' -and [string]$kvU.Node.Content['query'] -match 'managedhsms' -and @($model.Units | Where-Object { $_.Name -in @('kvap', 'herd', 'herd_nomes') }).Count -eq 3) -Name 'v1.0.13 grids: attack-path entry and target, Managed HSM in the Key Vault grid, access policies and the inherited Merge'
        }
        $pxMissing = @($script:PxExtraSheets.Values | Where-Object { $n = $_; -not ($model.Units | Where-Object { -not $_.IsParam -and $_.Name -ceq $n }) })
        Check -Cond ($pxMissing.Count -eq 0) -Name ('every supplementary Excel grid exists in the template: ' + ($pxMissing -join ', '))
    }
    else { Check -Cond ($model.Counts['Merge'] -eq 0) -Name 'no Merge item in templates before v1.0.11' }
    Check -Cond (@($script:RequestLog | Where-Object { $_.method -ne 'GET' -and $_.target -notin @('arg', 'logs', 'cost') }).Count -eq 0) -Name 'only exact POST targets used'
    Check -Cond (Test-Path -LiteralPath (Join-Path $script:Cfg.OutDir 'manifest.json')) -Name 'manifest written'
    Check -Cond (Test-Path -LiteralPath (Join-Path $script:Cfg.OutDir 'summary.csv')) -Name 'summary written'
    $leftover = @($entries | Where-Object { $_.state -like 'blocked-unresolved*' })
    Check -Cond ($leftover.Count -eq 0) -Name ("no unresolved tokens: " + (($leftover | Select-Object -First 5 | ForEach-Object { "$($_.name): $($_.reason)" }) -join ' | '))
    # v1.0.3: AI cost previous month (Custom), hidden date parameters, shared exports, retirement key, AI lifecycle
    $pcVals = @(Get-WbJsonDataValue -Pd $model.Params['PeriodoCusto'])
    Check -Cond (($pcVals -join ',') -ceq 'MonthToDate,PreviousMonth,WeekToDate') -Name 'PeriodoCusto offers MonthToDate, PreviousMonth and WeekToDate (TheLastMonth removed)'
    Check -Cond ($model.Params.Contains('CustoDe') -and $model.Params['CustoDe'].Class -eq 'derived' -and $model.Params.Contains('CustoAte') -and $model.Params['CustoAte'].Class -eq 'derived') -Name 'cost date parameters are derived ARG parameters'
    Check -Cond (@($entries | Where-Object { $_.name -in @('CustoDe', 'CustoAte') -and -not $_.variant -and $_.state -eq 'ok' }).Count -eq 2) -Name 'cost date parameters resolve in the mock run'
    Check -Cond (@($entries | Where-Object { $_.name -like '*_mesant' -and -not $_.variant -and $_.state -eq 'skipped-hidden-in-this-state' }).Count -eq 3) -Name 'previous-month cost twins are hidden with the default PeriodoCusto'
    $twin = $model.Units | Where-Object { $_.Name -eq 'iacusto_mesant' } | Select-Object -First 1
    $tReq = Build-WbRequest -Model $model -Unit $twin -Resolved @{ Values = @{ SelSubIA = "/subscriptions/$sub"; CustoDe = '2026-11-01T00:00:00Z'; CustoAte = '2026-11-30T23:59:59Z' } }
    Check -Cond ($tReq.Type -eq 'ARM' -and $tReq.Method -eq 'POST' -and $tReq.Body -match '"timeframe":"Custom"' -and $tReq.Body -match '"timePeriod":\{"from":"2026-11-01T00:00:00Z","to":"2026-11-30T23:59:59Z"\}' -and $tReq.Body -notmatch 'TheLastMonth') -Name ('previous-month cost twin sends timeframe Custom with the computed dates: ' + $tReq.Body)
    $mReq = Build-WbRequest -Model $model -Unit ($model.Units | Where-Object { $_.Name -eq 'iacusto' } | Select-Object -First 1) -Resolved @{ Values = @{ SelSubIA = "/subscriptions/$sub"; PeriodoCusto = 'MonthToDate' } }
    Check -Cond ($mReq.Body -match '"timeframe":"MonthToDate"' -and $mReq.Body -notmatch 'timePeriod') -Name 'current-month cost keeps the MonthToDate preset without timePeriod'
    Check -Cond ($model.Exports['SelContaCusto'].Source -eq 'iacusto' -and @($model.Exports['SelContaCusto'].Sources) -contains 'iacusto_mesant' -and $model.Exports['SelContaCusto'].Conflicts.Count -eq 0) -Name 'SelContaCusto keeps iacusto as canonical source; the previous-month twin is an alternative source'
    $cs = New-WbState
    $cs.Rows['iacusto_mesant'] = @([ordered]@{ Recurso = "/subscriptions/$sub/resourceGroups/rg1/providers/Microsoft.CognitiveServices/accounts/ai1" })
    $cs.RowsComplete['iacusto_mesant'] = $true
    Check -Cond (@((Get-WbCandidate -Model $model -State $cs -Needed @('SelContaCusto')).Sources.Keys) -contains 'iacusto_mesant') -Name 'selection variants use the previous-month twin rows when the canonical cost grid did not run'
    Check -Cond ($model.Exports['Sel_shr'].Field -eq 'Chave' -and [string]$model.Units.Where({ $_.Name -eq 'shr_d' })[0].Node.Content['query'] -match 'Chave == "\{Sel_shr\}"') -Name 'retirement detail filters by the same composite key the summary exports'
    Check -Cond (@($entries | Where-Object { $_.name -eq 'shr_d' -and $_.variant -and $_.state -eq 'ok' }).Count -ge 1) -Name 'retirement detail runs with a composite-key selection variant'
    Check -Cond ([string]$model.Units.Where({ $_.Name -eq 'm6_4_iadel' })[0].Node.Content['query'] -match 'microsoft.machinelearningservices/workspaces' -and [string]$model.Units.Where({ $_.Name -eq 'm6_4_iadel_la' })[0].Node.Content['query'] -match 'MACHINELEARNINGSERVICES/WORKSPACES/DELETE') -Name 'AI lifecycle covers Machine Learning workspaces in both sources'
    $script:Cfg.Full = $true
    $script:Cfg.MaxRows = 1
    $paged = Invoke-WbArg -Req @{ Hash = 'mock-page-cap'; Query = 'mock-page-cap'; Subs = @($sub) }
    Check -Cond ($paged.Pages -eq 2 -and $paged.Rows.Count -eq 2 -and -not $paged.SourceTruncated) -Name 'Full follows ARG skip token past the former row cap'
    $oldBudget = $script:Cfg.MaxRequests
    $script:Cfg.MaxRequests = $script:RequestCount + 1
    $budget = Invoke-WbArg -Req @{ Hash = 'mock-budget'; Query = 'mock-page-complete'; Subs = @($sub) }
    $script:Cfg.MaxRequests = $oldBudget
    Check -Cond ($budget.State -eq 'partial' -and $budget.Rows.Count -eq 1 -and $budget.Reason -match 'budget') -Name 'Full preserves received ARG rows when the budget stops pagination'
    $listPath = "/subscriptions/$sub/providers/Mock/lists"
    $listReq = @{ Method = 'GET'; Path = $listPath; Uri = "https://management.azure.com$listPath" + '?api-version=2020-01-01'; Transformer = @{ tablePath = '$.value[*]' } }
    $list = Invoke-WbArm -Req $listReq
    Check -Cond ($list.Pages -eq 12 -and $list.Rows.Count -eq 12 -and $list.Rows[11].ordinal -eq 12) -Name 'Full GET transforms every page past the former ARM page cap'
    $costPath = "/subscriptions/$sub/providers/Microsoft.CostManagement/query"
    $costReq = @{ Method = 'POST'; Path = $costPath; Uri = "https://management.azure.com$costPath" + '?api-version=2023-11-01'; Body = '{"mock":true}'; Transformer = @{ tablePath = '$.properties.rows[*]'; columns = @(@{ path = '$[0]'; columnid = 'amount' }) } }
    $cost = Invoke-WbArm -Req $costReq
    Check -Cond ($cost.Pages -eq 2 -and $cost.Rows.Count -eq 2 -and $cost.Rows[1].amount -eq 2) -Name 'Full Cost continuation uses the reviewed POST with original body'
    $seen = [System.Collections.Generic.HashSet[string]]::new()
    Check -Cond ([bool](Test-WbArmContinuation -Req $costReq -Next ("https://management.azure.com$costPath" + '?api-version=2021-10-01&$skiptoken=next') -Seen $seen)) -Name 'Cost continuation refuses API downgrade'
    Check -Cond ([bool](Test-WbArmContinuation -Req $costReq -Next ("https://management.azure.com$($costPath.Replace($sub, $other))" + '?api-version=2023-11-01&$skiptoken=next') -Seen $seen)) -Name 'Cost continuation refuses scope change'
    Check -Cond ([bool](Test-WbArmContinuation -Req $listReq -Next ($listReq.Uri + '&$skiptoken=2&$filter=other') -Seen $seen)) -Name 'ARM continuation refuses changed filters'
    Check -Cond (-not (Test-WbArmContinuation -Req $listReq -Next ($listReq.Uri + '&$skiptoken=2') -Seen $seen)) -Name 'ARM accepts the first same-scope continuation token'
    Check -Cond ([bool](Test-WbArmContinuation -Req $listReq -Next ($listReq.Uri + '&$skiptoken=2') -Seen $seen)) -Name 'ARM continuation refuses repeated tokens'
    $metricsIds = New-WbList
    for ($i = 1; $i -le 21; $i++) { $metricsIds.Add("/subscriptions/$sub/resourceGroups/rg/providers/Microsoft.CognitiveServices/accounts/ai$i") }
    $metrics = Invoke-WbMetric -Req @{ Ids = $metricsIds; Metrics = @(@{ Name = 'm'; Namespace = 'Microsoft.CognitiveServices/accounts' }); Timespan = 'range'; Interval = 'PT1H' }
    Check -Cond ($metrics.Pages -eq 21 -and $metrics.Rows.Count -eq 21 -and -not $metrics.SourceTruncated) -Name 'Full metrics queries more than 20 resources'
    $logs = Invoke-WbLog -Req @{ Query = 'mock-partial-logs' }
    Check -Cond ($logs.State -eq 'partial' -and $logs.Rows.Count -eq 1 -and $logs.Notes[0] -match 'no continuation') -Name 'Full Logs retains partial data without inventing pages'
    $lr = Invoke-WbLog -Req @{ Query = 'mock-logs-reordered' }
    Check -Cond ($lr.State -eq 'ok' -and $lr.Rows.Count -eq 2 -and $lr.Rows[0]['Linhas'] -eq 5 -and $lr.Rows[0]['JobStatus'] -ceq 'Completed' -and $lr.Rows[1]['Linhas'] -eq 0) -Name 'Logs maps cells by column name when the grouping key comes first'
    $lz = Invoke-WbLog -Req @{ Query = 'mock-logs-zero' }
    Check -Cond ($lz.State -eq 'ok' -and $lz.Rows.Count -eq 0 -and -not $lz.SourceTruncated) -Name 'Logs grouped result with zero rows is a valid read (empty), not an error'
    $lp = Invoke-WbLog -Req @{ Query = 'mock-logs-partial-zero' }
    Check -Cond ($lp.State -eq 'partial' -and $lp.Rows.Count -eq 0 -and $lp.SourceTruncated) -Name 'Logs partial error with zero rows is partial, never a valid zero'
    $lg = Invoke-WbLog -Req @{ Query = 'mock-logs-ragged' }
    Check -Cond ($lg.State -eq 'error-response' -and $lg.Rows.Count -eq 0) -Name 'Logs rejects rows whose width differs from the column list'
    $lt = Invoke-WbLog -Req @{ Query = 'mock-logs-two-tables' }
    Check -Cond ($lt.State -eq 'ok' -and $lt.Rows.Count -eq 1 -and $lt.Rows[0]['Linhas'] -eq 7) -Name 'Logs reads the PrimaryResult table by name'
    # ---------- Log Analytics errors say why (SEM0100 missing table/column; union isfuzzy skipped tables)
    $ls1 = Invoke-WbLog -Req @{ Query = 'mock-logs-sem-table' }
    Check -Cond ($ls1.State -eq 'error-request' -and $ls1.Reason -ceq "Log Analytics SEM0100: table or column 'DeviceNetworkEvents' not found or not accessible in this workspace" -and -not $ls1.SourceTruncated) -Name ('Logs 400 SEM0100 names the unresolved table without assuming its cause: ' + $ls1.Reason)
    $lu = Invoke-WbLog -Req @{ Query = 'mock-logs-fuzzy-unavailable' }
    Check -Cond ($lu.State -eq 'error-request' -and $lu.Rows.Count -eq 0 -and $lu.Reason -ceq "Log Analytics: table 'AADRiskyServicePrincipals' not found or not accessible in this workspace") -Name 'Logs returns an unavailable source as an error, not empty'
    $lup = Invoke-WbLog -Req @{ Query = 'mock-logs-fuzzy-unavailable-partial' }
    Check -Cond ($lup.State -eq 'partial' -and $lup.Rows.Count -eq 0 -and -not $lup.SourceTruncated -and $lup.Reason -ceq ($script:LogsMissingTablesPrefix + 'AuditLogs')) -Name 'Logs returns omitted fuzzy sources as partial, not empty or truncated'
    $ls2 = Invoke-WbLog -Req @{ Query = 'mock-logs-sem-column' }
    Check -Cond ($ls2.State -eq 'error-request' -and $ls2.Reason -ceq "Log Analytics SEM0100: column 'ColunaQueNaoExiste' not found (table schema differs)") -Name ('Logs 400 SEM0100 missing column names the column: ' + $ls2.Reason)
    $ls3 = Invoke-WbLog -Req @{ Query = 'mock-logs-sem-other' }
    Check -Cond ($ls3.State -eq 'error-request' -and $ls3.Reason -ceq 'HTTP 400 BadArgumentError The request had some invalid properties | SEM0001 Mock semantic error for workspace <guid>') -Name ('Logs 400 other innererror keeps the reason, appends the deepest code and message, masks GUIDs: ' + $ls3.Reason)
    $lf = Invoke-WbLog -Req @{ Query = 'mock-logs-fuzzy-missing' }
    Check -Cond ($lf.State -eq 'partial' -and -not $lf.SourceTruncated -and $lf.Rows.Count -eq 0 -and $lf.Reason -ceq ($script:LogsMissingTablesPrefix + 'SentinelHealth')) -Name ('Logs PartialError where union isfuzzy only skipped missing tables is partial, not truncation: ' + $lf.Reason)
    $lw = Invoke-WbLog -Req @{ Query = 'mock-logs-fuzzy-where' }
    Check -Cond ($lw.State -eq 'partial' -and -not $lw.SourceTruncated -and $lw.Reason -ceq ($script:LogsMissingTablesPrefix + 'SecurityIncident, SentinelHealth')) -Name ('Logs PartialError with table-or-column resolution warnings is a missing-table partial, not truncation: ' + $lw.Reason)
    $lm = Invoke-WbLog -Req @{ Query = 'mock-logs-partial-mixed' }
    Check -Cond ($lm.State -eq 'partial' -and $lm.SourceTruncated -and $lm.Rows.Count -eq 1 -and $lm.Reason -ceq 'Logs partial result: PartialError | Mock engine error (not a missing table).') -Name ('Logs PartialError with any other detail stays truncation and cites the first detail: ' + $lm.Reason)
    $nc = @{ n = 0 }
    Check -Cond ((ConvertTo-WbCsvCell -Value '=1+1' -Counter $nc) -ceq "'=1+1" -and (ConvertTo-WbCsvCell -Value '-5' -Counter $nc) -ceq "'-5" -and (ConvertTo-WbCsvCell -Value "`tx" -Counter $nc) -ceq "'`tx" -and (ConvertTo-WbCsvCell -Value "'a" -Counter $nc) -ceq "''a" -and (ConvertTo-WbCsvCell -Value 'a=b' -Counter $nc) -ceq 'a=b' -and (ConvertTo-WbCsvCell -Value '' -Counter $nc) -ceq '' -and $nc.n -eq 4) -Name 'CSV neutralization prefixes formula-like cells and escapes a leading apostrophe'
    $rt = @('=1+1', '+x', '-5', '@y', "`tz", "`rw", "'q", "''", 'plain', '', ([string][char]0xFF1D + 'x')) | Where-Object { (Restore-PxCsvCell -Value (ConvertTo-WbCsvCell -Value $_ -Counter $nc) -Label 'selftest') -cne $_ }
    Check -Cond (@($rt).Count -eq 0) -Name 'CSV neutralization is reversible by -PrepareExcel'
    $threw = $false; try { [void](Restore-PxCsvCell -Value '=raw' -Label 'selftest') } catch { $threw = $true }; Check -Cond $threw -Name 'PrepareExcel refuses an unprefixed formula-like value in a neutralized ZIP'
    # ---------- retries and pacing through the real retry loop (mock transport; waits scaled to ms)
    Check -Cond (@($entries | Where-Object { $_.Contains('retries') -and $_.Contains('retryWaitSeconds') -and $_.Contains('paceWaitSeconds') -and $_.Contains('throttleSource') }).Count -eq $entries.Count) -Name 'every manifest entry records retries, retryWaitSeconds, paceWaitSeconds and throttleSource'
    $savedMock = $script:MockTransport
    $script:MockQueue = [System.Collections.Generic.Queue[object]]::new()
    $script:MockTransport = {
        param($Method, $Uri, $Body)
        if ($script:MockQueue.Count -gt 0) { return $script:MockQueue.Dequeue() }
        return @{ Status = 200; Content = '{}' }
    }
    function Invoke-StSeq($Responses, [string]$Method, [string]$Uri, [string]$Body) {
        $script:MockQueue.Clear()
        foreach ($x in $Responses) { $script:MockQueue.Enqueue($x) }
        $st = [ordered]@{ id = 'mockretry'; name = 'mockretry'; retries = 0; retryWaitSeconds = 0; paceWaitSeconds = 0; throttleSource = $null; notes = @() }
        $script:ActiveUnit = $st
        try { $h = Invoke-WbHttp -Method $Method -Uri $Uri -Body $Body } finally { $script:ActiveUnit = $null }
        return @{ Http = $h; Entry = $st; Left = $script:MockQueue.Count }
    }
    $r429 = { param($h) @{ Status = 429; Content = '{"error":{"code":"429","message":"Too many requests. Please retry."}}'; Headers = $h } }
    $r200 = { param($h) @{ Status = 200; Content = '{}'; Headers = $h } }
    $costUri = "https://management.azure.com/subscriptions/$sub/providers/Microsoft.CostManagement/query" + '?api-version=2023-11-01'
    $armUri = "https://management.azure.com/subscriptions/$sub/providers/Microsoft.Authorization/locks" + '?api-version=2020-05-01'
    $alUri = "https://management.azure.com/subscriptions/$sub/providers/Microsoft.Insights/eventtypes/management/values" + '?api-version=2015-04-01'
    $argUri = 'https://management.azure.com/providers/Microsoft.ResourceGraph/resources?api-version=2024-04-01'
    $argBody = '{"subscriptions":["' + $sub + '"],"query":"mock-throttle"}'
    $logsUri = "https://api.loganalytics.io/v1/workspaces/$cid/query"
    $script:RetryWaitSpent = 0.0; $script:CostQuota = @{}; $script:CostLastAny = $null; $script:ArgQuota = $null; $script:RecentCalls = @{}
    $t = Invoke-StSeq -Responses @((& $r429 @{ 'x-ms-ratelimit-microsoft.costmanagement-qpu-retry-after' = '7' }), (& $r200 @{})) -Method 'POST' -Uri $costUri -Body '{}'
    Check -Cond ($t.Http.Status -eq 200 -and $t.Entry.retries -eq 1 -and $t.Entry.retryWaitSeconds -ge 7 -and $t.Entry.retryWaitSeconds -lt 9.1 -and $t.Entry.throttleSource -eq 'cost' -and $t.Left -eq 0) -Name 'cost 429 waits x-ms-ratelimit-microsoft.costmanagement-qpu-retry-after, then retries'
    $script:CostQuota = @{}
    $hdr = @{ 'x-ms-ratelimit-microsoft.costmanagement-qpu-retry-after' = '3'; 'x-ms-ratelimit-microsoft.costmanagement-entity-retry-after' = '11'; 'x-ms-ratelimit-microsoft.costmanagement-tenant-retry-after' = '5'; 'x-ms-ratelimit-microsoft.costmanagement-clienttype-retry-after' = '2'; 'x-ms-ratelimit-microsoft.consumption-retry-after' = '4'; 'Retry-After' = '1' }
    $t = Invoke-StSeq -Responses @((& $r429 $hdr), (& $r200 @{})) -Method 'POST' -Uri $costUri -Body '{}'
    Check -Cond ($t.Http.Status -eq 200 -and $t.Entry.retries -eq 1 -and $t.Entry.retryWaitSeconds -ge 11 -and $t.Entry.retryWaitSeconds -lt 13.1) -Name 'cost 429 waits the largest of the costmanagement qpu/entity/tenant/clienttype, consumption and Retry-After headers'
    Check -Cond ((Get-WbRetryAfter -Source 'cost' -Headers @{ 'x-ms-ratelimit-microsoft.consumption-retry-after' = '9' }) -eq 9 -and (Get-WbRetryAfter -Source 'cost' -Headers @{ 'Retry-After' = '6' }) -eq 6 -and $null -eq (Get-WbRetryAfter -Source 'cost' -Headers @{}) -and (Get-WbRetryAfter -Source 'arm' -Headers @{ 'x-ms-ratelimit-microsoft.costmanagement-qpu-retry-after' = '9'; 'Retry-After' = '2' }) -eq 2 -and (Get-WbRetryAfter -Source 'arg' -Headers @{ 'x-ms-user-quota-resets-after' = '00:00:12' }) -eq 12) -Name 'retry-after headers are read per source (consumption, Retry-After, ARG hh:mm:ss; cost headers ignored for ARM)'
    $script:CostQuota = @{}
    $t = Invoke-StSeq -Responses @((& $r429 @{ 'Retry-After' = '2' }), (& $r429 @{ 'Retry-After' = '2' }), (& $r429 @{ 'Retry-After' = '2' }), (& $r429 @{ 'Retry-After' = '2' }), (& $r200 @{})) -Method 'POST' -Uri $costUri -Body '{}'
    Check -Cond ($t.Http.Status -eq 429 -and $t.Entry.retries -eq 3 -and $t.Left -eq 1 -and (Get-WbErrorState -Status $t.Http.Status -Content $t.Http.Content).State -eq 'error-throttled') -Name 'still throttled after 3 retries ends as error-throttled (no fourth retry)'
    $nr = @(400, 401, 403, 404 | ForEach-Object { $code = $_; $x = Invoke-StSeq -Responses @(@{ Status = $code; Content = '{"error":{"code":"x"}}' }, (& $r200 @{})) -Method 'POST' -Uri $costUri -Body '{}'; [int]($x.Http.Status -eq $code -and $x.Entry.retries -eq 0 -and $x.Left -eq 1) })
    Check -Cond ((($nr | Measure-Object -Sum).Sum) -eq 4) -Name 'HTTP 400, 401, 403 and 404 are never retried'
    $t = Invoke-StSeq -Responses @((& $r429 @{ 'Retry-After' = '9' }), (& $r200 @{})) -Method 'GET' -Uri $armUri -Body $null
    Check -Cond ($t.Http.Status -eq 200 -and $t.Entry.retries -eq 1 -and $t.Entry.retryWaitSeconds -ge 9 -and $t.Entry.retryWaitSeconds -lt 10.1 -and $t.Entry.throttleSource -eq 'arm') -Name 'ARM 429 honours Retry-After'
    $script:ArgQuota = $null
    $t = Invoke-StSeq -Responses @((& $r200 @{ 'x-ms-user-quota-remaining' = '0'; 'x-ms-user-quota-resets-after' = '00:00:03' })) -Method 'POST' -Uri $argUri -Body $argBody
    $t2 = Invoke-StSeq -Responses @((& $r200 @{ 'x-ms-user-quota-remaining' = '14'; 'x-ms-user-quota-resets-after' = '00:00:05' })) -Method 'POST' -Uri $argUri -Body $argBody
    $t3 = Invoke-StSeq -Responses @((& $r200 @{})) -Method 'POST' -Uri $argUri -Body $argBody
    Check -Cond ($t.Entry.paceWaitSeconds -eq 0 -and $t2.Entry.paceWaitSeconds -ge 2.9 -and $t2.Entry.paceWaitSeconds -le 3.1 -and $t2.Entry.retries -eq 0 -and $t3.Entry.paceWaitSeconds -eq 0) -Name 'ARG waits x-ms-user-quota-resets-after before the next request when x-ms-user-quota-remaining is 0'
    $t = Invoke-StSeq -Responses @(@{ Status = 429; Content = '{"error":{"code":"RateLimiting"}}'; Headers = @{ 'x-ms-user-quota-remaining' = '0'; 'x-ms-user-quota-resets-after' = '00:00:04' } }, (& $r200 @{})) -Method 'POST' -Uri $argUri -Body $argBody
    Check -Cond ($t.Http.Status -eq 200 -and $t.Entry.retries -eq 1 -and $t.Entry.retryWaitSeconds -ge 4 -and $t.Entry.throttleSource -eq 'arg') -Name 'ARG 429 RateLimiting waits x-ms-user-quota-resets-after and retries'
    # ---------- Resource Graph scope limits (troubleshoot/general; guidance-for-throttled-requests)
    $script:ArgCache = @{}; $script:ArgQuota = $null
    $bigSubs = @(1..1001 | ForEach-Object { '{0:d8}-0000-0000-0000-000000000000' -f $_ })
    $script:MockQueue.Clear(); $script:MockQueue.Enqueue((& $r200 @{}))
    $tb = Invoke-WbArg -Req @{ Query = 'mock-big-scope'; Subs = $bigSubs; Hash = 'mock-big-scope' }
    Check -Cond ($tb.State -eq 'blocked-scope-too-large' -and $tb.Rows.Count -eq 0 -and $script:MockQueue.Count -eq 1) -Name 'more than 1,000 subscriptions in one Resource Graph request is blocked-scope-too-large and no request is sent'
    $script:MockQueue.Clear(); $script:MockQueue.Enqueue(@{ Status = 200; Content = '{"totalRecords":1,"count":1,"data":[{"a":1}],"resultTruncated":"false"}'; Headers = @{ 'x-ms-tenant-subscription-limit-hit' = 'true' } })
    $tl = Invoke-WbArg -Req @{ Query = 'mock-sub-limit'; Subs = @($sub); Hash = 'mock-sub-limit' }
    Check -Cond ($tl.State -eq 'partial' -and $tl.SourceTruncated -and $tl.Rows.Count -eq 1 -and $tl.Reason -match 'subscription-limit-hit') -Name 'x-ms-tenant-subscription-limit-hit = true makes the Resource Graph result partial'
    $script:MockQueue.Enqueue(@{ Status = 200; Content = '{"count":2,"totalRecords":1,"data":[{"a":1}],"resultTruncated":"false"}' })
    $badPage = Invoke-WbArg -Req @{ Query = 'mock-count-mismatch'; Subs = @($sub); Hash = 'mock-count-mismatch' }
    Check -Cond ($badPage.State -eq 'error-response' -and $badPage.Rows.Count -eq 0) -Name 'ARG count mismatch never becomes evidence'
    $script:MockQueue.Enqueue(@{ Status = 200; Content = '{"count":1,"totalRecords":2,"data":[{"a":1}],"resultTruncated":"true","$skipToken":"next"}' })
    $script:MockQueue.Enqueue(@{ Status = 200; Content = '{"count":0,"totalRecords":2,"data":[],"resultTruncated":"true","$skipToken":"next2"}' })
    $badNext = Invoke-WbArg -Req @{ Query = 'mock-empty-next-page'; Subs = @($sub); Hash = 'mock-empty-next-page' }
    Check -Cond ($badNext.State -eq 'partial' -and $badNext.SourceTruncated -and $badNext.Rows.Count -eq 1 -and $badNext.Pages -eq 2) -Name 'ARG continuation without progress stays partial'
    $script:ArgCache = @{}
    $t = Invoke-StSeq -Responses @((& $r429 @{ 'Retry-After' = '6' }), @{ Status = 200; Content = '{"tables":[]}' }) -Method 'POST' -Uri $logsUri -Body '{"query":"x"}'
    Check -Cond ($t.Http.Status -eq 200 -and $t.Entry.retries -eq 1 -and $t.Entry.retryWaitSeconds -ge 6 -and $t.Entry.throttleSource -eq 'logs') -Name 'Logs 429 honours Retry-After'
    $script:RecentCalls = @{}
    $lq = [System.Collections.Generic.Queue[datetime]]::new(); for ($i = 0; $i -lt 200; $i++) { $lq.Enqueue((Get-WbNow)) }; $script:RecentCalls['logs'] = $lq
    $t = Invoke-StSeq -Responses @(@{ Status = 200; Content = '{"tables":[]}' }) -Method 'POST' -Uri $logsUri -Body '{"query":"x"}'
    $aq = [System.Collections.Generic.Queue[datetime]]::new(); for ($i = 0; $i -lt 50; $i++) { $aq.Enqueue((Get-WbNow)) }; $script:RecentCalls['activitylog'] = $aq
    $t2 = Invoke-StSeq -Responses @((& $r200 @{})) -Method 'GET' -Uri $alUri -Body $null
    Check -Cond ($t.Entry.paceWaitSeconds -ge 29 -and $t.Entry.paceWaitSeconds -le 30.1 -and $t2.Entry.paceWaitSeconds -ge 29 -and $t2.Entry.paceWaitSeconds -le 30.1) -Name 'Logs are paced to 200 requests per 30 s and the Activity Log to 50 per 30 s'
    $t599 = @{ Status = 599; Content = '{"error":{"code":"TransportError"}}' }
    $t = Invoke-StSeq -Responses @($t599, (& $r200 @{})) -Method 'GET' -Uri $armUri -Body $null
    $t2 = Invoke-StSeq -Responses @($t599, $t599, (& $r200 @{})) -Method 'GET' -Uri $armUri -Body $null
    Check -Cond ($t.Http.Status -eq 200 -and $t.Entry.retries -eq 1 -and $t.Entry.throttleSource -eq 'transport' -and $t2.Http.Status -eq 599 -and $t2.Entry.retries -eq 1 -and $t2.Left -eq 1 -and (Get-WbErrorState -Status 599 -Content $t2.Http.Content).State -eq 'error-service') -Name 'transport error is retried once after a short backoff, then recorded'
    $t = Invoke-StSeq -Responses @((& $r429 @{ 'Retry-After' = '500' }), (& $r200 @{})) -Method 'GET' -Uri $armUri -Body $null
    $script:RetryWaitSpent = $script:RetryPolicy.RunWaitBudgetSeconds - 1
    $t2 = Invoke-StSeq -Responses @((& $r429 @{ 'Retry-After' = '10' }), (& $r200 @{})) -Method 'GET' -Uri $armUri -Body $null
    $script:RetryWaitSpent = 0.0
    Check -Cond ($t.Http.Status -eq 200 -and $t.Entry.retryWaitSeconds -eq 120 -and $t2.Http.Status -eq 429 -and $t2.Entry.retries -eq 0 -and $t2.Left -eq 1 -and (@($t2.Entry.notes) -join ' ') -match 'budget') -Name 'each wait is capped at 120 s and the run retry-wait budget stops further retries'
    $script:CostQuota = @{}; $script:CostLastAny = $null
    $c1 = Invoke-StSeq -Responses @((& $r200 @{})) -Method 'POST' -Uri $costUri -Body '{}'
    $c2 = Invoke-StSeq -Responses @((& $r200 @{ 'x-ms-ratelimit-remaining-microsoft.costmanagement-entity-requests' = 'DefaultQuota:3'; 'x-ms-ratelimit-remaining-microsoft.costmanagement-tenant-requests' = 'DefaultQuota:19' })) -Method 'POST' -Uri $costUri -Body '{}'
    $c3 = Invoke-StSeq -Responses @((& $r200 @{ 'x-ms-ratelimit-remaining-microsoft.costmanagement-entity-requests' = 'DefaultQuota:0'; 'x-ms-ratelimit-microsoft.costmanagement-entity-retry-after' = '46' })) -Method 'POST' -Uri $costUri -Body '{}'
    $c4 = Invoke-StSeq -Responses @((& $r200 @{})) -Method 'POST' -Uri $costUri -Body '{}'
    Check -Cond ($c1.Entry.paceWaitSeconds -eq 0 -and $c2.Entry.paceWaitSeconds -ge 19.9 -and $c2.Entry.paceWaitSeconds -le 20.1 -and $c3.Entry.paceWaitSeconds -ge 2.9 -and $c3.Entry.paceWaitSeconds -le 3.1 -and $c4.Entry.paceWaitSeconds -ge 45.9 -and $c4.Entry.paceWaitSeconds -le 46.1) -Name 'cost calls: 20 s per scope without quota headers (heuristic), only the 3 s spacing while quota remains (DefaultQuota:N), wait for the reset at 0'
    # ---------- fixed-window split, merge, de-duplication and count check
    $int4 = $model.Units | Where-Object { $_.Name -eq 'int4' } | Select-Object -First 1
    $iv3 = $model.Units | Where-Object { $_.Name -eq 'iv3' } | Select-Object -First 1
    Check -Cond ((Test-WbFixedWindowUnit -Unit $int4) -and -not (Test-WbFixedWindowUnit -Unit $iv3) -and $model.Params['HistInicio'].Class -eq 'derived' -and $model.Params['HistFim'].Class -eq 'derived' -and $model.Exports['SelDiaMud'].Source -eq 'int4_dia' -and [string]$model.Exports['SelDiaMud'].Default -eq '*') -Name 'change-history detail uses the fixed window parameters; int4_dia exports SelDiaMud (default *)'
    $script:SplitStart = [datetime]::new(2026, 12, 1, 6, 0, 0, [System.DateTimeKind]::Utc)
    $script:SplitDeep = $false
    $script:MockTransport = {
        param($Method, $Uri, $Body)
        $b = ConvertFrom-Json -InputObject $Body -AsHashtable
        $w = @([regex]::Matches([string]$b['query'], '(?<![A-Za-z])datetime\(([0-9T:.\-Z]+)\)') | ForEach-Object { [datetime]::Parse($_.Groups[1].Value, [cultureinfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::AdjustToUniversal) })
        $rows = New-WbList
        $i = 0
        for ($ts = $script:SplitStart; $ts -lt $script:SplitStart.AddHours(72); $ts = $ts.AddHours(1)) {
            $i++
            if ($ts -ge $w[0] -and $ts -lt $w[1]) { $rows.Insert(0, [ordered]@{ Quando = $ts.ToString("yyyy-MM-dd'T'HH:mm:ss'Z'"); Mudanca = 'Update'; IdMudanca = "c$i" }) }
        }
        $span = ($w[1] - $w[0]).TotalHours
        $n = $rows.Count
        $cut = $span -gt 24 -or ($span -eq 24 -and $w[0].Day -eq 2) -or ($script:SplitDeep -and $w[0].Day -eq 2 -and $w[0].Hour -eq 12)
        if ($cut) { $out = @($rows | Select-Object -First 10) }
        elseif ($w[0].Day -eq 3 -and $span -eq 24) { $out = @($rows) + @($rows[0]); $n = $out.Count }
        else { $out = @($rows) }
        $data = @{ data = $out; totalRecords = $n; resultTruncated = $(if ($cut) { 'true' } else { 'false' }) }
        return @{ Status = 200; Content = (ConvertTo-Json -InputObject $data -Depth 10 -Compress) }
    }
    $ss = New-WbState
    Set-WbValue -State $ss -Name 'HistInicio' -Raw '2026-12-01T06:00:00Z' -Status 'resolved' -Source 'query'
    Set-WbValue -State $ss -Name 'HistFim' -Raw '2026-12-04T06:00:00Z' -Status 'resolved' -Source 'query'
    Set-WbValue -State $ss -Name 'SelDiaMud' -Raw '*' -Status 'resolved' -Source 'default'
    $ss.Rows['int4_tot'] = @([ordered]@{ Situacao = 'A lista seguinte mostra 1.000 de 72 linhas (corte do Resource Graph/workbook)'; Linhas = 72 }); $ss.RowsComplete['int4_tot'] = $true
    $sp = Invoke-WbUnit -Model $model -State $ss -Unit $int4 -Variant $null -Selection $null
    $spn = @($sp.Entry.notes) -join ' | '
    Check -Cond ($sp.Entry.state -eq 'ok' -and $sp.Entry.rowsReturned -eq 72 -and -not $sp.Entry.sourceTruncated -and $spn -match 'split into 4 daily window' -and $spn -match '4 6-hour window' -and $spn -match '1 duplicate row' -and $spn -match 'equals int4_tot \(72\)' -and $sp.Entry.reason -match '^split into 4 daily windows' -and $sp.Rows[0]['IdMudanca'] -eq 'c72' -and $sp.Rows[71]['IdMudanca'] -eq 'c1') -Name ('truncated fixed window is split by day (6 h once), merged newest first, de-duplicated and matches int4_tot: ' + $spn)
    $ss.Rows['int4_tot'] = @([ordered]@{ Situacao = 'The following list shows 1,000 of 73 rows (Resource Graph/workbook cap)'; Linhas = 73 })
    $sq = Invoke-WbUnit -Model $model -State $ss -Unit $int4 -Variant $null -Selection $null
    Check -Cond ($sq.Entry.state -eq 'partial' -and $sq.Entry.rowsReturned -eq 72 -and $sq.Entry.reason -match 'int4_tot reports 73 \(gap 1\)') -Name ('merged count different from int4_tot stays partial with the gap: ' + $sq.Entry.reason)
    $script:ArgCache = @{}; $script:SplitDeep = $true
    $sg = Invoke-WbUnit -Model $model -State $ss -Unit $int4 -Variant $null -Selection $null
    $script:SplitDeep = $false; $script:ArgCache = @{}
    Check -Cond ($sg.Entry.state -eq 'partial' -and $sg.Entry.reason -match 'still truncated or failed') -Name ('a window still truncated after the 6-hour split stays partial: ' + $sg.Entry.reason)
    $ct = New-WbState
    $ct.Rows['int4_tot'] = @([ordered]@{ Situacao = 'A lista seguinte mostra 1.000 de 12.345 linhas (corte do Resource Graph/workbook)'; Linhas = 12345 }); $ct.RowsComplete['int4_tot'] = $true
    $ptTotal = Get-WbCompanionTotal -State $ct -Unit $int4 -Variant $null
    $ptVariant = Get-WbCompanionTotal -State $ct -Unit $int4 -Variant 'v1'
    $ct.Rows['int4_tot'] = @([ordered]@{ Situacao = 'A lista seguinte mostra 1.000 de 12.345 linhas (corte do Resource Graph/workbook)' })
    $ptNone = Get-WbCompanionTotal -State $ct -Unit $int4 -Variant $null
    $tq = [string]$model.Units.Where({ $_.Name -eq 'int4_tot' })[0].Node.Content['query']
    Check -Cond ($ptTotal -eq 12345 -and $null -eq $ptVariant -and $null -eq $ptNone -and (($tpl.Identity.Language -eq 'pt-br') -eq ($tq -match 'A lista seguinte')) -and $tq -match 'Linhas=count\(\)') -Name 'totals are read only from the numeric Linhas column (PT-BR text never parsed; wording follows the template language)'
    $script:MockTransport = $savedMock
    # ---------- not-applicable states
    $n0u = $model.Units | Where-Object { $_.Name -eq 'n0' } | Select-Object -First 1
    $n0rg = $model.Units | Where-Object { $_.Name -eq 'n0_rg' } | Select-Object -First 1
    $na = New-WbState
    Set-WbValue -State $na -Name 'SelSubAtv' -Raw "/subscriptions/$sub" -Status 'resolved' -Source 'variant'
    Set-WbValue -State $na -Name 'SelRgAtv' -Raw 'rg1' -Status 'resolved' -Source 'variant'
    Set-WbValue -State $na -Name 'InicioPeriodo' -Raw '2026-12-16T17:00:00Z' -Status 'resolved' -Source 'query'
    $na1 = Resolve-WbUnit -Model $model -State $na -Unit $n0u
    Set-WbValue -State $na -Name 'SelRgAtv' -Raw '(todos)' -Status 'resolved' -Source 'variant'
    $na2 = Resolve-WbUnit -Model $model -State $na -Unit $n0rg
    $na3 = Resolve-WbUnit -Model $model -State $na -Unit $n0u
    Check -Cond ($na1.State -eq 'not-applicable-selection' -and $na2.State -eq 'not-applicable-selection' -and $na3.State -eq 'resolved') -Name ("live Activity Log combinations the workbook does not show are not-applicable-selection: $($na1.State)/$($na2.State)/$($na3.State)")
    Check -Cond (@($entries | Where-Object { $_.name -eq 'n0_rg' -and $_.variant -and $_.state -eq 'not-applicable-selection' }).Count -ge 1 -and @($entries | Where-Object { $_.name -in @('n0', 'n0_rg') -and $_.state -eq 'blocked-selection-chain' }).Count -eq 0) -Name 'mock run: n0_rg with the (todos) row is not-applicable-selection, not blocked-selection-chain'
    $nc2 = New-WbState
    $nc2.Rows['dfk'] = New-WbList; $nc2.RowsComplete['dfk'] = $true
    $vpA = Get-WbVariantPlan -Model $model -State $nc2 -Entry @{ needs = @('SelClusterDf') }
    $nc2.RowsComplete['dfk'] = $false
    $vpB = Get-WbVariantPlan -Model $model -State $nc2 -Entry @{ needs = @('SelClusterDf') }
    $nc2.Rows['dfk'] = @([ordered]@{ Cluster = "aks'9" }); $nc2.RowsComplete['dfk'] = $true
    $vpC = Get-WbVariantPlan -Model $model -State $nc2 -Entry @{ needs = @('SelClusterDf') }
    Check -Cond ($vpA.NoCandidate -and $vpA.Error -match "no valid candidate in 'dfk'" -and $vpB.Error -and -not $vpB.NoCandidate -and $vpC.Error -and -not $vpC.NoCandidate) -Name 'a complete selection source with no row is not-applicable-no-candidate; partial sources and rejected values stay blocked'
    # ---------- re-run command for incomplete units
    $rr = New-WbList
    foreach ($x in @(@('U900', 'iacusto_dia', 'ARM', 'v5', 'error-throttled'), @('U901', 'int4', 'ARG', $null, 'partial'), @('U902', 'iacusto_mg', 'ARM', $null, 'blocked-scope-widening'), @('U903', 'n0_rg', 'ARM', 'v1', 'not-applicable-selection'), @('U904', 'dfk_det', 'ARG', $null, 'not-applicable-no-candidate'), @('U905', 'Workspace', 'ParamQuery', $null, 'error-service'), @('U906', 'dfk', 'ARG', $null, 'empty'))) {
        $rr.Add([ordered]@{ id = $x[0]; name = $x[1]; kind = $x[2]; variant = $x[3]; state = $x[4] })
    }
    $runOpts = @{ ScriptPath = $PSCommandPath; Full = $true; Zip = $true; TemplatePath = $null; Release = '1.0.15'; Language = 'pt-br'; TenantId = $tenant; ManagementGroupId = 'mg-test'; SubscriptionId = @($sub); Period = '30d'; WorkspaceResourceId = $wsId
        Overrides = [ordered]@{ PeriodoCusto = 'PreviousMonth' }; SelectionVariants = 5; IncludeOnDemand = $true; AllowManagementGroupScope = $false; MaxRows = 1000; SampleRows = 0; MaxRequests = 1500; TimeoutSec = 120; Bound = @('Execute', 'Full'); AcknowledgeCloudShellStorage = $false; OutputDirectory = './wbexport-rerun' }
    $rp = Get-WbRerunPlan -Model $model -Entries $rr
    $rc = Format-WbRerunCommand -Plan $rp -Run $runOpts
    $inc = @(@($rp.Units) + @($rp.Support))
    $rf = Write-WbRerunFile -Model $model -Entries $rr -Run $runOpts
    $rtxt = Get-Content -LiteralPath (Join-Path $script:Cfg.OutDir 'rerun-incompletos.txt') -Raw
    $script:RerunInfo = $null
    Check -Cond ((@($rp.Units) -join ',') -ceq 'iacusto_dia,int4' -and $inc -contains 'iasubsel' -and $inc -contains 'int4_tot' -and $inc -contains 'int4_dia' -and @($inc | Where-Object { $_ -in @('iacusto_mg', 'n0_rg', 'dfk_det', 'dfk', 'Workspace') }).Count -eq 0 -and $rc.Contains("-Include 'iacusto_dia','int4',") -and $rc.Contains('-Full -Zip -Release 1.0.15 -Language pt-br') -and $rc.Contains('-Period 30d') -and $rc.Contains("-Override '{""PeriodoCusto"":""PreviousMonth""}'") -and $rc.Contains("-SubscriptionId '$sub'") -and $rc -notmatch 'Bearer|Authorization|-MaxRows') -Name ('re-run command lists only incomplete units plus their selection sources and totals: ' + $rc)
    Check -Cond ($null -eq (Format-WbRerunCommand -Plan (Get-WbRerunPlan -Model $model -Entries (New-WbList)) -Run $runOpts) -and $rtxt -ceq $rf.Text -and $rtxt.Contains('# PT-BR:') -and $rtxt.Contains('# EN-US:') -and $rtxt.Contains($rc) -and $rtxt -notmatch 'Bearer|eyJ') -Name 'rerun-incompletos.txt has the PT-BR and EN-US lines and the exact command; nothing to re-run gives no command'
    $rrm = New-WbList
    $rrm.Add([ordered]@{ id = 'U910'; name = 'soc_health'; kind = 'Logs'; variant = $null; state = 'partial'; reason = $lf.Reason; sourceTruncated = $lf.SourceTruncated; notes = @() })
    $rrm.Add([ordered]@{ id = 'U911'; name = 'la0'; kind = 'Logs'; variant = $null; state = 'partial'; reason = $lm.Reason; sourceTruncated = $lm.SourceTruncated; notes = @() })
    $rrm.Add([ordered]@{ id = 'U912'; name = 'la1'; kind = 'Logs'; variant = $null; state = 'partial'; reason = $lf.Reason; sourceTruncated = $false; notes = @('incomplete query parameter(s): Workspace') })
    $rpm = Get-WbRerunPlan -Model $model -Entries $rrm
    Check -Cond ((@($rpm.Units) -join ',') -ceq 'la0,la1' -and (@($rpm.MissingTables) -join ',') -ceq 'soc_health') -Name 'rerun-incompletos leaves out a partial whose only cause is a table not present in the workspace'
    $rfm = Write-WbRerunFile -Model $model -Entries $rrm -Run $runOpts
    $script:RerunInfo = $null
    Check -Cond ($rfm.Text.Contains('tables not found or inaccessible (excluded): soc_health') -and $rfm.Text.Contains('tabela nao encontrada ou inacessivel (fora)') -and $rfm.Command -notmatch "'soc_health'") -Name 'rerun-incompletos.txt says missing/inaccessible sources are excluded and not in the rerun command'
    $onlyMissing = New-WbList
    $onlyMissing.Add([ordered]@{ id = 'U913'; name = 'soc_health_only'; kind = 'Logs'; variant = $null; state = 'partial'; reason = $lf.Reason; sourceTruncated = $lf.SourceTruncated; notes = @() })
    $onlyMissingRfm = Write-WbRerunFile -Model $model -Entries $onlyMissing -Run $runOpts
    $script:RerunInfo = $null
    Check -Cond ($onlyMissingRfm.Text.Contains('Nenhuma unidade elegivel para reexecucao nesta coleta.') -and $onlyMissingRfm.Text.Contains('No eligible units to rerun in this run.') -and -not $onlyMissingRfm.Command) -Name 'rerun-incompletos.txt reports no eligible rerun when all partial units are missing/inaccessible sources'
    $zipDir = Assert-WbOutputDirectory -Dir (Join-Path $outDir 'zip-test')
    $script:Cfg.Zip = $true
    $script:Cfg.SampleRows = 0
    $script:Cfg.OutDir = Join-Path $zipDir '_recovery'
    [void][System.IO.Directory]::CreateDirectory($script:Cfg.OutDir)
    Write-WbStatus -State 'running-export' -Manifest $null -TemplateName $tpl.Name -TemplateSha $tpl.Sha256
    $one = New-WbList
    $entry = [ordered]@{ id = 'mock'; name = 'mock'; kind = 'ARG'; state = 'ok' }
    Write-WbOutput -Entry $entry -Rows $paged.Rows
    Add-WbEntry -Entries $one -Entry $entry
    $riskEntry = [ordered]@{ id = 'mockrisk'; name = 'mockrisk'; kind = 'ARG'; state = 'ok' }
    $riskRows = New-WbList; $riskRows.Add([ordered]@{ a = '=HYPERLINK("x")'; b = '-1'; c = 'ok' })
    Write-WbOutput -Entry $riskEntry -Rows $riskRows
    Add-WbEntry -Entries $one -Entry $riskEntry
    $riskCsv = Get-Content -LiteralPath (Join-Path $script:Cfg.OutDir $riskEntry.files[0]) -Raw
    $riskJson = Get-Content -LiteralPath (Join-Path $script:Cfg.OutDir $riskEntry.files[1]) -Raw | ConvertFrom-Json
    Check -Cond ($riskEntry.csvNeutralizedCells -eq 2 -and $riskCsv.Contains("'=HYPERLINK") -and $riskCsv.Contains("'-1") -and $riskJson.rows[0].a -ceq '=HYPERLINK("x")' -and $riskJson.rows[0].b -ceq '-1') -Name 'CSV neutralized, JSON raw, count recorded in the entry'
    $saved = Get-Content -LiteralPath (Join-Path $script:Cfg.OutDir 'entries.jsonl') | ConvertFrom-Json
    Check -Cond ($saved.rowsWritten -eq 2 -and (Test-Path -LiteralPath (Join-Path $script:Cfg.OutDir $saved.files[1]))) -Name 'Recovery journal and completed data are readable before finalization'
    $zipManifest = Write-WbManifest -Template $tpl -Model $model -Entries $one -Pre $pre
    Check -Cond ($zipManifest.csvFormulaNeutralization.applied -and $zipManifest.csvFormulaNeutralization.dataCells -eq 2 -and $zipManifest.csvFormulaNeutralization.perFile.Contains('data/mockrisk_mockrisk.csv')) -Name 'manifest records the CSV neutralization statement and per-file counts'
    Write-WbStatus -State 'completed' -Manifest $zipManifest -TemplateName $tpl.Name -TemplateSha $tpl.Sha256
    $zipFile = Complete-WbZip -Directory $zipDir
    $readZip = [System.IO.Compression.ZipFile]::OpenRead($zipFile)
    try {
        $members = @($readZip.Entries.FullName)
        Check -Cond (@(Get-ChildItem -LiteralPath $zipDir -Force).Count -eq 1 -and @('status.json','manifest.json','summary.csv','entries.jsonl','data/mock_mock.json','data/mock_mock.csv').Where({ $_ -notin $members }).Count -eq 0) -Name 'Final ZIP has status, manifest, summary, journal and results; no staging remains'
    }
    finally { $readZip.Dispose() }
    $script:Cfg.OutDir = $outDir
    Write-Host ('Mock states: ' + (($m.entriesByState.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' '))
    $script:MockTransport = $null
    $script:WaitScaleMs = 1000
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
$script:PxAcceptedExporters = @('1.0.0', '1.0.1', '1.0.2', '1.0.3', '1.0.4', '1.0.5', '1.0.6', '1.0.7', '1.0.8', '1.0.9', '1.0.10', '1.0.11', '1.0.12', '1.0.13', '1.0.14', '1.0.15', '1.0.16', '1.0.17', '1.0.18', '1.0.19', '1.0.20', '1.0.21')
# Exporter versions whose CSV values carry the reversible formula-neutralization prefix.
$script:PxNeutralizedExporters = @('1.0.3', '1.0.4', '1.0.5', '1.0.6', '1.0.7', '1.0.8', '1.0.9', '1.0.10', '1.0.11', '1.0.12', '1.0.13', '1.0.14', '1.0.15', '1.0.16', '1.0.17', '1.0.18', '1.0.19', '1.0.20', '1.0.21')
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
# v1.0.12: supplementary worksheets for Copilot in Excel: the run scope and grids outside the nine Plano sources.
$script:PxSheetScope = 'Origem_Escopo'
$script:PxExtraSheets = [ordered]@{
    Origem_Alertas = 'd5'; Origem_AttackPaths = 'apid'; Origem_Herdadas = 'herd'; Origem_PIM_Elegiveis = 'pim0'
    Origem_PIM_Ativas = 'pim_ativ'; Origem_Identidade = 'idv'; Origem_Autoatribuicoes = 'auto'; Origem_PlanoDados = 'dados'; Origem_KVAccessPolicies = 'kvap'
}
$script:PxExtraColumns = @('Variante', 'Selecao')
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

function Restore-PxCsvCell([string]$Value, [string]$Label) {
    # Inverse of ConvertTo-WbCsvCell: a neutralized ZIP never has an unprefixed formula-like value.
    if ([string]::IsNullOrEmpty($Value)) { return $Value }
    if ([System.Array]::IndexOf($script:CsvRiskyLead, $Value[0]) -lt 0) { return $Value }
    if ($Value[0] -eq [char]"'" -and $Value.Length -gt 1 -and [System.Array]::IndexOf($script:CsvRiskyLead, $Value[1]) -ge 0) { return $Value.Substring(1) }
    throw "PX-CSV $Label has a value that is not in the exporter's neutralized form."
}

function Restore-PxCsvRow($Rows, [string]$Label) {
    for ($r = 1; $r -lt $Rows.Count; $r++) { $row = $Rows[$r]; for ($c = 0; $c -lt $row.Count; $c++) { $row[$c] = Restore-PxCsvCell -Value $row[$c] -Label $Label } }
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
                $d[$p.Name] = ConvertFrom-PxJsonElement -El $p.Value
            }
            return , $d
        }
        'Array' {
            $l = [System.Collections.Generic.List[object]]::new()
            foreach ($v in $El.EnumerateArray()) { $l.Add((ConvertFrom-PxJsonElement -El $v)) }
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
    try { return , (ConvertFrom-PxJsonElement -El $doc.RootElement) } finally { $doc.Dispose() }
}

function Get-PxField($Dict, [string]$Key, [string]$Label) {
    if ($Dict -isnot [System.Collections.Generic.Dictionary[string, object]]) { throw "PX-SCHEMA $Label is not a JSON object." }
    if (-not $Dict.ContainsKey($Key)) { throw "PX-SCHEMA $Label has no '$Key'." }
    return , $Dict[$Key]
}

function Get-PxText($Dict, [string]$Key, [string]$Label, [switch]$AllowNull, [switch]$AllowEmpty) {
    $v = Get-PxField -Dict $Dict -Key $Key -Label $Label
    if ($null -eq $v -and $AllowNull) { return $null }
    if ($v -isnot [string] -or ($v.Length -eq 0 -and -not $AllowEmpty)) { throw "PX-SCHEMA $Label '$Key' must be a $(if ($AllowEmpty) { 'string' } else { 'non-empty string' })." }
    return $v
}

function Get-PxCount($Dict, [string]$Key, [string]$Label) {
    $v = Get-PxField -Dict $Dict -Key $Key -Label $Label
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
    $text = Read-PxMemberText -Name $Name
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

function Assert-PxTableLimit($Table, [string]$Sheet) {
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

function ConvertTo-PxSelectionText($Selection) {
    if ($null -eq $Selection) { return '' }
    if ($Selection -isnot [System.Collections.IDictionary]) { return (ConvertTo-WbScalarString -Value $Selection) }
    $keys = [string[]]@($Selection.Keys); [Array]::Sort($keys, [StringComparer]::Ordinal)
    return ((@(foreach ($k in $keys) { $k + '=' + (ConvertTo-WbScalarString -Value $Selection[$k]) })) -join '; ')
}

function Get-PxScopeValue($Dict, [string]$Key) {
    if ($null -eq $Dict -or $Dict -isnot [System.Collections.IDictionary] -or -not (@($Dict.Keys) -ccontains $Key)) { return '' }
    $v = $Dict[$Key]
    if ($v -is [System.Collections.IList]) { return ((@($v) | ForEach-Object { ConvertTo-WbScalarString -Value $_ }) -join ', ') }
    return (ConvertTo-WbScalarString -Value $v)
}

function New-PxScopeTable {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Builds and returns an in-memory table only -- no external state is changed.')]
    param($Manifest, [string]$Exporter, [string]$Template)
    $scope = $null; $opt = $null
    if (@($Manifest.Keys) -ccontains 'scope') { $scope = $Manifest['scope'] }
    if (@($Manifest.Keys) -ccontains 'options') { $opt = $Manifest['options'] }
    $pairs = @(
        @('Tenant', (Get-PxScopeValue -Dict $scope -Key 'tenant')), @('ManagementGroup', (Get-PxScopeValue -Dict $scope -Key 'managementGroup')),
        @('Subscriptions', (Get-PxScopeValue -Dict $scope -Key 'subscriptions')), @('Workspace', (Get-PxScopeValue -Dict $scope -Key 'workspace')),
        @('WorkspaceVerified', (Get-PxScopeValue -Dict $scope -Key 'workspaceVerified')), @('ScopeNote', (Get-PxScopeValue -Dict $scope -Key 'note')),
        @('Period', (Get-PxScopeValue -Dict $opt -Key 'period')), @('EvidenceSource', (Get-PxScopeValue -Dict $opt -Key 'evidenceSource')),
        @('Full', (Get-PxScopeValue -Dict $opt -Key 'full')), @('SampleRows', (Get-PxScopeValue -Dict $opt -Key 'sampleRows')),
        @('SelectionVariants', (Get-PxScopeValue -Dict $opt -Key 'selectionVariants')), @('IncludeOnDemand', (Get-PxScopeValue -Dict $opt -Key 'includeOnDemand')),
        @('Overrides', (Get-PxScopeValue -Dict $opt -Key 'overrides')), @('RunStartUtc', (Get-PxScopeValue -Dict $Manifest -Key 'runStartUtc')),
        @('GeneratedUtc', (Get-PxScopeValue -Dict $Manifest -Key 'generatedUtc')), @('Release', (Get-PxScopeValue -Dict $Manifest -Key 'release')),
        @('Language', (Get-PxScopeValue -Dict $Manifest -Key 'language')), @('Exporter', $Exporter), @('Template', $Template))
    $rows = [System.Collections.Generic.List[string[]]]::new()
    foreach ($p in $pairs) { $rows.Add([string[]]@($p[0], $p[1], 'manifest.json')) }
    if (@($Manifest.Keys) -ccontains 'preflight') {
        foreach ($pf in @($Manifest['preflight'])) {
            if ($pf -is [System.Collections.IDictionary] -and [string]$pf['check'] -ceq 'subscription' -and (@($pf.Keys) -ccontains 'name')) { $rows.Add([string[]]@('SubscriptionName', ('{0} = /subscriptions/{1}' -f [string]$pf['name'], [string]$pf['id']), 'manifest.json')) }
        }
    }
    return @{ Header = [string[]]@('Campo', 'Valor', $script:PxSourceColumn); Rows = $rows }
}

# Union of the parts' columns (first appearance, case-insensitive), then Variante, Selecao and ArquivoOrigem.
function Join-PxExtraTable($Parts) {
    $columns = [System.Collections.Generic.List[string]]::new()
    $index = [System.Collections.Generic.Dictionary[string, int]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($p in $Parts) { foreach ($h in $p.Header) { if (-not $index.ContainsKey($h)) { $index[$h] = $columns.Count; $columns.Add($h) } } }
    foreach ($h in (@($script:PxExtraColumns) + $script:PxSourceColumn)) { $index[$h] = $columns.Count; $columns.Add($h) }
    $width = $columns.Count
    $rows = [System.Collections.Generic.List[string[]]]::new()
    foreach ($p in $Parts) {
        $map = [int[]]@(foreach ($h in $p.Header) { $index[$h] })
        for ($r = 1; $r -lt $p.Csv.Count; $r++) {
            $out = [string[]]::new($width)
            $src = $p.Csv[$r]
            for ($c = 0; $c -lt $map.Count; $c++) { $out[$map[$c]] = $src[$c] }
            $out[$width - 3] = $p.Variant; $out[$width - 2] = $p.Selection; $out[$width - 1] = $p.File
            $rows.Add($out)
        }
    }
    return @{ Header = $columns.ToArray(); Rows = $rows }
}

function Get-PxExtraUnitIndex($Entries) {
    $index = @{}
    foreach ($k in $script:PxExtraSheets.Keys) { $index[$script:PxExtraSheets[$k]] = $k }
    if (-not ($Entries | Where-Object { $_ -is [System.Collections.IDictionary] -and $_['name'] -ceq 'herd' } | Select-Object -First 1)) {
        $index['priv_herdadas'] = $index['herd']
    }
    return $index
}

function Get-PxTemplateRowCap($Entry) {
    if (-not $Entry.ContainsKey('templateRowCapRemoved') -or $null -eq $Entry['templateRowCapRemoved']) { return '' }
    return [string](Get-PxCount -Dict $Entry -Key 'templateRowCapRemoved' -Label 'manifest entry')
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

            $status = ConvertFrom-PxJsonText -Text (Read-PxMemberText -Name 'status.json') -Label 'status.json'
            $manifest = ConvertFrom-PxJsonText -Text (Read-PxMemberText -Name 'manifest.json') -Label 'manifest.json'
            if ((Get-PxText -Dict $status -Key 'state' -Label 'status.json') -cne 'completed') { throw 'PX-STATUS the export is not completed; recovery folders and partial archives are not accepted.' }
            if ((Get-PxText -Dict $status -Key 'mode' -Label 'status.json') -cne 'Execute' -or (Get-PxText -Dict $manifest -Key 'mode' -Label 'manifest.json') -cne 'Execute') { throw 'PX-STATUS only Execute exports have a summary to prepare.' }
            $exporter = Get-PxText -Dict $status -Key 'exporter' -Label 'status.json'
            if ($script:PxAcceptedExporters -notcontains $exporter -or (Get-PxText -Dict $manifest -Key 'exporter' -Label 'manifest.json') -cne $exporter) { throw "PX-STATUS exporter version '$exporter' is not an accepted ZIP layout ($($script:PxAcceptedExporters -join ', '))." }
            $tplSha = Get-PxText -Dict $status -Key 'templateSha256' -Label 'status.json'
            $tpl = Get-PxField -Dict $manifest -Key 'template' -Label 'manifest.json'
            $tplName = (Get-PxText -Dict $tpl -Key 'name' -Label 'manifest.template') -replace ' \(renamed copy\)$', ''
            if ((Get-PxText -Dict $tpl -Key 'sha256' -Label 'manifest.template') -cne $tplSha) { throw 'PX-STATUS template SHA-256 differs between status.json and manifest.json.' }
            $allowed = $false
            if ($script:PxLegacyTemplates.ContainsKey($exporter)) { $set = $script:PxLegacyTemplates[$exporter]; $allowed = $set.ContainsKey($tplName) -and (@($set[$tplName]) -ccontains $tplSha) }
            else { $allowed = $script:ReviewedTemplates.ContainsKey($tplName) -and (@($script:ReviewedTemplates[$tplName]) -ccontains $tplSha) }
            if (-not $allowed -or (Get-PxField -Dict $tpl -Key 'reviewed' -Label 'manifest.template') -ne $true) { throw 'PX-STATUS the export was not produced from a reviewed template in the SHA-256 allowlist.' }
            if ($exporter -ceq '1.0.0') { Write-Warning 'Exporter 1.0.0 ZIP: Plano sources kept the 1,000-row grid cap. Compare Origem_Resumo with Origem_Evidencias before using the evidence as complete.' }
            if ((Get-PxCount -Dict $status -Key 'requests' -Label 'status.json') -ne (Get-PxCount -Dict $manifest -Key 'requests' -Label 'manifest.json')) { throw 'PX-COUNT requests differ between status.json and manifest.json.' }
            $neutral = $manifest.ContainsKey('csvFormulaNeutralization')
            if (($script:PxNeutralizedExporters -ccontains $exporter) -ne $neutral) { throw "PX-SCHEMA csvFormulaNeutralization presence does not match exporter $exporter." }
            $entries = Get-PxField -Dict $manifest -Key 'entries' -Label 'manifest.json'
            if ($entries -isnot [System.Collections.Generic.List[object]] -or $entries.Count -lt 1) { throw 'PX-SCHEMA manifest.json has no entries.' }

            Write-PxProgress -Message "ZIP index: $($script:PxMembers.Count) members; status.json and manifest.json validated. Checking $($entries.Count) manifest entries (names and file presence; only the Plano, summary and supplementary CSV/JSON are parsed)"
            $byState = [ordered]@{}
            $keys = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
            $files = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
            $plan = [System.Collections.Generic.List[object]]::new()
            $planNo = 0
            $planSeen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
            $resumo = $null
            $resumoSeen = 0
            $extraByUnit = Get-PxExtraUnitIndex -Entries $entries
            $extra = [ordered]@{}
            foreach ($k in $script:PxExtraSheets.Keys) { $extra[$k] = [System.Collections.Generic.List[object]]::new() }
            for ($i = 0; $i -lt $entries.Count; $i++) {
                $e = $entries[$i]
                $label = "manifest entry $($i + 1)"
                $id = Get-PxText -Dict $e -Key 'id' -Label $label
                $name = Get-PxText -Dict $e -Key 'name' -Label $label
                [void](Get-PxText -Dict $e -Key 'kind' -Label $label)
                $variant = Get-PxText -Dict $e -Key 'variant' -Label $label -AllowNull -AllowEmpty
                $state = Get-PxText -Dict $e -Key 'state' -Label $label
                if ($id -notmatch '^[A-Za-z0-9_\-]+$' -or $state -notmatch '^[a-z][a-z0-9\-]*$') { throw "PX-SCHEMA $label has an invalid id or state." }
                if (-not $keys.Add("$id|$variant")) { throw "PX-SCHEMA $label repeats id and variant." }
                $byState[$state] = 1 + [int]$byState[$state]
                $written = Get-PxCount -Dict $e -Key 'rowsWritten' -Label $label
                $fetched = Get-PxCount -Dict $e -Key 'rowsFetched' -Label $label
                [void](Get-PxCount -Dict $e -Key 'rowsReturned' -Label $label)
                if ($written -gt $fetched) { throw "PX-COUNT $label wrote more rows than it fetched." }
                $list = Get-PxField -Dict $e -Key 'files' -Label $label
                if ($list -isnot [System.Collections.Generic.List[object]]) { throw "PX-SCHEMA $label files is not a list." }
                $isPlan = $script:PxPlanUnits -ccontains $name
                if ($isPlan) { [void]$planSeen.Add($name) }
                $isResumo = $name -ceq $script:PxSummaryUnit
                if ($isResumo) { $resumoSeen++; if ($resumoSeen -gt 1) { throw "PX-SCHEMA manifest.json has more than one $($script:PxSummaryUnit) entry." } }
                if ($list.Count -eq 0) {
                    if ($written -ne 0) { throw "PX-COUNT $label reports rowsWritten without data files." }
                    continue
                }
                $base = 'data/{0}_{1}{2}' -f $id, (Get-WbSafeName -Name $name), $(if ($variant) { '__' + (Get-WbSafeName -Name $variant) } else { '' })
                if ($list.Count -ne 2 -or $list[0] -cne "$base.csv" -or $list[1] -cne "$base.json") { throw "PX-SCHEMA $label data files do not match its id, name and variant." }
                foreach ($f in $list) {
                    if (-not $files.Add($f)) { throw "PX-SCHEMA $label reuses a data file of another entry." }
                    if (-not $script:PxMembers.ContainsKey($f)) { throw "PX-ZIP $label data file is missing: $f" }
                }
                if ($isResumo) {
                    $rcsv = ConvertFrom-PxCsv -Text (Read-PxMemberText -Name "$base.csv") -Label "$base.csv"
                    if ($neutral) { Restore-PxCsvRow -Rows $rcsv -Label "$base.csv" }
                    [string[]]$rh = @()
                    if ($rcsv.Count -gt 0) { $rh = $rcsv[0] }
                    if ([math]::Max(0, $rcsv.Count - 1) -ne $written) { throw "PX-COUNT $base.csv row count differs from manifest rowsWritten." }
                    foreach ($row in $rcsv) { if ($row.Count -ne $rh.Count) { throw "PX-SCHEMA $base.csv has rows of different widths." } }
                    $rn = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
                    foreach ($h in $rh) { if ([string]::IsNullOrWhiteSpace($h) -or -not $rn.Add($h) -or $h -ieq $script:PxSourceColumn) { throw "PX-SCHEMA $base.csv has an empty, repeated or reserved column name." } }
                    Test-PxDataJson -Name "$base.json" -Entry $e -CsvHeader $rh -Rows $written
                    $rrows = [System.Collections.Generic.List[string[]]]::new()
                    for ($r = 1; $r -lt $rcsv.Count; $r++) { $rrows.Add([string[]](@($rcsv[$r]) + "$base.csv")) }
                    if ($rh.Count -gt 0) { $resumo = @{ Header = [string[]](@($rh) + $script:PxSourceColumn); Rows = $rrows } }
                    continue
                }
                if ($extraByUnit.ContainsKey($name)) {
                    $xcsv = ConvertFrom-PxCsv -Text (Read-PxMemberText -Name "$base.csv") -Label "$base.csv"
                    if ($neutral) { Restore-PxCsvRow -Rows $xcsv -Label "$base.csv" }
                    [string[]]$xh = @()
                    if ($xcsv.Count -gt 0) { $xh = $xcsv[0] }
                    if ([math]::Max(0, $xcsv.Count - 1) -ne $written) { throw "PX-COUNT $base.csv row count differs from manifest rowsWritten." }
                    foreach ($row in $xcsv) { if ($row.Count -ne $xh.Count) { throw "PX-SCHEMA $base.csv has rows of different widths." } }
                    $xn = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
                    foreach ($h in $xh) { if ([string]::IsNullOrWhiteSpace($h) -or -not $xn.Add($h) -or $h -ieq $script:PxSourceColumn -or $script:PxExtraColumns -icontains $h) { throw "PX-SCHEMA $base.csv has an empty, repeated or reserved column name." } }
                    Test-PxDataJson -Name "$base.json" -Entry $e -CsvHeader $xh -Rows $written
                    $xsel = if (@($e.Keys) -ccontains 'selection') { ConvertTo-PxSelectionText -Selection $e['selection'] } else { '' }
                    $extra[$extraByUnit[$name]].Add(@{ Header = $xh; Csv = $xcsv; File = "$base.csv"; Variant = [string]$variant; Selection = $xsel })
                    continue
                }
                if (-not $isPlan) { continue }
                $planNo++
                $sw = [System.Diagnostics.Stopwatch]::StartNew()
                Write-PxProgress -Message "Plano source $planNo/$($script:PxPlanUnits.Count) $name ($id): reading $base.csv"
                $csv = ConvertFrom-PxCsv -Text (Read-PxMemberText -Name "$base.csv") -Label "$base.csv"
                if ($neutral) { Restore-PxCsvRow -Rows $csv -Label "$base.csv" }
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
                Test-PxDataJson -Name "$base.json" -Entry $e -CsvHeader $header -Rows $written
                Write-PxProgress -Message ("Plano source {0}/{1} {2}: {3} rows x {4} columns validated in {5} ms" -f $planNo, $script:PxPlanUnits.Count, $name, $dataRows, $header.Count, $sw.ElapsedMilliseconds)
                $plan.Add(@{ Entry = $e; File = "$base.csv"; Header = $header; Csv = $csv; Rows = $written })
            }
            foreach ($u in $script:PxPlanUnits) { if (-not $planSeen.Contains($u)) { throw "PX-SCHEMA manifest.json has no entry for Plano unit $u." } }
            foreach ($pair in @(@($status, 'status.json'), @($manifest, 'manifest.json'))) {
                $declared = Get-PxField -Dict $pair[0] -Key 'entriesByState' -Label $pair[1]
                if ($declared -isnot [System.Collections.Generic.Dictionary[string, object]] -or $declared.Count -ne $byState.Count) { throw "PX-COUNT entriesByState in $($pair[1]) differs from the manifest entries." }
                foreach ($k in $byState.Keys) { if (-not $declared.ContainsKey($k) -or [string]$declared[$k] -cne [string]$byState[$k]) { throw "PX-COUNT entriesByState in $($pair[1]) differs from the manifest entries." } }
            }

            Write-PxProgress -Message 'Manifest entries checked; reading summary.csv'
            $summary = ConvertFrom-PxCsv -Text (Read-PxMemberText -Name 'summary.csv') -Label 'summary.csv'
            if ($neutral) { Restore-PxCsvRow -Rows $summary -Label 'summary.csv' }
            if ($summary.Count -lt 1) { throw 'PX-SCHEMA summary.csv is empty.' }
            $sh = $summary[0]
            if ($sh.Count -ne $script:PxSummaryColumns.Count) { throw 'PX-SCHEMA summary.csv columns differ from the exporter summary schema.' }
            for ($c = 0; $c -lt $sh.Count; $c++) { if ($sh[$c] -cne $script:PxSummaryColumns[$c]) { throw 'PX-SCHEMA summary.csv columns differ from the exporter summary schema.' } }
            if ($summary.Count - 1 -ne $entries.Count) { throw "PX-COUNT summary.csv has $($summary.Count - 1) rows; manifest.json has $($entries.Count) entries." }
            for ($i = 0; $i -lt $entries.Count; $i++) {
                $row = $summary[$i + 1]
                if ($row.Count -ne $sh.Count) { throw "PX-SCHEMA summary.csv row $($i + 2) has $($row.Count) fields." }
                for ($c = 0; $c -lt $sh.Count; $c++) {
                    $expected = ConvertTo-PxSummaryText -Value (Get-PxField -Dict $entries[$i] -Key $sh[$c] -Label "manifest entry $($i + 1)") -Label "manifest entry $($i + 1) $($sh[$c])"
                    if ($row[$c] -cne $expected) { throw "PX-COUNT summary.csv row $($i + 2) column '$($sh[$c])' differs from manifest entry $($i + 1)." }
                }
            }

            Write-PxProgress -Message "summary.csv matches manifest field by field ($($entries.Count) rows); merging Plano rows"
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
            for ($i = 1; $i -lt $summary.Count; $i++) { $summaryRows.Add([string[]](@($summary[$i]) + (Get-PxTemplateRowCap -Entry $entries[$i - 1]))) }
            $result.Execution = @{ Header = [string[]](@($sh) + 'templateRowCapRemoved'); Rows = $summaryRows }
            $result.Evidence = @{ Header = $columns.ToArray(); Rows = $evidenceRows }
            if (-not $resumo) { $resumo = @{ Header = [string[]](@($script:PxSummaryFallbackHeader) + $script:PxSourceColumn); Rows = [System.Collections.Generic.List[string[]]]::new() } }
            $result.Summary = $resumo
            $result.Scope = New-PxScopeTable -Manifest $manifest -Exporter $exporter -Template $tplName
            $result.Extra = [ordered]@{}
            foreach ($k in $extra.Keys) { $result.Extra[$k] = Join-PxExtraTable -Parts $extra[$k] }
            $result.PlanEntries = @(foreach ($e in $entries) { if ($script:PxPlanUnits -ccontains $e['name']) { [pscustomobject]@{ Id = $e['id']; Name = $e['name']; Variant = $e['variant']; State = $e['state']; Rows = [int64]$e['rowsWritten'] } } })
            $result.ByState = $byState
            Write-PxProgress -Message "Merged $($evidenceRows.Count) evidence rows"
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
            for ($c = 0; $c -lt $cols; $c++) { $buffer[$r, $c] = Protect-PxCellText -Value $src[$c] }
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

function Test-PxXlsxPackage([string]$Path, [string[]]$Expected) {
    if (-not $Expected) { $Expected = @($script:PxSheetExecution, $script:PxSheetEvidence, $script:PxSheetSummary) }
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
        $bad = $sheets.Count -ne $Expected.Count -or $sheetParts -ne $Expected.Count
        for ($i = 0; -not $bad -and $i -lt $Expected.Count; $i++) { if ($sheets[$i] -cne $Expected[$i]) { $bad = $true } }
        if ($bad) { throw "PX-EXCEL the saved package must contain exactly these worksheets, in order: $($Expected -join ', ')." }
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
        $extraWs = [ordered]@{}; $prev = $ws3
        foreach ($k in $Data.ExtraSheets.Keys) { $w = $wb.Worksheets.Add([System.Reflection.Missing]::Value, $prev); $w.Name = $k; $extraWs[$k] = $w; $prev = $w }
        $pos = 4; foreach ($k in $extraWs.Keys) { if ($wb.Worksheets.Item($pos).Name -cne $k) { throw 'PX-EXCEL could not create the supplementary worksheets in order.' }; $pos++ }
        if ($wb.Sheets.Count -ne (3 + $extraWs.Count) -or $wb.Worksheets.Item(1).Name -cne $script:PxSheetExecution -or $wb.Worksheets.Item(2).Name -cne $script:PxSheetEvidence -or $wb.Worksheets.Item(3).Name -cne $script:PxSheetSummary) { throw 'PX-EXCEL could not create exactly the expected worksheets.' }
        Write-Host "Writing $($script:PxSheetExecution) ($($Data.Execution.Rows.Count) rows)..."
        Write-PxSheet -Sheet $ws1 -Table $Data.Execution
        Write-Host "Writing $($script:PxSheetEvidence) ($($Data.Evidence.Rows.Count) rows)..."
        Write-PxSheet -Sheet $ws2 -Table $Data.Evidence
        Write-Host "Writing $($script:PxSheetSummary) ($($Data.Summary.Rows.Count) rows)..."
        Write-PxSheet -Sheet $ws3 -Table $Data.Summary
        foreach ($k in $extraWs.Keys) { Write-Host "Writing $k ($($Data.ExtraSheets[$k].Rows.Count) rows)..."; Write-PxSheet -Sheet $extraWs[$k] -Table $Data.ExtraSheets[$k] }
        Write-Host 'Reading back every cell (text, no formulas)...'
        Test-PxSheet -Sheet $ws1 -Table $Data.Execution -Label $script:PxSheetExecution
        Test-PxSheet -Sheet $ws2 -Table $Data.Evidence -Label $script:PxSheetEvidence
        Test-PxSheet -Sheet $ws3 -Table $Data.Summary -Label $script:PxSheetSummary
        foreach ($k in $extraWs.Keys) { Test-PxSheet -Sheet $extraWs[$k] -Table $Data.ExtraSheets[$k] -Label $k }
        $ws1.Activate()
        try { $wb.RemovePersonalInformation = $true } catch { Write-Warning 'Excel did not accept RemovePersonalInformation; document properties may include the local Office user name.' }
        # Write and read back in manual mode (speed; cells are text), but save in automatic mode: Excel stores the
        # calculation mode in the file and whoever opens it next (or Copilot) would otherwise find it in manual.
        $xl.Calculation = -4105
        $wb.SaveAs($partial, 51)
        $saved = $true
        $wb.Close($false)
        $wb = $null
    }
    finally {
        if ($null -ne $wb) { try { $wb.Close($false) } catch { $null = $_ } }
        if ($null -ne $xl) { try { $xl.Quit() } catch { $null = $_ } ; [void][System.Runtime.InteropServices.Marshal]::FinalReleaseComObject($xl) }
        $wb = $null; $xl = $null; $ws1 = $null; $ws2 = $null; $ws3 = $null; $extraWs = $null; $prev = $null; $w = $null
        [GC]::Collect(); [GC]::WaitForPendingFinalizers()
        if (-not $saved -and [System.IO.File]::Exists($partial)) { Remove-Item -LiteralPath $partial -Force -ErrorAction SilentlyContinue }
    }
    try {
        Test-PxXlsxPackage -Path $partial -Expected (@($script:PxSheetExecution, $script:PxSheetEvidence, $script:PxSheetSummary) + @($Data.ExtraSheets.Keys))
        [System.IO.File]::Move($partial, $ExcelFull, $false)
    }
    catch {
        Remove-Item -LiteralPath $partial -Force -ErrorAction SilentlyContinue
        throw
    }
}

function Invoke-PxPrepareExcel([string]$Zip, [string]$Excel, [bool]$CheckOnly) {
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.ZipFile, System.Text.Json
    $zipFull = Resolve-PxPath -Path $Zip -Label '-ZipPath'
    if (-not [System.IO.File]::Exists($zipFull) -or [System.IO.Path]::GetExtension($zipFull) -ine '.zip') { throw "-ZipPath must point to an existing finalized .zip file: $zipFull" }
    if (-not $Excel) { $Excel = Join-Path ([System.IO.Path]::GetDirectoryName($zipFull)) ([System.IO.Path]::GetFileNameWithoutExtension($zipFull) + '-origens.xlsx') }
    $excelFull = Resolve-PxPath -Path $Excel -Label '-ExcelPath'
    Assert-PxPrivateOutput -Full $excelFull -CheckOnly $CheckOnly
    Write-PxProgress -Message 'Computing ZIP SHA-256'
    $shaBefore = Get-PxFileSha256 -Path $zipFull
    Write-PxProgress -Message "ZIP SHA-256 computed; reading finalized ZIP (read-only): $zipFull"
    $data = Read-PxExport -ZipFull $zipFull
    Write-PxProgress -Message 'ZIP read; checking Excel limits'
    Assert-PxTableLimit -Table $data.Execution -Sheet $script:PxSheetExecution
    Assert-PxTableLimit -Table $data.Evidence -Sheet $script:PxSheetEvidence
    Assert-PxTableLimit -Table $data.Summary -Sheet $script:PxSheetSummary
    $data.ExtraSheets = [ordered]@{}
    $data.ExtraSheets[$script:PxSheetScope] = $data.Scope
    foreach ($k in $data.Extra.Keys) { $data.ExtraSheets[$k] = $data.Extra[$k] }
    foreach ($k in $data.ExtraSheets.Keys) { Assert-PxTableLimit -Table $data.ExtraSheets[$k] -Sheet $k }
    $protected = 0
    foreach ($t in (@($data.Execution, $data.Evidence, $data.Summary) + @($data.ExtraSheets.Values))) { foreach ($row in $t.Rows) { foreach ($v in $row) { if (-not [string]::IsNullOrEmpty($v) -and [System.Array]::IndexOf($script:PxRiskyLead, $v[0]) -ge 0) { $protected++ } } } }
    Write-PxProgress -Message 'Limits and formula-protection scan done'
    Write-Host ("Exporter {0}; reviewed template {1}" -f $data.Exporter, $data.Template)
    Write-Host ("Entries by state: " + (($data.ByState.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' '))
    Write-Host 'Plano units (manifest order):'
    foreach ($p in $data.PlanEntries) { Write-Host ("  {0} {1}{2} state={3} rowsWritten={4}" -f $p.Id, $p.Name, $(if ($p.Variant) { " variant=$($p.Variant)" } else { '' }), $p.State, $p.Rows) }
    Write-Host ("{0}: {1} rows x {2} columns. {3}: {4} rows x {5} columns (source columns + {6})." -f $script:PxSheetExecution, $data.Execution.Rows.Count, $data.Execution.Header.Count, $script:PxSheetEvidence, $data.Evidence.Rows.Count, $data.Evidence.Header.Count, $script:PxSourceColumn)
    Write-Host ("{0}: {1} rows (rows per Plano source before the portal grid cap)." -f $script:PxSheetSummary, $data.Summary.Rows.Count)
    foreach ($k in $data.ExtraSheets.Keys) { Write-Host ("{0}: {1} rows x {2} columns." -f $k, $data.ExtraSheets[$k].Rows.Count, $data.ExtraSheets[$k].Header.Count) }
    Write-Host "Cells starting with = + - @ or an apostrophe (kept as literal text): $protected"
    if ($CheckOnly) {
        if ((Get-PxFileSha256 -Path $zipFull) -cne $shaBefore) { throw 'PX-ZIP changed while it was being read.' }
        Write-Host "Validation passed (-ValidateOnly). No workbook was created. Target would be: $excelFull"
        return
    }
    Save-PxWorkbook -Data $data -ExcelFull $excelFull
    if ((Get-PxFileSha256 -Path $zipFull) -cne $shaBefore) { throw 'PX-ZIP changed while it was being read; review the created workbook before use.' }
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
    if (-not $TemplatePath) { throw "Template $tplFile not found in the script folder or the sibling workbooks/ folder. The main branch ships only the current release; recover an older reviewed JSON from Git history and use -TemplatePath." }
}
if (-not (Test-Path -LiteralPath $TemplatePath)) { throw "Template not found: $TemplatePath (use -TemplatePath)." }
Add-Type -AssemblyName System.Web.HttpUtility, System.Text.Json

if ($SelfTest) {
    $f = Invoke-WbSelfTest -TplPath $TemplatePath
    exit ([int]($f -gt 0))
}

$mode = if ($Execute) { 'Execute' } else { 'Plan' }
$tpl = Get-WbTemplate -Path $TemplatePath
if ($mode -eq 'Execute' -and -not $tpl.Reviewed) { throw "Template SHA-256 $($tpl.Sha256) is not in the reviewed compact-template allowlist; refusing to execute." }
if (-not $tpl.Reviewed) { Write-Warning "Template SHA-256 $($tpl.Sha256) is not in the reviewed allowlist (plan only)." }
$model = Get-WbModel -Template $tpl
Initialize-WbConfig -Mode $mode
if ($Full -and ($PSBoundParameters.ContainsKey('MaxRows') -or $PSBoundParameters.ContainsKey('SampleRows'))) {
    throw '-Full cannot be combined with -MaxRows or -SampleRows.'
}
if (-not $OutputDirectory) { $OutputDirectory = Join-Path (Get-Location) ('wbexport-v' + $Release + '-' + $mode.ToLowerInvariant() + '-' + [datetime]::UtcNow.ToString('yyyyMMdd-HHmmss')) }
$pre = @()
if ($mode -eq 'Execute') {
    Assert-WbScopeArgument -Model $model
    if (-not $Zip) {
        if (-not (Get-Module -ListAvailable -Name Az.Accounts)) { throw 'Az.Accounts module is required for -Execute.' }
        Import-Module Az.Accounts -ErrorAction Stop
    }
}
else {
    if (-not $script:Cfg.Tenant) { $script:Cfg.Tenant = '00000000-0000-0000-0000-000000000000' }
    if (-not $script:Cfg.MG) { $script:Cfg.MG = '<management-group>' }
    if ($script:Cfg.SubList.Count -eq 0) { $script:Cfg.SubList = @('00000000-0000-0000-0000-000000000000'); [void]$script:Cfg.Subs.Add('00000000-0000-0000-0000-000000000000') }
    if ((Get-WbJsonDataValue -Pd $model.Params['Periodo']) -notcontains $Period) { throw "-Period must be one of: $((Get-WbJsonDataValue -Pd $model.Params['Periodo']) -join ', ')" }
    $script:Cfg.Overrides['Periodo'] = $Period
    foreach ($k in @($script:Cfg.Overrides.Keys)) { if ($k -ne 'Periodo') { $bad = Test-WbOverride -Model $model -Name $k -Value $script:Cfg.Overrides[$k]; if ($bad) { throw "Invalid -Override $k : $bad" } } }
    if ($script:Cfg.WorkspaceId) { $script:Cfg.WorkspaceCustomerId = '00000000-0000-0000-0000-000000000000' }
}
$privateDir = Assert-WbOutputDirectory -Dir $OutputDirectory
$script:Cfg.OutDir = $privateDir
if ($Zip) {
    $script:Cfg.OutDir = Join-Path $privateDir '_recovery'
    [void][System.IO.Directory]::CreateDirectory($script:Cfg.OutDir)
    Write-WbStatus -State 'running-preflight' -Manifest $null -TemplateName $tpl.Name -TemplateSha $tpl.Sha256
    Write-Host "Private recovery directory: $($script:Cfg.OutDir)"
}
$manifest = $null
try {
    if ($mode -eq 'Execute') {
        if ($Zip) {
            if (-not (Get-Module -ListAvailable -Name Az.Accounts)) { throw 'Az.Accounts module is required for -Execute.' }
            Import-Module Az.Accounts -ErrorAction Stop
        }
        $pre = Invoke-WbPreflight -Model $model
    }
    if ($Zip) { Write-WbStatus -State 'running-export' -Manifest $null -TemplateName $tpl.Name -TemplateSha $tpl.Sha256 }
    $entries = Invoke-WbRun -Model $model
    $rerun = $null
    if ($mode -eq 'Execute') {
        $rerunOv = [ordered]@{}
        foreach ($k in @($script:Cfg.Overrides.Keys | Sort-Object)) { if ($k -ne 'Periodo') { $rerunOv[$k] = $script:Cfg.Overrides[$k] } }
        $rerunOpts = @{ ScriptPath = $PSCommandPath; Full = [bool]$Full; Zip = [bool]$Zip; TemplatePath = $(if ($PSBoundParameters.ContainsKey('TemplatePath')) { $TemplatePath } else { $null }); Release = $Release; Language = $Language
            TenantId = $script:Cfg.Tenant; ManagementGroupId = $script:Cfg.MG; SubscriptionId = $script:Cfg.SubList; Period = $Period; WorkspaceResourceId = $WorkspaceResourceId
            Overrides = $rerunOv; SelectionVariants = $SelectionVariants; IncludeOnDemand = [bool]$IncludeOnDemand; AllowManagementGroupScope = [bool]$AllowManagementGroupScope
            MaxRows = $MaxRows; SampleRows = $SampleRows; MaxRequests = $MaxRequests; TimeoutSec = $TimeoutSec; Bound = @($PSBoundParameters.Keys); AcknowledgeCloudShellStorage = [bool]$AcknowledgeCloudShellStorage
            OutputDirectory = ($privateDir.TrimEnd('/', '\') + '-rerun-' + [datetime]::UtcNow.ToString('yyyyMMdd-HHmmss')) }
        $rerun = Write-WbRerunFile -Model $model -Entries $entries -Run $rerunOpts
    }
    $manifest = Write-WbManifest -Template $tpl -Model $model -Entries $entries -Pre $pre
    if ($Zip) {
        Write-WbStatus -State 'completed' -Manifest $manifest -TemplateName $tpl.Name -TemplateSha $tpl.Sha256
        $archive = Complete-WbZip -Directory $privateDir
        Write-Host "Final ZIP (private): $archive"
        $script:Cfg.OutDir = $privateDir
        if ($rerun) { [System.IO.File]::WriteAllText((Join-Path $privateDir 'rerun-incompletos.txt'), $rerun.Text, [System.Text.UTF8Encoding]::new($false)) }
    }
    Show-WbSummary -M $manifest
    if ($rerun) { Write-Host ''; Write-Host ('rerun-incompletos.txt: ' + (Join-Path $script:Cfg.OutDir 'rerun-incompletos.txt')); Write-Host $rerun.Text }
}
catch [System.Management.Automation.PipelineStoppedException] { throw }
catch {
    if ($Zip -and -not [System.IO.File]::Exists((Join-Path $privateDir 'workbook-export.zip'))) {
        try {
            Write-WbStatus -State 'failed' -Manifest $manifest -TemplateName $tpl.Name -TemplateSha $tpl.Sha256
            Add-WbJournal -Name 'failures' -Record @{ type = $_.Exception.GetType().Name; errorId = $_.FullyQualifiedErrorId }
        }
        catch { $null = $_ }
    }
    throw
}
#endregion
