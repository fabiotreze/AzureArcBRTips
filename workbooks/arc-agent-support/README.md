# Azure Arc Connected Machine Agent version comparison

> **Personal, independent project**, not official Microsoft software or documentation, with no institutional endorsement ([disclaimer](../../DISCLAIMER.md) · [security policy](../../SECURITY.md)). GitHub Copilot in VS Code assisted with authoring, with human review; the workbook runs predefined queries, without generative AI. Check results against official sources and test outside production. Version comparison does not determine support. Keep environment data, exports and diagnostics private.

**Current version: 5.3.5** · **Languages:** English / Português · **Mode:** read-only queries. Deploying or saving creates or updates a workbook resource; agents and servers are not changed.

[English](README.md) · [Português](README.pt-BR.md) · [Changelog](CHANGELOG.md) · Workbook file: [`arc-agent-support-workbook.json`](../arc-agent-support-workbook.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-agent-support-azuredeploy.json)

## What it answers

Azure Monitor workbook for Azure Arc-enabled servers:

1. How do installed agents compare with the **operational reference and configured minimum**?
2. What evidence exists about **automatic agent upgrade**, connection and the last attempt?
3. Which servers and extension diagnostics need review, and what **OS evidence** is reported?

Key concepts:

- **Version comparison is operational.** Minor-version distance does not measure release age, Microsoft support or security. Azure Resource Graph (ARG) is eventually consistent, so `Connected` does not prove the version is current. Inventory shows `VersionSource` and `ConnectionStatus` separately.
- **Reference.** Read from Azure unless `LatestOverride` is set (see [Rules](#rules-edit-mode)). Downloads use exact versions; download-only overrides do not change the comparison.
- **Configuration Manager inventory.** The [connector](https://learn.microsoft.com/azure/azure-arc/servers/configuration-manager-connector-overview#view-machine-inventory) can publish devices without the agent. `InventorySource` separates linked devices from the site connector (`kind = ConfigManagerConnector`). A linked device without `agentVersion` and with a blank status or `AwaitingConnection` is *Inventory only*: listed, but excluded from agent, disconnection and upgrade metrics. Elsewhere, a blank status is unreported, not disconnected ([Machines API](https://learn.microsoft.com/rest/api/hybridcompute/machines/get?view=rest-hybridcompute-2026-09-01#statustypes), [ARG samples](https://learn.microsoft.com/azure/azure-arc/servers/resource-graph-samples); checked 2026-12-19).
- **OS coverage.** Inventory shows reported OS name, SKU, version and architecture plus a dated summary of both official OS tables: a reference for manual checks, **not a support classifier**. Per the [prerequisites](https://learn.microsoft.com/azure/azure-arc/servers/prerequisites), OS versions absent from both tables are unsupported (a failed local match does not prove it), and the final compatible agent is serviced for 12 months after its final release. AlmaLinux 8 and Oracle Linux 8 have architecture-specific exceptions (ARM64 final 1.69, not an x86-64 cap); check client-use and ARM64 feature restrictions (verified 2026-11-12). Do not infer end dates; for ambiguities, open a Microsoft support ticket.

## Quick path

1. Select subscriptions, language and filters.
2. **Overview**: review the servers that need action.
3. **Inventory** and **Auto-upgrade**: inspect the evidence.
4. As needed: **Latest & paths**, **Advisor**, **Policy**, **Extensions**.
5. Validate against official sources before changing anything.

## Tabs

| Tab | What it shows |
|---|---|
| 1-2 Overview | Connection, configured floor, version comparison and upgrade metrics, plus the inventory-only count. *At reference* and *Ahead of reference* are combined only in the tile. Disabled with minimum met is a recommendation. Optional charts (*Show distribution charts*) run 6 extra queries. |
| 3 Advisor | Recommendations and later connection changes; freshness and resolution not established; counts may overlap. |
| 4 Inventory | Up to 1000 servers, reported OS fields and dated reference tables; OS lifecycle not verified. |
| 5 Auto-upgrade | Minimum version met (not full eligibility), settings, blockers and last attempt; local prerequisites not verified. |
| 6 Latest & paths | Reference, exact downloads, aggregated blockers and OS-compatible next steps; no rollout or downgrade recommendation. |
| 7 Policy | Matching policy evaluations; no results does not prove no assignments. |
| 8 Extensions | Publisher/type/region, exact versions, catalog counts and diagnostics; selecting a row fills the comparison grids. No support verdict. |

*Show guide* adds the legend, methodology and official sources; *Show changelog* (Edit mode) shows the editorial history. The Version comparison filter keeps the internal name `SupportFilter` for compatibility.

Extension catalogs come from the tenant-level [regional metadata API](https://learn.microsoft.com/rest/api/hybridcompute/extension-metadata-v-2/list) (verified 2026-11-12) through [ARM GETARRAY](https://learn.microsoft.com/azure/azure-monitor/visualize/workbooks-data-sources#azure-resource-manager) (verified 2026-11-06). They apply to the selected publisher, type and region, not to a universal OS matrix. With no versions returned, the outlook stays unknown; enabled automatic upgrade does not guarantee rollout.

### Rules (Edit mode)

| Parameter | Default | Meaning |
|---|---|---|
| `SupportWindow` | 12 minor versions | Operational distance, **not months or support**. The [release notes](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes) state the general last-year policy; the [OS deprecation policy](https://learn.microsoft.com/azure/azure-arc/servers/prerequisites#azure-connected-machine-agent-os-support-and-deprecation) covers final compatible agents (verified 2026-11-12). |
| `AutoUpgradeTolerance` | 1 | Heuristic, not a guarantee (Microsoft rolls out in batches and retries failures). *On track* also requires connectivity and no failed last attempt. |
| `MinAutoUpgradeVersion` | 1.67 | Minimum version only. Other [requirements](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade), not validated here: Windows RemoteSigned, Linux cron running, public Azure cloud; local `automaticupgrade.blocklocally` prevails (verified 2026-11-12). |
| `SecurityFloorVersion` | 1.61 | Cross-OS threshold, not a vulnerability detector. [CVE-2026-26117](https://www.cve.org/CVERecord?id=CVE-2026-26117) (<1.61) and [CVE-2025-49692](https://www.cve.org/CVERecord?id=CVE-2025-49692) (<1.49) describe Windows only; [CVE-2025-26627](https://www.cve.org/CVERecord?id=CVE-2025-26627) is the Installer (<1.0.10). Meeting it does not certify security (checked 2026-11-12). |
| `LatestOverride` | empty | Manual reference from the release notes. When filled, it **takes priority over every other source** (it is not a maximum), even if Azure reports a higher version: update or clear it after each release. |

Without an override, *Latest* is the highest reported reference (optionally including the fleet maximum). A missing per-OS target can use the other OS target, shown in `LatestSource`; that is not package-compatibility evidence. Azure references can lag the release notes; downloads default to the API-confirmed version.

### Data model

Every relationship is a `join` inside a query; ARG has no stored foreign keys (checked 2026-11-12).

```mermaid
erDiagram
    SUBSCRIPTION ||--o{ MACHINE : "subscriptionId"
    MACHINE ||--o{ EXTENSION : "id prefix before /extensions/"
    MACHINE ||--o{ ADVISOR_RECOMMENDATION : "properties.resourceMetadata.resourceId = id"
    MACHINE ||--o{ POLICY_STATE : "properties.resourceId = id"
    POLICY_STATE }o--|| POLICY_DEFINITION : "properties.policyDefinitionId"
    MACHINE }o--|| FLEET_REFERENCE : "osType (hidden parameter FleetRef, no join)"
```

Tables: `resources`, `resourcecontainers` (subscription name only), `advisorresources` and `policyresources`. The hidden `FleetRef` parameter (highest installed, desired and last-attempt version per OS, plus the catalog list) is computed once per load instead of a self-join per query. Learn limits (checked 2026-11-12): at most 3 `join`/`union` per query, and one cross-table join unless all are Resources with ResourceContainers ([query language](https://learn.microsoft.com/azure/governance/resource-graph/concepts/query-language)).

## Requirements

- Query: **Reader** on the selected subscriptions or management group.
- Deploy or save: permission to create or update the workbook resource.
- Optional validation: PowerShell 7+ and Az.Accounts.

## Import

- **Deploy to Azure** button above → subscription and resource group → open in *Azure Monitor → Workbooks*.
- **Azure CLI**:

  ```azurecli
  az deployment group create -g <resource-group> --template-uri https://raw.githubusercontent.com/fabiotreze/AzureArcBRTips/main/templates/arc-agent-support-azuredeploy.json
  ```

- **Manual**: Workbooks → New → *Advanced Editor* (`</>`) → paste [`arc-agent-support-workbook.json`](../arc-agent-support-workbook.json) → Apply → Save.

**Update:** add `--parameters workbookId=<existing-workbook-guid>`; otherwise [`newGuid()`](https://learn.microsoft.com/azure/azure-resource-manager/templates/template-functions-string#newguid) creates another workbook (verified 2026-11-06). Export the current resource first (rollback) and pin `main` to the reviewed commit SHA.

**Publish:** follow the [revision tracking workflow](CHANGELOG.md#azure-revision-tracking): record the currently published Azure revision in the new editorial row **before** saving. A GitHub push alone does not update a deployed workbook.

## Validation performed

| Date | Scope | Result |
|---|---|---|
| 2026-11-12 | Offline | 51 mock tests, workbook invariants and 16 contract unit assertions passed; 73 anonymous live semantic cases passed |
| 2026-11-12 | 28 machines, EN and PT | 719 successful query records per language (70 cache hits; 375 extension-target cases); DryRun 22 and Burst 24 per language, HTTP 429 recovered |
| 2026-11-12 | Metadata contract | 0 FAIL, 0 WARN, 0 UNVERIFIED, 27 DOCUMENTED, 388 OK/FREEFORM |
| 2026-11-12 | `FleetRef` performance, 13,860 machines | Former self-join: 1.0-1.4 s per query (`inventory` 2.6 s); constants instead of the join: 0.3-0.5 s (lower bound); `FleetRef` timing **not measured**. On 612 machines, 16 of 17 queries identical (`inventory`: text order only) |
| 2026-11-13 | Extension diagnostics, 612 machines | "Diagnostic review" grouped from 57 rows to 7 (197 servers); each SQL unhealthy condition forced in a test copy |

Not verified: portal rendering, clicks in PT and EN, and every filter combination. Details per change: [CHANGELOG](CHANGELOG.md).

**SDK cross-check (2026-11-12).** The Azure SDK for Python reference (azure-mgmt-hybridcompute) lists the fields read here; its `status` values omit Expired, which the Learn Overview page mentions and a large tenant showed. `settings` is free-form, so SQL `settings.*` keys are not confirmed ([PAYG guide](../arc-sql-payg-readiness/README.md#known-limits)). `DOCUMENTED` means first-party evidence outside the typed schema, not that a field is populated.

### Run the checks yourself (optional)

Scripts: [query harness](../../scripts/Test-ArcWorkbookQueries.ps1), [semantic cases](../../scripts/Test-ArcAgentSemantics.ps1), [contract checker](../../scripts/Test-ArcWorkbookContract.ps1). Run them from the repository root in PowerShell 7, after `Connect-AzAccount -Tenant <tenant-id>`. All steps are read-only; the scripts never start an interactive login.

1. **Offline lint.** Checks parameters and counts queries per tab, with no Azure call.

   ```powershell
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook.json -DryRun
   pwsh -NoProfile -File ./scripts/Test-ArcWorkbookQueries.Tests.ps1
   ```

   You get: queries per tab and mock test results. Check: `$LASTEXITCODE` is `0`.

2. **Queries in your tenant.** Runs every visible query once per language.

   ```powershell
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook.json -Subscriptions <subscription-id> -Language EN
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook.json -Subscriptions <subscription-id> -Language PT
   ```

   You get: `./workbook-test-results/results_<timestamp>.csv` (status, rows, duration, HTTP 429, completeness); keep it private and delete it after review. Check: "No failed queries or parameter failures." and exit code `0`.

3. **Filters and drill-down.** Tests each filter value one at a time and simulates clicking the first 3 extension rows.

   ```powershell
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook.json -Subscriptions <subscription-id> -FilterCombos OneFactor -ExtensionDrill 3
   ```

   You get: a new CSV. Check: exit code `0`; rows marked **Skipped (aguarda seleção)** wait for a row selection and are not failures.

4. **Semantics and contract.** Runs anonymous cases from the real KQL and compares the workbook with public REST specs and Learn.

   ```powershell
   ./scripts/Test-ArcAgentSemantics.ps1 -Subscription <subscription-id>
   ./scripts/Test-ArcWorkbookContract.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook.json
   ```

   You get: "All N anonymous semantic cases passed." and a `Contract check:` line with counts per status. Check: 0 FAIL and exit code `0`.

<details>
<summary>Options and edge cases</summary>

| Option | Script | Effect |
|---|---|---|
| `-Language EN\|PT` | queries | Workbook language; default `PT`. Repeat tests in both |
| `-FilterCombos Subsets` | queries | All non-empty filter subsets plus explicit All (options available in that run; not free-text inputs) |
| `-CacheQueries` | queries | Runs identical expanded queries once (`CacheHit=True`); not for latency or throttling tests. `-Burst` never uses it |
| `-AllExtensionTargets` | queries | With `-ExtensionDrill`, tests every target version offered |
| `-SetParam @{ ShowCharts = 'Yes' }` | queries | Sets parameters before dependent ones are resolved |
| `-Burst -ThrottleLimit 4` | queries | Runs a tab's queries in parallel, as the portal does (default limit 40). HTTP 429 retries honor `Retry-After` or quota reset; quotas vary ([throttling guidance](https://learn.microsoft.com/azure/governance/resource-graph/concepts/guidance-for-throttled-requests)) |
| `-CacheDir <new folder>` | contract | Refreshes public metadata |
| `-Live -Subscriptions <subscription-id>` | contract | Measures field population; fails if the query fails or is incomplete |

Exit code `1`: query or parameter failures (also in the red summary), unresolved tokens or **INCOMPLETE** results. Exactly 10,000 rows are complete only when response metadata confirms it. Free-form fields such as `detectedProperties.architecture` do not establish OS support. None of this replaces clicking through the portal.

</details>

## Official documentation

- [Manage Azure Connected Machine agent versions](https://learn.microsoft.com/azure/azure-arc/servers/manage-agent) · [Resolve Advisor recommendations for Arc-enabled servers](https://learn.microsoft.com/azure/azure-arc/servers/resolve-azure-advisor-recommendations)
- [Agent release notes](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes)
- [OS prerequisites and both lifecycle tables](https://learn.microsoft.com/azure/azure-arc/servers/prerequisites) · [Automatic agent upgrade](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade)
- [Extension management and individual extension documentation](https://learn.microsoft.com/azure/azure-arc/servers/manage-vm-extensions)

## Preview features

| Item | Where it is used | Source | Checked on |
|---|---|---|---|
| Microsoft.HybridCompute api-version `2024-05-20-preview` | *Official sources* table: REST call that enables automatic upgrade (not used by any query) | [Automatically upgrade the agent](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade) | 2026-12-20 |

The queries use api-versions without the `-preview` suffix (`ApiVersion` 2025-01-13, `ExtApiVersion` 2026-09-01). Preview items can change or be withdrawn; the workbook is not updated automatically, so check their status at each review.

## Known limits

- **Extension diagnostics.** Summary and per-server detail share rules for `healthIssues`, `SystemErrors` and `InstancesStatus` (also inside text). Not a universal health parser:

  | Reported condition | Category |
  |---|---|
  | Provisioning failure | Failure |
  | SQL extension `Succeeded` without the healthy agent marker, `uploadStatus : OK` or a recent `timestampUTC` (UTC date window of [Microsoft's troubleshooting query](https://learn.microsoft.com/sql/sql-server/azure-arc/troubleshoot-extension), checked 2026-12-19) | Health warning |
  | Plugin failure inside an otherwise healthy SQL message | Diagnostic review |
  | Explicit success message only | Not assessed (not proof of health or support) |

  Settings such as `AutomaticBackups: Suspended` are not classified; review machine connectivity separately. *Issue* masks some identifiers for grouping but does not anonymize; raw messages stay in the per-server grid. *Last reported by extension (UTC)* is the newest timestamp the extension wrote (SQL agent `timestampUTC`, Defender for SQL `TimestampUTC`), not when the problem started.
- **Defender for SQL `Inactive`.** A *Health warning* such as `SQLFCI: Inactive - Failed to initiated all workers` with provisioning `Succeeded` is a per-instance state, not an installation failure. [Troubleshoot Defender for SQL on Machines](https://learn.microsoft.com/en-us/azure/defender-for-cloud/troubleshoot-sql-machines-guide): only active instances are protected; restart SQL Server, check permissions, make the instance active. That exact text is undocumented (cause not verified; ask Microsoft support); no agent impact was found.
- **Versions and catalogs.** References use exact `latest` lookups; downloads use an exact `major.minor` (leave the download override empty for the current reference; an unavailable version returns an API error). An empty extension catalog does not prove retirement.
- **Time and rows.** `DaysInStatus` and `DaysInCurrentState` measure time since the last state change, not total time disconnected for expired servers. Grids are limited to 1,000 rows where configured; they are not a fleet export.
- **Maintenance.** After each agent release, check the [release notes](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes), update or clear `LatestOverride`, and re-verify the dated OS tables. The workbook keeps no complete release-date catalog.
