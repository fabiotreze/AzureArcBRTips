# Azure Arc SQL Resource Reconciliation

> Created with AI assistance; AI-generated content may be inaccurate. Review the results before you share or use them. Whoever uses the results is responsible for analyzing them and for where and how they are used.
>
> Independent project, not affiliated with or endorsed by Microsoft. [Disclaimer](../../DISCLAIMER.md) · [Security policy](../../SECURITY.md). Findings are candidates for investigation: confirm relationships with direct resource provider reads before concluding. Keep environment data, exports and diagnostics private.

**Current version: 1.3.9** · **Language:** English · **Mode:** read-only queries. Deploying or saving creates or updates a workbook resource; SQL servers and licenses are not changed.

[Changelog](CHANGELOG.md) · [References](REFERENCES.md) · [Workbook JSON](../arc-sql-resource-reconciliation-workbook.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-sql-resource-reconciliation-azuredeploy.json)

## What it answers

- Which SQL resources have missing or unexpected container/parent relationships in Azure Resource Graph (ARG)?
- Which instances have a host not Connected or lacking the SQL extension? Which extensions report problems?
- Which FCI, availability group or license metadata is incomplete, unhealthy or inconsistent?

Known Azure VM containers are excluded. SQL and ESU license resources are not joined to machines.

## Quick path

