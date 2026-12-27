# Azure Arc SQL Server PAYG Readiness

> Created with AI assistance; AI-generated content may be inaccurate. Review the results before you share or use them. Whoever uses the results is responsible for analyzing them and for where and how they are used.
>
> Independent project, not affiliated with or endorsed by Microsoft. [Disclaimer](../../DISCLAIMER.md) · [Security policy](../../SECURITY.md)

**Current version: 2.11.3** · **Language:** English · **Mode:** read-only queries (Azure Resource Graph). Deploying or saving creates or updates a workbook resource; servers and licensing are not changed.

[Changelog](CHANGELOG.md) · [References](REFERENCES.md) · Workbook file: [`arc-sql-payg-readiness-workbook.json`](../arc-sql-payg-readiness-workbook.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-sql-payg-readiness-azuredeploy.json)

## What it answers

How ready **SQL Server instances enabled by Azure Arc** are for **pay-as-you-go (PAYG)**:

- License types in use (LicenseOnly, Paid, PAYG) and hosts without an Arc machine, Arc connection or SQL extension.
- Which hosts the pinned Microsoft `manage-payg-transition.ps1` sample might select, and what would change for them — this workbook does not execute, call, or depend on that script; see Limits.
- Prerequisites: SQL extension, ESU (SQL Server 2014/2016), **CSP consent for recurring PAYG billing**, connectivity, pCore plan, auto-deploy tags.
- A per-host core estimate (not a licensing requirement or billing meter).

## Quick path

1. Select the subscriptions and open **How to use**; use the top bar to follow the steps described in the guide. Set **Guidance** to On for the full text.
2. **PAYG review:** read *ArcStatus*, *ExtensionState*, *ConversionRisk* and *ReviewReasons* per host.
3. **Dry run:** official script with `-ReportOnly`, compared with *Script would select (ARG)*.
4. **Pilot and confirm:** `-WaitForCompletion` on a small set, Cost Management, auto-deploy tag.

## Tabs

| Tab | Use it for |
|---|---|
| How to use | 8-step path and buttons |
| Summary | SQL hosts versus Arc machines, connection, extension, license mix, versions, support |
| PAYG review | Per-host facts, script selection, conversion risk, next action; reconciliation backlog |
| Inventory | Per-host evidence, search, export |
| Architecture and cores | VM versus physical, cores, pCore, unlimited virtualization |
| SQL on Azure VMs | `Microsoft.SqlVirtualMachine` (not Arc): PAYG, AHUB and DR by edition |
| Validations | ESU, CSP consent, connectivity, OS and agent support, pCore, tags, extension, PAYG change history |
| References | Execution path, sources, last five versions |

## Requirements and permissions

- **Reader** (or higher) on the selected subscriptions, for Azure Resource Graph; no extra provider or agent.
- SQL Server instances in Azure Arc with the SQL Server extension.
- Optional scripts: PowerShell 7 and Az.Accounts.

## Deployment and import

- **Deploy to Azure** uses the [English ARM template](../../templates/arc-sql-payg-readiness-azuredeploy.json) from `main`. Availability does not imply portal validation. This edition is independent, with no language switch.
- Portal: **Monitor** (or **Azure Arc**) → **Workbooks** → **New** → **Advanced Editor** (`</>`) → **Gallery Template** → paste [`arc-sql-payg-readiness-workbook.json`](../arc-sql-payg-readiness-workbook.json) → **Apply** → **Save**.

