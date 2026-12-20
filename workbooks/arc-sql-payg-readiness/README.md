# SQL Server enabled by Azure Arc – PAYG Readiness Workbook

> **Personal, independent project**, not official Microsoft software or documentation, with no institutional endorsement ([disclaimer](../../DISCLAIMER.md) · [security policy](../../SECURITY.md)). GitHub Copilot in VS Code assisted with authoring, with human review; the workbook runs predefined queries, without generative AI. Check results against official sources and test outside production. Core counts are estimates: confirm entitlement in your licensing process and charges in Cost Management. Keep environment data, exports and diagnostics private.

**Current version: 2.5.3** · **Languages:** English / Português · **Mode:** read-only queries (Azure Resource Graph). Deploying or saving creates or updates a workbook resource; servers and licensing are not changed.

[English](README.md) · [Português](README.pt-BR.md) · [Changelog](CHANGELOG.md) · Workbook file: [`arc-sql-payg-readiness-workbook.json`](../arc-sql-payg-readiness-workbook.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-sql-payg-readiness-azuredeploy.json)

## What it answers

How ready **SQL Server instances enabled by Azure Arc** are for **pay-as-you-go (PAYG)**:

- License types in use (LicenseOnly, Paid, PAYG).
- Which hosts the pinned Microsoft `manage-payg-transition.ps1` sample might select, and which need review first.
- Prerequisites: SQL extension, ESU (SQL Server 2014/2016), **CSP consent for recurring PAYG billing**, connectivity, pCore plan, auto-deploy tags.
- A per-host core estimate (not a licensing requirement or billing meter):

