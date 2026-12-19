# SQL Server enabled by Azure Arc – PAYG Readiness Workbook

Azure Workbook that shows, in one place, how ready your **SQL Server instances enabled by Azure Arc** are for **pay-as-you-go (PAYG)** licensing, and what to check before and after a transition.

> **Personal, independent project.** This workbook is not official Microsoft software or documentation and carries no institutional endorsement. See the [disclaimer](../../DISCLAIMER.md) and [security policy](../../SECURITY.md).
>
> **AI assistance and human review.** GitHub Copilot in VS Code assisted with authoring. This workbook runs predefined queries without generative AI. Check the results against official sources and test outside production. Keep environment data, exports and diagnostics private.
>
> **Scope:** Core counts are estimates. Confirm entitlement through your licensing process and charges in Cost Management.

**Version:** 2.5.3 · **Languages:** English / Português (switch with the *Language* parameter) · **Mode:** read-only queries (Azure Resource Graph). Deploying or saving creates or updates a workbook resource, without changing the inventoried servers or their licensing.

[Português](README.pt-BR.md) · [Changelog](CHANGELOG.md) · Workbook file: [`arc-sql-payg-readiness-workbook.json`](../arc-sql-payg-readiness-workbook.json)

For publication, follow the [revision tracking workflow](CHANGELOG.md#azure-revision-tracking). Record the currently published Azure revision in the new editorial row **before** saving; Azure generates the next revision automatically. GitHub publication alone does not update a deployed workbook.

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-sql-payg-readiness-azuredeploy.json)

## What it answers
- Which Arc-enabled SQL Server instances are already PAYG, which are not, and which license types are in use (LicenseOnly, Paid, PAYG).
- Which hosts the pinned Microsoft `manage-payg-transition.ps1` sample might select and which hosts need review first.
- Which signals need verification before transition: SQL extension, ESU for SQL Server 2014/2016, **CSP consent for recurring PAYG billing**, connectivity, pCore billing-plan alignment and auto-deploy tags.
- A per-host core-capacity approximation (minimum 4; Standard 24 through SQL Server 2022 and 32 for 2025 on VMs and unknown form factors, all physical cores on physical machines; free editions 0), with unknown values preserved, and VM versus physical signals. This is not a licensing requirement or billing meter.

