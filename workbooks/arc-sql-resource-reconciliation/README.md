# Azure Arc SQL - Resource Reconciliation Workbook

> **Personal, independent project**, not official Microsoft software or documentation, with no institutional endorsement ([disclaimer](../../DISCLAIMER.md) · [security policy](../../SECURITY.md)). GitHub Copilot in VS Code assisted with authoring, with human review; the workbook runs predefined queries, without generative AI. Check results against official sources and test outside production. Findings are candidates for investigation: verify relationships through direct resource provider reads before concluding. Keep environment data, exports and diagnostics private.

**Current version: 1.2.12** · **Languages:** English / Português · **Mode:** read-only queries. Deploying or saving creates or updates a workbook resource; SQL servers and licenses are not changed.

[English](README.md) · [Português](README.pt-BR.md) · [Changelog](CHANGELOG.md) · [Workbook JSON](../arc-sql-resource-reconciliation-workbook.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-sql-resource-reconciliation-azuredeploy.json)

## What it answers

- Which SQL resources have missing or unexpected container/parent relationships in ARG?
- Which instances sit on a host that is not Connected or lacks the SQL extension, and which extensions report health or upload problems?
- Which FCI, availability group or license metadata is incomplete, unhealthy or inconsistent?

Only exceptions and inconclusive evidence are shown. Known Azure VM containers are excluded; a missing parent not attributable to Arc or Azure VM stays a candidate. Subscription-level licenses are not joined to machines.

## Quick path

