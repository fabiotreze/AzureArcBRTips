# Azure Arc Connected Machine Agent Versions

> Created with AI assistance; AI-generated content may be inaccurate. Review the results before you share or use them. Whoever uses the results is responsible for analyzing them and for where and how they are used.
>
> Independent project, not affiliated with or endorsed by Microsoft. See the [disclaimer](../../DISCLAIMER.md) and the [security policy](../../SECURITY.md).

**Current version: 5.4.11** · **Language:** English · **Mode:** read-only queries. Deploying or saving creates or updates a workbook resource; agents and servers are not changed.

[Changelog](CHANGELOG.md) · [References](REFERENCES.md) · Workbook file: [`arc-agent-support-workbook.json`](../arc-agent-support-workbook.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-agent-support-azuredeploy.json)

## What it answers

Azure Monitor workbook for Azure Arc-enabled servers:

1. How do installed Connected Machine agents compare with the **operational reference and the configured minimum**?
2. What evidence exists about **automatic agent upgrade**, connection and the last attempt?
3. Which servers and extension diagnostics need review, and what **OS evidence** is reported?

Version comparison is operational: minor-version distance does not measure release age, Microsoft support or security.

## Quick path

1. Select subscriptions and filters in the top row. Leave *Guidance* Off for the short view; turn it On for legends, rules, methodology, sources and the version history.
2. **1-2 Overview**: review the servers that need action.
3. **4 Inventory** and **5 Automatic upgrade**: inspect the evidence.
4. As needed: **6 Reference and paths**, **3 Advisor**, **7 Policy**, **8 Extensions**.
5. Confirm in the official sources before changing anything.

## Tabs

| Tab | What it shows |
|---|---|
| 1-2 Overview | Connection, floor, version and upgrade signals (first 50 matches). Empty does not cover Advisor, Policy, extensions or OS support. *Distribution charts* adds 6 queries. |
| 3 Advisor | Visible recommendations and later connection changes. Percentages use each tenant's filtered fleet, or the subscription if the tenant is not reported. |
| 4 Inventory | Up to 1,000 servers with reported OS fields; *Guidance* On shows the dated summary of both official OS tables. |
| 5 Automatic upgrade | Minimum version met (not full eligibility), settings, blockers and last attempt. |
| 6 Reference and paths | Reference per OS, exact downloads and OS-compatible next steps; no rollout or downgrade recommendation. |
| 7 Policy | Evaluations of policies that manage the agent or its automatic upgrade. |
| 8 Extensions | Select an extension and region (▸), then a catalog version. The upgrade outlook uses the selected target even without the catalog. The cards show the target and count the same servers as the full-width grid (up to 1,000). Select the version again to return to `latest`. |

The navigation buttons, titles, messages and calculated values are in English in this edition. Column names stay as technical identifiers, and states reported by Azure (`Connected`, `Succeeded`, `Failed`…) appear as reported.

## Requirements and permissions

- Run the queries: **Reader** on the selected subscriptions or management group.
- Deploy or save: permission to create or update workbooks in the resource group (for example **Workbook Contributor**).
- Optional checks: PowerShell 7+ and Az.Accounts.

## Deployment and import

- The **Deploy to Azure** button above uses the [English ARM template](../../templates/arc-agent-support-azuredeploy.json). This edition is independent; it requires no other deployment and has no language switch.
- **Azure CLI**:

  ```azurecli
  az deployment group create -g <resource-group> --template-uri https://raw.githubusercontent.com/fabiotreze/AzureArcBRTips/main/templates/arc-agent-support-azuredeploy.json
  ```

- **Manual**: Workbooks → New → *Advanced Editor* (`</>`) → paste [`arc-agent-support-workbook.json`](../arc-agent-support-workbook.json) → Apply → Save.

Template parameters: `workbookDisplayName` (default *Azure Arc Connected Machine Agent Versions*), `workbookId` (default `newGuid()`, which creates another workbook) and `location`. **Update an existing workbook of this edition:** add `--parameters workbookId=<existing-workbook-guid>`; export the current resource first for rollback and pin `main` to the reviewed commit. A GitHub push alone does not update a deployed workbook.

## Interpretation

**Icons** use the official workbook icon names; the portal sets the color and the text stays next to the icon: success (green) = expected state or equal to the reference; warning (orange) = differs from the configured reference or rule; info (blue) = information; critical (red) = error or failure reported by Azure (`Failed`, failing automatic upgrade); unknown (grey) = no data. Chart colors follow the same meaning. There is no severity scale of our own.

**Reference.** Without an override, *Latest* is the highest reference reported by Azure per OS (automatic-upgrade target or the `agentVersions/latest` endpoint), shown in `LatestSource`. Azure Resource Graph can lag: `Connected` does not prove the version is current.

**Rules (Edit mode).**