**Update with ARM:** reuse this edition’s GUID, or [`newGuid()`](https://learn.microsoft.com/azure/azure-resource-manager/templates/template-functions-string#newguid) creates another workbook. Back up first; pin remote templates to a reviewed commit. A GitHub push does not update a deployed workbook.

```azurecli
az deployment group create --resource-group <resource-group> --template-file templates/arc-sql-payg-readiness-azuredeploy.json --parameters workbookId=<existing-workbook-guid>
```

## Interpretation

- **No own priority or score.** Rows are ordered by *CoreEstimateNotBilling* (highest first), then *MachineName*.
- **Icons** (text always next to the icon): *success* = expected state (`Connected`, `Succeeded`, no risk signal, documented requirement met); *warning* = differs from the expected state or a documented requirement is not met; *critical* = failure reported by the source (`Failed`); *info* = recorded fact; *unknown* = no data or not visible.
- **ReviewReasons** lists the facts found for a host: no Arc machine, Arc connection not confirmed, SQL extension missing or not Succeeded, conversion with risk, HA/DR, free/test edition, LicenseType not set, SQL discovery not true, SQL 2014/2016 without ESU, other-cloud VM, Server+CAL. The *Reconciliation backlog* lists hosts with a review reason plus hosts the script would not select that are not PAYG.
- **Core estimate** (not billing):

| Host | Estimate |
|---|---|
| Any | Minimum 4; unknown values kept |
| Standard (VM, physical or unknown form factor) | Up to 24 through SQL Server 2022, 32 for 2025 ([engine compute capacity](https://learn.microsoft.com/sql/sql-server/compute-capacity-limits-by-edition-of-sql-server); [Learn billing](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing) states 24 virtual or physical cores; verified 2026-12-23) |
| Physical, other editions | All physical cores (Learn: a host without VMs is billed for all of them at its highest edition; verified 2026-11-13) |
| Free editions only | 0 |

- A missing status or `AwaitingConnection` needs validation, not a disconnection finding. Days in an Arc state are not the billing interval ([billing FAQ](https://learn.microsoft.com/sql/sql-server/azure-arc/faq#pay-as-you-go-billing)).

## Optional steps

**Before/after snapshots.** `resourcechanges` keeps 14 days and may miss entries ([Learn](https://learn.microsoft.com/azure/governance/resource-graph/changes/resource-graph-changes), checked 2026-12-19). To record PAYG or pCore changes, use the read-only [exporter](../../scripts/Export-ArcSqlPaygSnapshot.ps1) and offline [comparator](../../scripts/Compare-ArcSqlPaygSnapshot.ps1) from the repository root (PowerShell 7, Az.Accounts):

```powershell
$subscriptionId = '<subscription-id>'
$before = ./scripts/Export-ArcSqlPaygSnapshot.ps1 -Label Before -Subscriptions $subscriptionId
# after the separately authorized change shows in ARG:
$after = ./scripts/Export-ArcSqlPaygSnapshot.ps1 -Label After -Subscriptions $subscriptionId
./scripts/Compare-ArcSqlPaygSnapshot.ps1 -Before $before -After $after
```

Keep each snapshot CSV and its `.csv.scope.json` private. Different requested scopes block comparison; missing metadata triggers a warning. Matching scopes do not verify visibility. `Added`/`Removed` indicate presence in only one capture. Empty snapshots or comparisons contain headers only.

Compare `LicenseType` and review *ATTENTION* hosts. `-PlannedHostsCsv <file>` requires `HostId` or `MachineName` per host. It checks observed configuration, not billing or transitions. Use `HostId` for `AMBIGUOUS_AFTER`; review pCore without a matching active PAYG plan.

**Run the query checks yourself.** Start with offline lint, then run queries against this edition (HTTP 429 is retried):

```powershell
$wb = './workbooks/arc-sql-payg-readiness-workbook.json'
./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -DryRun -Language EN
./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Language EN
./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Burst -Language EN
```

Check: "No failed queries or parameter failures." and exit code `0`. Results go to `./workbook-test-results/` (keep them private).

## Preview features

| Item | Where it is used | Source | Status |
|---|---|---|---|
| Azure Extension for SQL Server on Linux | Inventory and Validations include Linux extension evidence | [Release notes](https://learn.microsoft.com/sql/sql-server/azure-arc/release-notes#preview) | Preview (checked on 2026-12-25) |

## Validation performed

- Published 2.6.3 (2026-12-21): both editions were deployed by the user from their own public **Deploy to Azure** buttons; a screenshot confirmed the workbook resources were present. Navigation had been spot-checked separately in a lab (How to use → Inventory, scope kept at All, Arc SQL host rows returned); not exhaustive.
- Historical, before publication — local candidate: offline comparison of template embedding, filters, navigation, queries and icons against the baseline. Earlier checks covered the harness in dry-run and mock mode and showed the *Reconciliation backlog* filter selected the same rows as 2.5.3 in the offline emulation.
- The shared [harness](../../scripts/Test-ArcWorkbookQueries.ps1) runs the queries read-only; **INCOMPLETE** results fail. A small lab does not prove behavior at scale.
- This revision was checked offline in both languages. Live queries, deployment and portal behavior were not re-verified.

## Official documentation

- [Manage SQL Server license and billing](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing)
- [Transition to pay-as-you-go](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition)
- [Auto-deploy the SQL Server extension](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-autodeploy)
- [Manage license type at scale](https://learn.microsoft.com/sql/sql-server/manage-license-type-at-scale)
- [Extended Security Updates](https://learn.microsoft.com/sql/sql-server/azure-arc/extended-security-updates)
- [`manage-payg-transition.ps1` (sql-server-samples)](https://github.com/microsoft/sql-server-samples/blob/e1163bff690ef8b3109d83dd139ffdf1a40219da/samples/manage/manage-payg-transition/manage-payg-transition.ps1)
- [Workbook renderers and icon names](https://learn.microsoft.com/azure/azure-monitor/visualize/workbooks-renderers)

## Limits

- **This workbook does not execute, call, or depend on `manage-payg-transition.ps1`.** *Script would select (ARG)* is this workbook's own, independent, best-effort approximation of the sample pinned at commit `e1163bf`'s Arc-selection logic — it neither runs the script nor predicts its result, and it can diverge from it (the script joins by name; this workbook joins by resource ID). Always treat the script's own `-ReportOnly` CSV as authoritative before converting any host. Review the separate [recurring billing consent workflow](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition#recurring-billing-consent) and get approval before any change.
- Entitlement (Software Assurance), billing and CSP agreements are not visible.
- ESU hints do not calculate eligibility dates. Extended support ended in July 2024 for [SQL Server 2014](https://learn.microsoft.com/lifecycle/products/sql-server-2014) and July 2026 for [SQL Server 2016](https://learn.microsoft.com/lifecycle/products/sql-server-2016) (checked on 2026-12-25). Check exact ESU billing dates separately.
- `LicenseType`, `UsePhysicalCoreLicense.IsApplied`, `enableExtendedSecurityUpdates` and `ConsentToRecurringPAYG.Consented` are free-form settings ([configuration](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-configuration#query-the-sql-server-configuration)), not typed ARM properties; ARG may omit them.
- pCore compares `Activated` [SQLServerLicense plans](https://learn.microsoft.com/azure/templates/microsoft.azurearcdata/2026-01-01/sqlserverlicenses) in the matching tenant, subscription or resource group. A match is a candidate, not coverage.
- Release-month tables are static. Unmapped agent/extension versions and release months at the window boundary need source review, not a support verdict.
- ARG returns at most 1,000 records per request; paging to the 10,000-row grid setting is not verified ([workbook limits](https://learn.microsoft.com/azure/azure-monitor/visualize/workbooks-limits)). Confirm completeness before relying on an export.

## Notice, AI use and attributions

The AI notice is at the top of this guide and in the workbook footer; tool details are in the [disclaimer](../../DISCLAIMER.md). The workbook runs predefined queries and does not use generative AI at run time. Third-party names and trademarks belong to their owners. Code: [LICENSE](../../LICENSE); documentation: [LICENSE-DOCS](../../LICENSE-DOCS).