The Standard limits describe [engine compute capacity](https://learn.microsoft.com/sql/sql-server/compute-capacity-limits-by-edition-of-sql-server), not a universal billing cap. Mixed hosts use the limit of their Standard instances, not a Developer instance's version. Reconcile physical-host and VM licensing separately using [Microsoft Learn](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing) and Cost Management. On physical machines the cap is not applied: Learn says a physical host without VMs is billed for all its physical cores based on the highest edition installed (verified on 2026-11-13). Sockets are not evaluated. Verified on 2026-11-06.

**Connection evidence:** A machine resource can exist as [Configuration Manager connected inventory](https://learn.microsoft.com/azure/azure-arc/servers/configuration-manager-connector-overview#view-machine-inventory) without agent telemetry on the device. A missing status or `AwaitingConnection` calls for validation, not a disconnection finding. The workbook keeps actual SQL instances and extensions as its evidence. Days in an Arc state do not establish the billing interval. Check usage and charges separately using the [Microsoft billing FAQ](https://learn.microsoft.com/sql/sql-server/azure-arc/faq#pay-as-you-go-billing).

## Guided path (8 steps)
1. **Scope**: select the subscriptions.
2. **Baseline** (Summary): compare hosts with SQL instances and hosts with an Arc machine in ARG. Review unconfirmed Arc connections, the license mix and high-priority hosts.
3. **Fix the base** (Inventory, Validation): hosts without an Arc machine, disconnected agents, missing extension.
4. **Triage** (PAYG review): 🔴 then 🟠; decide which hosts to exclude.
5. **Cores** (Architecture): VM versus physical, core estimate, pCore.
6. **Prerequisites** (Validation): ESU, CSP consent, tags, SQLServerLicense, pCore.
7. **Dry run**: official script with `-ReportOnly`, compared with *Script would select (ARG)*.
8. **Pilot and confirm**: `-WaitForCompletion` on a small set, Cost Management, auto-deploy tag.

The *How to use* tab explains each step (where to look, what to do, when it is done) and has buttons that jump to each tab and links to the script and Microsoft Learn pages.

## Before/after snapshot scripts (optional, outside the workbook)

The workbook queries recent control-plane changes using `resourcechanges`. [Microsoft Learn](https://learn.microsoft.com/azure/governance/resource-graph/changes/resource-graph-changes) documents 14 days of searchable history (checked on 2026-12-19). Entries or values may be missing or truncated. No results does not prove that no changes occurred or establish billed usage.

Use the optional [exporter](../../scripts/Export-ArcSqlPaygSnapshot.ps1) when you need before/after state for direct PAYG or a physical core license. It uses PowerShell 7 and Az.Accounts with an existing context, reads ARG and writes local CSVs. The [comparator](../../scripts/Compare-ArcSqlPaygSnapshot.ps1) works offline. Run from the repository root with the same explicit subscription scope each time:

```powershell
$subscriptionId = '<subscription-id>'
$before = .\scripts\Export-ArcSqlPaygSnapshot.ps1 -Label Before -Subscriptions $subscriptionId
# After a separately authorized change, wait for the intended state to appear in ARG.
$after = .\scripts\Export-ArcSqlPaygSnapshot.ps1 -Label After -Subscriptions $subscriptionId
.\scripts\Compare-ArcSqlPaygSnapshot.ps1 -Before $before -After $after
```

- One row per host. `Scenario`: `DirectPAYG` (LicenseType PAYG), `PhysicalCoreLicense` (UsePhysicalCoreLicense applied), `NotPAYG`, `Unknown` (no Arc machine or no extension).
- `Check` is `OK` or `ATTENTION`. The `Findings` column also carries informational codes such as `CONSENT_NOT_REPORTED`, which do not by themselves change `Check`.
- Compare lists scenario transitions, changed fields per host, and, with `-PlannedHostsCsv` (column `MachineName` or `HostId`), whether each planned host is `CONVERTED`, `CONVERTED_WITH_ATTENTION`, `NOT_CONVERTED` or `NOT_FOUND_AFTER`.
- The exporter follows available continuation tokens and does not publish a partial snapshot. ARG results can lag and the four reads do not form an atomic point-in-time view. Use the same exporter version for both captures to avoid reporting changes in the estimate as changes to a host.
- CSV files can contain host names and subscription IDs. Keep them out of Git and discard them after comparison unless an approved retention requirement applies. See the [offline tests](../../scripts/Test-ArcSqlPaygSnapshot.Tests.ps1).

## Tabs
| Tab | Use it for |
|---|---|
| How to use | Purpose, 8-step guided path with direct links, limits |
| Summary | Hosts with SQL instances, hosts with an Arc machine in ARG, instances without a visible machine, unconfirmed Arc connections, license mix, versions and support status |
| PAYG review / exports | Per-host priority, what the script would convert, next action, reconciliation backlog |
| Complete inventory / export | Per-host evidence with search and an export option. The grid setting is 10,000 rows and does not guarantee complete results |
| Architecture / sizing | VM versus physical signal, core estimate, pCore and unlimited virtualization options |
| SQL on Azure VMs | `Microsoft.SqlVirtualMachine` (Azure VMs, not Arc): PAYG / AHUB / DR by edition and a paid-edition review list. Missing values and defensive `NotSet` and `Unknown` comparisons are shown as Not reported. These two literals are not in the [2023-10-01 API enums](https://learn.microsoft.com/azure/templates/microsoft.sqlvirtualmachine/2023-10-01/sqlvirtualmachines) |
| Validation | ESU, CSP consent, connectivity, pCore, auto-deploy tags, missing extension, PAYG change history (ARG `resourcechanges`) |
| References | Official documentation used |

## Requirements
- Azure Reader (or higher) on the subscriptions you select.
- Azure Resource Graph access. No extra resource provider or agent is needed in the workbook itself.
- Servers and SQL instances already onboarded to Azure Arc with the SQL Server extension.

## Import
1. Azure portal → **Monitor** (or **Azure Arc**) → **Workbooks** → **New**.
2. Open the **Advanced Editor** (`</>`), choose **Gallery Template**, paste the content of [`arc-sql-payg-readiness-workbook.json`](../arc-sql-payg-readiness-workbook.json) and select **Apply**.
3. Select **Save**, choose the subscription, resource group and region.

For an **ARM update**, reuse the existing resource GUID:

```azurecli
az deployment group create --resource-group <resource-group> --template-file templates/arc-sql-payg-readiness-azuredeploy.json --parameters workbookId=<existing-workbook-guid>
```

The default `newGuid()` creates a new workbook when omitted; see [ARM behavior](https://learn.microsoft.com/azure/azure-resource-manager/templates/template-functions-string#newguid) (verified on 2026-11-06). Back up the current resource before updating. For reproducibility with remote templates, replace `main` with the reviewed commit SHA. Retain the previous template and the same GUID for rollback.

## Validation performed
- The Validation tab contains up to 10 queries. Limit parallel requests, especially when testing multiple tabs. The harness retries the request that received HTTP 429, using the response's retry or quota headers when provided. See [ARG throttling guidance](https://learn.microsoft.com/azure/governance/resource-graph/concepts/guidance-for-throttled-requests).
- Test scripts: [`scripts/Test-ArcWorkbookQueries.ps1`](../../scripts/Test-ArcWorkbookQueries.ps1).
- The validator applies `-SetParam` before resolving dependent parameters and exits **1** for query failures, unresolved tokens or parameter failures; otherwise **0**. Parameter failures appear in the CSV and the red final summary. Offline mock regression tests: `pwsh -NoProfile -File .\scripts\Test-ArcWorkbookQueries.Tests.ps1` (from the repository root).
- Parameters awaiting only query row-selection exports are reported as **Skipped (aguarda seleção)** without failing normal execution; export names are discovered from query metadata. Drill-down validation remains strict, and unresolved non-selection tokens still fail.
- A small lab does not prove behavior at scale. Validate in your own environment before using the results for decisions.

The harness uses ARG REST pagination metadata; **INCOMPLETE** results fail validation, including in Burst mode. Host-level inventory/review queries retain `id` for continuation tokens. A 10,000-row grid setting does not guarantee that the data source returned every record. See [ARG pagination](https://learn.microsoft.com/azure/governance/resource-graph/concepts/work-with-data) and [workbook limits](https://learn.microsoft.com/azure/azure-monitor/visualize/workbooks-limits) (verified on 2026-11-06).

Run `-DryRun`, normal mode and `-Burst` in both languages with an explicit `-Subscriptions <subscription-id>` scope. Test every tab and guided-path button in the portal too; API tests do not verify rendering or navigation.

## Official documentation
- [Manage SQL Server license and billing](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing)
- [Transition to pay-as-you-go](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition)
- [Auto-deploy the SQL Server extension](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-autodeploy)
- [Manage license type at scale](https://learn.microsoft.com/sql/sql-server/manage-license-type-at-scale)
- [Extended Security Updates](https://learn.microsoft.com/sql/sql-server/azure-arc/extended-security-updates)
- [`manage-payg-transition.ps1` (sql-server-samples)](https://github.com/microsoft/sql-server-samples/blob/e1163bff690ef8b3109d83dd139ffdf1a40219da/samples/manage/manage-payg-transition/manage-payg-transition.ps1)

## Known limits
- The "would the script convert?" column approximates selection by the pinned sample (commit `e1163bf`). It neither runs the sample nor predicts the result of a transition. The current Microsoft sample documents a separate [recurring billing consent workflow](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition#recurring-billing-consent). Review the applicable workflow and obtain approval before making changes.
- The workbook cannot see entitlement (Software Assurance), billing or CSP agreements.
- ESU hints in the grid carry no dates. Per the Microsoft Learn lifecycle pages (verified on 2026-11-10), extended support ended for [SQL Server 2014](https://learn.microsoft.com/lifecycle/products/sql-server-2014) on 2024-07-09 and for [SQL Server 2016](https://learn.microsoft.com/lifecycle/products/sql-server-2016) on 2026-07-14; ESU year boundaries were not verified here.
- Microsoft documents the free-form SQL extension settings `LicenseType`, `UsePhysicalCoreLicense.IsApplied` and `enableExtendedSecurityUpdates` in [configuration examples](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-configuration#query-the-sql-server-configuration). The [consent guidance and linked sample](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition#recurring-billing-consent) cover `ConsentToRecurringPAYG.Consented` (checked on 2026-12-19). The shared validator reports them as `DOCUMENTED`, including when matched as history keys. That does not make them typed ARM properties or guarantee that ARG returns them. It reports `Unknown` and `NotSet` as `DEFENSIVE` rather than enum values.
- For pCore, the workbook compares plans of `Activated` [SQLServerLicense resources](https://learn.microsoft.com/azure/templates/microsoft.azurearcdata/2026-01-01/sqlserverlicenses) visible in the same subscription. Verify actual coverage and scope separately. A matching plan does not establish that the license covers the host.
- Azure Resource Graph returns at most 1,000 records per request. Whether the Workbooks grid pages to its configured 10,000-row limit remains unverified. Confirm completeness in large environments before relying on an export.