| Parameter | Default | Meaning |
|---|---|---|
| `SupportWindow` | 12 | Minor-version distance, **not months or support** |
| `AutoUpgradeTolerance` | 1 | Heuristic for *On track*; also requires connection and no failed last attempt |
| `MinAutoUpgradeVersion` | 1.67 | Minimum version only; other [requirements](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade) are not validated |
| `SecurityFloorVersion` | 1.70 | Operational floor, not a vulnerability detector. [Agent release notes](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes#version-170---november-2026) recommend 1.70 for CVE-2026-111497 (checked on 2026-12-25). |
| `LatestOverride` | empty | Manual reference; when filled it **takes priority over every other source**. Update or clear it after each release |

**Configuration Manager.** A [linked device](https://learn.microsoft.com/azure/azure-arc/servers/configuration-manager-connector-overview#view-machine-inventory) without `agentVersion` and with a blank or `AwaitingConnection` status is *Inventory only*: listed, but excluded from agent, disconnection and upgrade metrics.

**OS coverage.** The dated summary of both official OS tables is a reference for manual checks, **not a support classifier**. For ambiguities, open a Microsoft support ticket; do not infer end dates.

## Optional steps

From the repository root in PowerShell 7, after `Connect-AzAccount -Tenant <tenant-id>`. All steps are read-only.

```powershell
./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook.json -DryRun -Language EN
pwsh -NoProfile -File ./scripts/Test-ArcWorkbookQueries.Tests.ps1
./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook.json -Subscriptions <subscription-id> -Language EN
./scripts/Test-ArcAgentSemantics.ps1 -Subscription <subscription-id>
./scripts/Test-ArcWorkbookContract.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook.json
```

Expected: exit code `0` and 0 FAIL. Rows marked **Skipped (aguarda seleção)** wait for a row selection and are not failures. The CSV in `./workbook-test-results/` can contain environment data: keep it private and delete it after review.

## Preview features

| Item | Where it is used | Source | Status |
|---|---|---|---|
| Configuration Manager connector | Inventory-only classification | [Connector overview](https://learn.microsoft.com/azure/azure-arc/servers/configuration-manager-connector-overview) | Preview (checked on 2026-12-25) |
| Microsoft.HybridCompute api-version `2024-05-20-preview` | *Official sources*: example for enabling automatic upgrade; not called by the workbook | [Automatically upgrade the agent](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade) | Preview (checked on 2026-12-25) |

The queries use api-versions without `-preview` (`ApiVersion` 2025-01-13, `ExtApiVersion` 2026-09-01). Preview items can change or be withdrawn; check their status at each review.

## Validation performed

| Date | Scope | Result |
|---|---|---|
| 2026-11-12 | 28 machines, EN and PT | 719 successful queries per language; DryRun and Burst passed; 73 semantic cases; contract 0 FAIL |
| 2026-11-13 | Extension diagnostics, 612 machines | 57 rows grouped into 7; SQL unhealthy conditions forced in a test copy |
| 2026-12-20 | 5.4.0, offline | Python emulation of the offline CI checks in EN and PT; PowerShell was not available |
| 2026-12-20 | Local candidate, offline (historical, before publication) | Compared the edition's ARM, scope and filter defaults, queries, icons and routes with the baseline. |
| 2026-12-21 | 5.4.3, published, EN and PT | Deployed by the user from each edition's own public **Deploy to Azure** button; a screenshot confirmed the workbook resources were present. Navigation had been spot-checked separately in a lab (Overview → Inventory, scope kept at All); not exhaustive. |

5.4.11 comparison tested offline in both editions. Portal checks pending: select a target, clear it, and check that the catalog remains populated.

## Official documentation

- [Manage Azure Connected Machine agent versions](https://learn.microsoft.com/azure/azure-arc/servers/manage-agent) · [Agent release notes](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes)
- [Prerequisites and both OS tables](https://learn.microsoft.com/azure/azure-arc/servers/prerequisites) · [Automatic agent upgrade](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade)
- [Resolve Advisor recommendations for Arc-enabled servers](https://learn.microsoft.com/azure/azure-arc/servers/resolve-azure-advisor-recommendations) · [Extension management](https://learn.microsoft.com/azure/azure-arc/servers/manage-vm-extensions)

## Limits

- **Extension diagnostics** classify `healthIssues`, `SystemErrors`, `InstancesStatus` and the SQL extension status text (rules from observed messages, not a Microsoft catalog). *Not assessed* is not proof of health or support. *Last reported by extension (UTC)* is when the extension last wrote a status, not when a problem started.
- **Defender for SQL `Inactive`** with `Succeeded` is a per-instance state ([troubleshooting](https://learn.microsoft.com/azure/defender-for-cloud/troubleshoot-sql-machines-guide)).
- **Regional [catalog](https://learn.microsoft.com/rest/api/hybridcompute/extension-metadata/list?view=rest-hybridcompute-2026-09-01).** The request uses the selected row's subscription. With no catalog, `latest` uses the highest in-scope installation and `PublishedVersionsToTarget` stays blank. This column counts published versions newer than the installation and up to the target. Absence does not prove retirement. Automatic upgrade does not guarantee rollout.
- **Time and rows.** `DaysInStatus` measures time since the last state change. Grids are limited to 1,000 rows; they are not a fleet export.
- **Maintenance.** After each agent release, check the release notes, update or clear `LatestOverride` and re-verify the dated OS tables.

## Notice, AI use and attributions

Independent project, not affiliated with or endorsed by Microsoft. Created with AI assistance; AI-generated content may be inaccurate. Review the results before you share or use them. Whoever uses the results is responsible for analyzing them and for where and how they are used. The workbook runs predefined queries without generative AI. Microsoft, Azure and Azure Arc are trademarks of the Microsoft group of companies; Microsoft Learn is cited by link. Terms: [disclaimer](../../DISCLAIMER.md) · [license](../../LICENSE) · [documentation license](../../LICENSE-DOCS).