1. Deploy or import the workbook; select subscriptions in the top row.
2. Review **Relationships**, **Connectivity**, **FCI**, **Availability groups** and **Licenses**. Set **Guidance** to On for details, sources and the last 5 versions.
3. Before acting on a finding, follow the **Validation guide** tab: check IDs, access and API version, then read child and parent directly ([interpretation](#interpretation)).

## Tabs

Resource model (ARG types; arrows from child to parent). SQL managed instance, data controller and Kubernetes resources are out of scope.

```mermaid
flowchart TD
    M["Arc machine<br/>hybridcompute/machines"]
    X["SQL extension<br/>WindowsAgent.SqlServer or LinuxAgent.SqlServer"]

    subgraph INST["Created by the extension: azurearcdata/sqlserverinstances"]
        I1["Standalone instance"]
        I2["FCI<br/>consolidated + one projection per node"]
        I3["Instance in an AG"]
    end

    DB["Databases<br/>sqlserverinstances/databases"]
    AG["Availability groups"]
    LIC["SQL or ESU license<br/>scope metadata"]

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
| Relationships | Instance to container | Missing or unknown container and `DaysSinceInventory` |
| Relationships | Database/AG to instance | Parent instance absent, containerless, or on an absent machine (transitive orphan candidate) |
| Relationships | Extension to machine | Parent Arc machine absent from ARG |
| Relationships | Database host | Host connection unconfirmed (missing status and `AwaitingConnection` are separate findings), or SQL extension absent or not Succeeded |
| Connectivity | Instance status | Instance or its Arc machine not Connected (inventory time is context only) |
| Connectivity | Instance without extension | Existing Arc machine has no SQL extension |
| Connectivity | Extension health and PAYG | [Extension health](https://learn.microsoft.com/sql/sql-server/azure-arc/troubleshoot-extension): 3 calendar days for `timestampUTC`, [cause hints](https://learn.microsoft.com/sql/sql-server/azure-arc/troubleshoot-telemetry-endpoint), no plugin checks. [PAYG](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing#pay-as-you-go-networking-requirements): last host upload older than 24 h or missing, with `ArcStatus`. |
| FCI | Projections | Missing or conflicting metadata, missing projection, single node or no observed active projection |
| FCI | Declared host / node | Declared host without node projection, or node projection outside the declared hosts |
| Availability groups | AG health | Review when `HEALTHY` and `NOT_HEALTHY` coexist. Warning when all projections are `NOT_HEALTHY`. |
| Availability groups | AG with a replica on an FCI | One row per AG ID with replicas and FCIs. See Azure Arc prerequisites for the restriction. |
| Licenses | License metadata | Incomplete SQL license fields or ESU without `Active`; excludes `Terminated`, `Completed` and `Deleted` |
| Licenses | Associated services and HA/DR | Database Engine with HADR and an associated service on the same host |
| Licenses | LicenseType transitions (14 days) | Review for four or more transitions between HADR and any populated non-HADR type. Info for one to three. Not billing proof. |
| Validation guide | — | ARG versus direct provider checks; no resource-changing actions |

## Requirements and permissions

- **Reader** on the selected subscriptions, covering both parent and child scopes (missing access looks like missing resources).
- Deploy or save: permission to create the workbook in the target resource group.
- Optional checks: PowerShell 7+; Az.Accounts for live runs.

## Deployment and import

- The **Deploy to Azure** button above uses the [English ARM template](../../templates/arc-sql-resource-reconciliation-azuredeploy.json). This edition is independent; it requires no other deployment and has no language switch.
- Portal: Azure Monitor → Workbooks → New → **Advanced Editor** → paste the [workbook JSON](../arc-sql-resource-reconciliation-workbook.json) → Apply; test before saving.

**Update:** pass the existing GUID of this edition instead of the default [`newGuid()`](https://learn.microsoft.com/azure/azure-resource-manager/templates/template-functions-string#newguid) (verified 2026-11-06); back up first and pin remote templates to a reviewed commit.

## Interpretation

In finding grids, `findingStatus` is shown next to its icon.

| Icon | Value | Meaning |
|---|---|---|
| Warning | Technical exception | A relationship or state differs from what the source should report |
| Unknown | No data | The source did not report the field |
| Critical | Failure reported by source | `provisioningState` is Failed |
| Info | Informational | Record kept for context |
| Info | Review | Evidence to review |

`rpValidation` = Pending: the direct read is still to be done. Direct resource provider (RP) reads are a manual step; the workbook never concludes "strong orphan candidate".

| Direct RP result | Classification |
|---|---|
| Child exists in ARG, child RP 404 | Stale ARG entry |
| Parent absent in ARG, parent RP 200 | ARG consistency delay |
| Parent RP 404, child RP 200 | Strong orphan candidate |
| Parent RP 404, child RP 404 | Stale ARG entry |
| RP 403, timeout or transient failure | Inconclusive |

## Optional steps

From the repository root, in PowerShell 7 (the last line is read-only and needs Az.Accounts sign-in):

```powershell
$wb = './workbooks/arc-sql-resource-reconciliation-workbook.json'
./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -DryRun -Language EN
./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Language EN -Burst
```

Check: exit code `0` and "No failed queries or parameter failures."; keep the CSV in `./workbook-test-results/` private. Then validate this edition on its own in the portal: each navigation button opens its section, the current-section label follows the selection, only that section loads queries, and known gaps show their original icons.

## Preview features

| Item | Where it is used | Source | Status |
|---|---|---|---|
| Azure Extension for SQL Server on Linux | SQL extension evidence in Connectivity and Relationships | [Release notes](https://learn.microsoft.com/sql/sql-server/azure-arc/release-notes#preview) | Preview (checked on 2026-12-28) |

## Validation performed

Version 1.3.9 was checked offline in both editions, without Azure execution or portal validation. See [earlier validation](REFERENCES.md#earlier-validation).

The [offline synthetic test](../../scripts/Test-ArcSqlWorkbookSemantics.ps1) takes `-KqlModulePath` and does not access Azure.


## Official documentation

Verified on 2026-11-06 or 2026-11-13 unless stated:

- [ARG query strategy and direct provider validation](https://learn.microsoft.com/azure/governance/resource-graph/choose-query-strategy)
- [ARG GET/LIST and query service differences](https://learn.microsoft.com/azure/governance/resource-graph/concepts/get-list-query-service-differences)
- [SQL Arc FCI inventory and limitations](https://learn.microsoft.com/sql/sql-server/azure-arc/support-for-fci)
- [SQL instance resource API](https://learn.microsoft.com/rest/api/arcdata/sql-server-instances/get)
- [SQL license resource API](https://learn.microsoft.com/rest/api/arcdata/sql-server-licenses/get)
- [ARG supported language](https://learn.microsoft.com/azure/governance/resource-graph/concepts/query-language)
- [Deploy to Azure button](https://learn.microsoft.com/azure/azure-resource-manager/templates/deploy-to-azure-button) (checked 2026-12-20: the portal pre-fills template defaults, hence one template per language)

## Known limits

- **ARG is eventually consistent.** A 404 is inconclusive until ID, API version, access and scope are checked; a move between resource groups or subscriptions looks like an absence.
- **FCI.** Host/node comparisons use the same subscription and resource group; domain suffixes are ignored. `alwaysOnRole` takes precedence. Array-based fallback and collection timing can still cause transient gaps.
- **FCI host name vs. Arc resource name.** The host/node join uses the Arc machine's Azure *resource* name, not its OS hostname — [independent and not auto-updated](https://learn.microsoft.com/azure/azure-arc/servers/azcmagent-connect) after a custom `--resource-name` or an OS rename. A healthy node can still show as "not matched".
- **AGs.** `availabilityGroupId` is correlated within each subscription; this does not show that all replicas were found.
- **Licenses.** Missing metadata is a review signal; provisioning state is not used because the license API specs lack it (verified 2026-11-10). Entitlement and billing are not inferred: see the [PAYG readiness guide](../arc-sql-payg-readiness/README.md).
- **Rows.** Grids request up to 10,000 rows; ARG returns at most [1,000 per request](https://learn.microsoft.com/azure/governance/resource-graph/concepts/work-with-data). Portal paging is not verified. Empty means no visible matching exceptions, not a healthy estate.
- **Labels.** New findings use the edition language. Some existing `validationResult` values remain in English.
- No delete/update commands, remediation buttons or full healthy inventory.

## Notice, AI use and attributions

The AI notice is at the top of this guide. The workbook runs predefined queries and does not use generative AI at run time. See the [disclaimer](../../DISCLAIMER.md) and the [security policy](../../SECURITY.md). Product names and trademarks belong to their owners; Microsoft Learn pages are linked, not copied.