| Host | Estimate |
|---|---|
| Any | Minimum 4; unknown values kept |
| VM or unknown form factor, Standard | Up to 24 through SQL Server 2022, 32 for 2025 ([engine compute capacity](https://learn.microsoft.com/sql/sql-server/compute-capacity-limits-by-edition-of-sql-server), not a billing cap) |
| Physical | All physical cores (Learn: a host without VMs is billed for all of them at its highest edition; verified 2026-11-13) |
| Free editions only | 0 |

Mixed hosts use their Standard instances' limit; sockets are not evaluated. Reconcile with [Microsoft Learn](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing) and Cost Management (verified 2026-11-06).

A missing status or `AwaitingConnection` needs validation, not a disconnection finding ([Configuration Manager inventory](https://learn.microsoft.com/azure/azure-arc/servers/configuration-manager-connector-overview#view-machine-inventory) has no agent telemetry). Days in an Arc state are not the billing interval ([billing FAQ](https://learn.microsoft.com/sql/sql-server/azure-arc/faq#pay-as-you-go-billing)).

## Quick path

1. Select the subscriptions and follow the 8 steps in **How to use** (buttons open each tab).
2. **Dry run**: official script with `-ReportOnly`, compared with *Script would select (ARG)*.
3. **Pilot and confirm**: `-WaitForCompletion` on a small set, Cost Management, auto-deploy tag.

### Before/after snapshot (optional)

`resourcechanges` keeps 14 days of history ([Learn](https://learn.microsoft.com/azure/governance/resource-graph/changes/resource-graph-changes), checked 2026-12-19) and may miss entries. To record a direct PAYG or physical core license change, run the read-only [exporter](../../scripts/Export-ArcSqlPaygSnapshot.ps1) and offline [comparator](../../scripts/Compare-ArcSqlPaygSnapshot.ps1) from the repository root, in one PowerShell 7 session with Az.Accounts.

1. **Before**: one row per host.

   ```powershell
   $subscriptionId = '<subscription-id>'
   $before = ./scripts/Export-ArcSqlPaygSnapshot.ps1 -Label Before -Subscriptions $subscriptionId
   ```

   Result: `./arc-payg-snapshots/snapshot_Before_<timestamp>.csv`. Check: no "Some subscriptions returned no Arc data" warning.

2. **After**: once the separately authorized change shows in ARG.

   ```powershell
   $after = ./scripts/Export-ArcSqlPaygSnapshot.ps1 -Label After -Subscriptions $subscriptionId
   ```

   Result: `snapshot_After_<timestamp>.csv`. Check: same as step 1.

3. **Compare** (offline).

   ```powershell
   ./scripts/Compare-ArcSqlPaygSnapshot.ps1 -Before $before -After $after
   ```

   Result: scenario transitions on screen and `compare_<timestamp>.csv`. Check: converted hosts show `NotPAYG -> DirectPAYG` or `NotPAYG -> PhysicalCoreLicense`; review each *ATTENTION* host.

<details>
<summary>Columns, options and edge cases</summary>

| Item | Meaning |
|---|---|
| `Scenario` | `DirectPAYG` (LicenseType PAYG), `PhysicalCoreLicense` (UsePhysicalCoreLicense applied), `NotPAYG`, `Unknown` (no Arc machine or extension) |
| `Check` | `OK` or `ATTENTION`; informational `Findings` such as `CONSENT_NOT_REPORTED` do not change it |
| `-PlannedHostsCsv <file>` | Comparator: hosts you planned (`MachineName` or `HostId` column) get `CONVERTED`, `CONVERTED_WITH_ATTENTION`, `NOT_CONVERTED` or `NOT_FOUND_AFTER` |

No partial snapshot is written; ARG can lag, and the four reads are not atomic. Use the same exporter version twice. CSVs hold host names and subscription IDs: keep them out of Git and delete them after use ([offline tests](../../scripts/Test-ArcSqlPaygSnapshot.Tests.ps1)).

</details>

## Tabs

| Tab | Use it for |
|---|---|
| How to use | 8-step path, limits |
| Summary | SQL hosts versus Arc machines, connections, license mix, versions, support |
| PAYG review / exports | Priority, script selection, next action |
| Complete inventory / export | Per-host evidence, search, export |
| Architecture / sizing | VM versus physical, cores, pCore, unlimited virtualization |
| SQL on Azure VMs | `Microsoft.SqlVirtualMachine` (not Arc): PAYG / AHUB / DR by edition; missing, `NotSet` and `Unknown` show as Not reported (the last two are not [API enums](https://learn.microsoft.com/azure/templates/microsoft.sqlvirtualmachine/2023-10-01/sqlvirtualmachines)) |
| External validations | ESU, CSP consent, connectivity, pCore, tags, extension, PAYG change history (up to 10 queries) |
| References / execution | Sources |

## Requirements

- **Reader** (or higher) on the selected subscriptions, for Azure Resource Graph; no extra provider or agent.
- SQL Server instances in Azure Arc with the SQL Server extension.
- Optional scripts: PowerShell 7 and Az.Accounts.

## Import

- **Deploy to Azure** button above, or
- Portal: **Monitor** (or **Azure Arc**) → **Workbooks** → **New** → **Advanced Editor** (`</>`) → **Gallery Template** → paste [`arc-sql-payg-readiness-workbook.json`](../arc-sql-payg-readiness-workbook.json) → **Apply** → **Save**.

**Update with ARM:** reuse the GUID, or [`newGuid()`](https://learn.microsoft.com/azure/azure-resource-manager/templates/template-functions-string#newguid) creates another workbook (verified 2026-11-06). Back up first; pin remote templates to a reviewed commit.

```azurecli
az deployment group create --resource-group <resource-group> --template-file templates/arc-sql-payg-readiness-azuredeploy.json --parameters workbookId=<existing-workbook-guid>
```

**Publish:** record the published Azure revision in the new editorial row **before** saving ([revision tracking](CHANGELOG.md#azure-revision-tracking)). A GitHub push does not update Azure.

## Validation performed

The shared [harness](../../scripts/Test-ArcWorkbookQueries.ps1) runs the queries read-only; **INCOMPLETE** results fail (also in Burst), and host-level queries keep `id` for paging. A small lab does not prove behavior at scale.

### Run the checks yourself (optional)

From the repository root, in PowerShell 7 signed in with Az.Accounts:

1. **Offline lint** (no Azure call).

   ```powershell
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath ./workbooks/arc-sql-payg-readiness-workbook.json -DryRun
   ```

   Check: `$LASTEXITCODE` is `0`.

2. **Queries in EN, PT and in parallel** (`-Burst`; HTTP 429 is retried, see [throttling guidance](https://learn.microsoft.com/azure/governance/resource-graph/concepts/guidance-for-throttled-requests)).

   ```powershell
   $wb = './workbooks/arc-sql-payg-readiness-workbook.json'
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Language EN
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Language PT
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Burst
   ```

   Result: a `./workbook-test-results/results_<timestamp>.csv` per run (keep private). Check: "No failed queries or parameter failures." and exit code `0`; **Skipped (aguarda seleção)** only awaits a row selection.

Then click every tab and guided-path button in the portal: API tests miss rendering and navigation.

## Official documentation

- [Manage SQL Server license and billing](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing)
- [Transition to pay-as-you-go](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition)
- [Auto-deploy the SQL Server extension](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-autodeploy)
- [Manage license type at scale](https://learn.microsoft.com/sql/sql-server/manage-license-type-at-scale)
- [Extended Security Updates](https://learn.microsoft.com/sql/sql-server/azure-arc/extended-security-updates)
- [`manage-payg-transition.ps1` (sql-server-samples)](https://github.com/microsoft/sql-server-samples/blob/e1163bff690ef8b3109d83dd139ffdf1a40219da/samples/manage/manage-payg-transition/manage-payg-transition.ps1)

## Known limits

- *Script would select (ARG)* approximates the sample pinned at commit `e1163bf`; it neither runs it nor predicts the result. Review the separate [recurring billing consent workflow](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition#recurring-billing-consent) and get approval before any change.
- Entitlement (Software Assurance), billing and CSP agreements are not visible.
- ESU hints have no dates. Per Learn (verified 2026-11-10), extended support ended for [SQL Server 2014](https://learn.microsoft.com/lifecycle/products/sql-server-2014) on 2024-07-09 and [SQL Server 2016](https://learn.microsoft.com/lifecycle/products/sql-server-2016) on 2026-07-14; ESU year boundaries not verified.
- `LicenseType`, `UsePhysicalCoreLicense.IsApplied`, `enableExtendedSecurityUpdates` ([configuration examples](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-configuration#query-the-sql-server-configuration)) and `ConsentToRecurringPAYG.Consented` ([consent guidance](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition#recurring-billing-consent), checked 2026-12-19) are free-form (validator: `DOCUMENTED`), not typed ARM properties; ARG may omit them. `Unknown`/`NotSet` are `DEFENSIVE`, not enums.
- pCore compares plans of `Activated` [SQLServerLicense resources](https://learn.microsoft.com/azure/templates/microsoft.azurearcdata/2026-01-01/sqlserverlicenses) in the same subscription; a match does not prove coverage.
- ARG returns at most 1,000 records per request; paging to the 10,000-row grid setting is not verified ([ARG pagination](https://learn.microsoft.com/azure/governance/resource-graph/concepts/work-with-data), [workbook limits](https://learn.microsoft.com/azure/azure-monitor/visualize/workbooks-limits); verified 2026-11-06). Confirm completeness before relying on an export.