1. Import the JSON; select subscriptions and language.
2. Review **Relationships**, **Connectivity**, **FCI**, **Availability Groups** and **Licenses**.
3. Before investigating a finding, follow the **Validation guide**: check IDs, access and API version, then read child and parent directly ([outcomes](#direct-read-outcomes)).
4. To help refine queries, share only sanitized results (no credentials, resource IDs, machine names or exports).

## Tabs

Resource model (ARG types; arrows from child to parent). The workbook reports gaps in these relationships, without creating them. SQL managed instance, data controller and Kubernetes resources are out of scope.

```mermaid
flowchart TD
    M["Arc machine<br/>hybridcompute/machines<br/>Windows or Linux"]
    X["SQL extension<br/>WindowsAgent.SqlServer or LinuxAgent.SqlServer"]

    subgraph INST["Created by the extension: azurearcdata/sqlserverinstances"]
        I1["Standalone instance<br/>default or named, several per machine"]
        I2["FCI<br/>consolidated + one projection per node"]
        I3["Instance in an AG"]
    end

    DB["Databases<br/>sqlserverinstances/databases"]
    AG["Availability groups<br/>WSFC, distributed, contained, clusterless"]
    LIC["SQL or ESU license<br/>subscription scope"]

    X -->|"installed on"| M
    I1 -->|"containerResourceId"| M
    I2 -->|"containerResourceId"| M
    I3 -->|"containerResourceId"| M
    DB --> I1
    DB --> I2
    AG --> I3
    LIC -.->|"no direct link"| I1
```

| Tab | Finding | Flags |
|---|---|---|
| Relationships | Instance to container | Missing, unknown or absent container |
| Relationships | Database/AG to instance | Parent instance absent, containerless, or on an absent machine (transitive orphan) |
| Relationships | Extension to machine | Parent Arc machine absent from ARG |
| Relationships | Database host | Host connection unconfirmed (missing status and `AwaitingConnection` are separate findings), or SQL extension absent or not Succeeded |
| Connectivity | Instance status | Not Connected on an existing Arc machine (inventory time is context only) |
| Connectivity | Instance without extension | Existing Arc machine has no SQL extension |
| Connectivity | Extension health | Per [Microsoft's definition](https://learn.microsoft.com/en-us/sql/sql-server/azure-arc/troubleshoot-extension) (verified 2026-11-13): provisioning not Succeeded, no `SQL Server Extension Agent: Healthy`, no `uploadStatus : OK`, or `timestampUTC` absent or older than 3 days (that query's default). Plugin statuses are not judged |
| FCI | Projections | Incomplete metadata, absent referenced instance (`sqlInstanceId`), missing consolidated projection or inconsistent summary (heuristic) |
| FCI | Declared host / node | Declared host without node projection, or node projection outside the declared hosts |
| Availability Groups | AG health | Unhealthy, missing or conflicting metadata |
| Licenses | License metadata | Missing fields or provisioning not Succeeded |
| Validation guide | — | ARG versus direct provider checks; no resource-changing actions |

### Direct-read outcomes

The workbook only shows the initial classification. Direct resource provider (RP) reads are a manual step from the Validation guide; the workbook never concludes "strong orphan candidate".

| Direct RP result | Classification |
|---|---|
| Child exists in ARG, child RP 404 | Stale ARG entry |
| Parent absent in ARG, parent RP 200 | ARG consistency delay |
| Parent RP 404, child RP 200 | Strong orphan candidate |
| Parent RP 404, child RP 404 | Stale ARG entry |
| RP 403, timeout or transient failure | Inconclusive |

## Requirements

- **Reader** on the selected subscriptions, covering both parent and child scopes (missing access looks like missing resources).
- Deploy or save: permission on the workbook resource.
- Optional checks: PowerShell 7+; Az.Accounts for live runs.

## Import

- **Deploy to Azure** button above (published `main`, not local changes) or the [ARM template](../../templates/arc-sql-resource-reconciliation-azuredeploy.json).
- Portal: Azure Monitor → Workbooks → New → **Advanced Editor** → paste the [workbook JSON](../arc-sql-resource-reconciliation-workbook.json) → Apply; test before saving.

**Update:** pass the existing GUID instead of the default [`newGuid()`](https://learn.microsoft.com/azure/azure-resource-manager/templates/template-functions-string#newguid) (verified 2026-11-06); back up first and pin remote templates to a reviewed commit.

## Validation performed

As of 2026-11-06, on a lab subscription: mock tests and invariants pass; the 15 queries run without error in PT and EN, normal and burst ("executed" = no error, not real findings). A tester's **Connectivity** tab (PT and EN) rendered correctly; only that tab was **verified in the portal**. Nothing in Azure was changed.

- **Observed:** disconnected or expired host; FCI declared host without node projection; basic WSFC AG; instance whose Arc machine was deleted (dependents not observed).
- **Executed, no positive case:** Linux SQL extension (name per [Learn](https://learn.microsoft.com/sql/sql-server/azure-arc/delete-from-azure-arc), verified 2026-11-13); instance not Connected (documented example `Registered`; full value list not verified); extension removed, instance remaining.
- **Not tested or not judged:** several instances per machine; distributed, contained and clusterless AGs (fields exist in the [AG API](https://learn.microsoft.com/rest/api/arcdata/sql-server-availability-groups/get)); proxy, Private Link, Arc gateway (only a proxy URL is shown).
- **Out of scope:** Azure VMs with the SQL IaaS extension; log shipping; replication.

That tester output led to removing a stale-inventory check (Connected instances on healthy hosts showed old timestamps; cause not verified) and the plugin-level extension check.

### Run the checks yourself (optional)

From the repository root, in PowerShell 7:

1. **Offline lint, both languages** (no Azure call).

   ```powershell
   $wb = './workbooks/arc-sql-resource-reconciliation-workbook.json'
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -DryRun -Language PT
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -DryRun -Language EN
   ```

   Check: `$LASTEXITCODE` is `0` after each run.

2. **Queries in your tenant** (signed in with Az.Accounts; read-only).

   ```powershell
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Language PT
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Language EN -Burst
   ```

   Result: `./workbook-test-results/results_<timestamp>.csv` (keep private). Check: "No failed queries or parameter failures." and exit code `0`.

Then accept in the portal, in PT and EN: only the active tab loads queries; each of the 15 queries works (empty is not an error); known healthy cases and complete licenses stay hidden while known gaps appear; child/parent GETs are recorded as confirmed, stale or inconclusive.

## Official documentation

Verified on 2026-11-06 (ARG strategy, SQL instance API, ARG language) and 2026-11-13 (FCI, SQL license API):

- [ARG query strategy and direct provider validation](https://learn.microsoft.com/azure/governance/resource-graph/choose-query-strategy)
- [ARG GET/LIST and query service differences](https://learn.microsoft.com/azure/governance/resource-graph/concepts/get-list-query-service-differences)
- [SQL Arc FCI inventory and limitations](https://learn.microsoft.com/sql/sql-server/azure-arc/support-for-fci)
- [SQL instance resource API](https://learn.microsoft.com/rest/api/arcdata/sql-server-instances/get)
- [SQL license resource API](https://learn.microsoft.com/rest/api/arcdata/sql-server-licenses/get)
- [ARG supported language](https://learn.microsoft.com/azure/governance/resource-graph/concepts/query-language)

## Known limits

- **ARG is eventually consistent.** A 404 is inconclusive until ID, API version, access and scope are checked; two successful GETs prove existence, not the relationship. A move between resource groups or subscriptions looks like an absence.
- **FCI.** Classification uses observed metadata arrays; the expected shape is **not verified**. Host names are compared without domain suffix, and differences do not prove orphaning; collection timing can cause transient gaps. Projections correlate by `failoverCluster.id`.
- **AGs.** Projections correlate by `availabilityGroupId`; that does not prove all replicas were found. No inventory-age threshold or replica count is imposed.
- **Licenses.** Missing metadata is a review signal. ESU licenses are flagged only when `activationState` is not Active (documented: Inactive, Active, Terminated); provisioning state is not used because the license API specs lack it (verified 2026-11-10 with `scripts/Test-ArcWorkbookContract.ps1`). Entitlement, activation intent and billing are not inferred: see the [PAYG readiness guide](../arc-sql-payg-readiness/README.md).
- **Rows.** Grids show up to 1,000 rows; summaries may not support continuation tokens, so a clean view is not an exhaustive export.
- No delete/update commands, remediation buttons or full healthy inventory.
