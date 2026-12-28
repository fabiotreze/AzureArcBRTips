# Azure Security Posture and Exposure

> Created with AI assistance; AI-generated content may be inaccurate. Review the results before you share or use them. Whoever uses the results is responsible for analyzing them and for where and how they are used.
>
> Independent project, not affiliated with or endorsed by Microsoft. See the [disclaimer](../../DISCLAIMER.md) and the [security policy](../../SECURITY.md).

**Current version: 1.0.21** · **EN-US** · read-only queries

[Changelog](CHANGELOG.md) · [Workbook JSON](../azure-security-posture-and-exposure-workbook-v1.0.21-compact-en-us.json) · [Copilot prompt](COPILOT-PROMPT.md)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Fazure-security-posture-and-exposure-v1.0.21-en-us-azuredeploy.json)

[ARM template (EN-US)](../../templates/azure-security-posture-and-exposure-v1.0.21-en-us-azuredeploy.json) · [Annex (unchanged since 1.0.8)](REFERENCES-v1.0.8.md)

Azure Monitor workbook with predefined read-only queries over the selected subscriptions and, optionally, one Log Analytics workspace. It shows posture and exposure evidence to confirm at each source; it does not compute risk, rank findings or certify compliance.

## What the workbook answers

| Question | Where |
|---|---|
| Which posture and exposure signals are visible? | Overview, Network, Data and secrets, Workloads, AI |
| Can we investigate? | Telemetry (coverage, retention, data quality) |
| Who is responsible? | Identity, Governance |
| What evidence does each source bring? | Plan: nine sources, each with its native signal |

- **Scope:** Resource Graph uses selected subscriptions; Logs use the selected workspace and each query's time window.
- [CAF landing zones](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-areas) and [Zero Trust](https://learn.microsoft.com/en-us/security/zero-trust/implement-overview) are reference models only. Defender reports [MCSB](https://learn.microsoft.com/en-us/security/benchmark/azure/overview-mcsb-v1) evidence by standard, not a compliance verdict.

## Quick path

1. Deploy or import the workbook. Select Management group → Subscriptions → Period → optional Workspace.
2. Start at Overview. Turn **Guidance** On for notes and sources.
3. Select **▸** for details; select again to clear. Verify at the source before changing anything.

## Tabs

**Overview** · **Governance** · **Telemetry** · **Identity** · **Network** · **Data and secrets** · **Workloads** · **AI** · **DevSecOps** · **SecOps** (infrastructure, SOC and persistence, containment) · **Plan** (evidence of the nine sources). Each tab has a section selector. Overview → References holds the reference model and the Ideal × Microsoft Learn source table.

## Requirements and permissions

| Use | Minimum needed | Source |
|---|---|---|
| Inventory and posture | **Reader** on the subscriptions | [Resource Graph](https://learn.microsoft.com/en-us/azure/governance/resource-graph/overview#permissions-in-azure-resource-graph) |
| Defender for Cloud | **Reader** or **Security Reader** | [Roles](https://learn.microsoft.com/en-us/azure/defender-for-cloud/permissions) |
| Logs | **Log Analytics Reader**; protected tables need an explicit grant | [Access](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/manage-access) |
| Cost | **Cost Management Reader**; for EA, *AO view charges* enabled | [Cost Management](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/assign-access-acm-data) |
| Open a saved workbook | **Workbook Reader** | [Workbooks](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-overview#access-control) |
| Save / deploy | **Workbook Contributor** or **Monitoring Contributor** on the resource group (the deployment also needs `Microsoft.Resources/deployments`) | [Button](https://learn.microsoft.com/en-us/azure/azure-resource-manager/templates/deploy-to-azure-button#prerequisites) |
| Exporter / Excel | **PowerShell 7.2+**, `Az.Accounts`, subscription-scope roles; Windows with desktop Excel; Copilot needs a license and an approved account | [PowerShell](https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell-on-windows), [Copilot FAQ](https://support.microsoft.com/en-us/excel/copilot/frequently-asked-questions-about-copilot-in-excel) |
| Defender process telemetry | Readable `DeviceInfo` and `DeviceProcessEvents` data over `Period + Baseline` in the selected workspace | [Microsoft Defender XDR advanced hunting](https://learn.microsoft.com/en-us/defender-xdr/advanced-hunting-overview) |

Queries share quotas with the portal. [Charges can apply](https://learn.microsoft.com/en-us/azure/azure-monitor/fundamentals/cost-usage) to non-Analytics logs, long-term retention and metrics.

## Deployment and import

- **Deploy to Azure** saves only the EN-US edition.
- **Import without saving:** **Monitor** → **Workbooks** → **New** → **Advanced Editor** (`</>`), keep **Gallery Template**, paste the [workbook JSON](../azure-security-posture-and-exposure-workbook-v1.0.21-compact-en-us.json) → **Apply**. Closing without saving keeps the use read-only.

<a name="how-to-interpret-the-results"></a>

## Interpretation

- **Inspect:** open the native query or workbook editor without saving. Use the same scope and time window; Defender Timeline is not an event-by-event match.
- **Coverage:** no workspace, unreadable table, empty result and partial result mean different things. Check access, collection and query warnings. A configured Key Vault sink does not prove ingestion.
- **Retention:** 90 days is a review reference; only reported workspace settings enter its denominator. Check actual table retention.
- **Services and shell:** the 30-day baseline ends at the selected period's start. Coverage counts 24-hour bins with process events, not continuous collection. Check encoded runs by `DeviceId`.
- **Icons:** green = expected, orange = differs, blue = fact, red = source failure, grey = unknown. Native severity uses red (Critical/High), orange (Medium) and blue (Low).
- **Identity:** ARG lists subscription-level and lower assignments. Select a subscription for direct and inherited ARM rows, including Root (`/`). *Created by* is the actor. Select a principal for its applicable rows. These are not effective access; verify group membership, denies and conditions.
- **PIM:** eligible and active assignments are separate. `Assigned` can expire; `Activated` is PIM activation ([ARM reference](https://learn.microsoft.com/rest/api/authorization/role-assignment-schedule-instances/list-for-scope)).
- **Source signals:** do not sum unlike measures. Panels using [`dcount()`](https://learn.microsoft.com/en-us/kusto/query/dcount-aggregation-function) report estimates. Scenario A/B/C describes Defender plan visibility, not a grade.
- **Changes:** ARG has [14 days of history](https://learn.microsoft.com/en-us/azure/governance/resource-graph/changes/resource-graph-changes#data-retention), separate from the selected AI cost period.
- **Ideal** = initial reference for review; confirm in the Microsoft Learn documentation before deciding. Each "(ideal: …)" header has its source in Overview → References.

![Overview, Key indicators (lab, earlier version).](media/asp-indicators-en-us.png)

![Plan, Defender source, with the native signal highlighted (lab, IDs blurred).](media/asp-plan-defender-en-us.png)

## Optional steps (local files)

**Portal → ZIP → Excel.** Excel includes Plan evidence, nine supplementary grids and collection metadata. Logs do not inherit subscription filtering. The exporter verifies SHA-256 on the LF workbook.

```powershell
Connect-AzAccount -Tenant '<tenant-id>'
./scripts/Export-AzureWorkbookData-v1.0.21.ps1 -SelfTest -Language en-us
./scripts/Export-AzureWorkbookData-v1.0.21.ps1 -Execute -Full -Zip -IncludeOnDemand -Language en-us `
  -TenantId '<tenant-id>' -ManagementGroupId '<management-group-id>' `
  -SubscriptionId '<subscription-id-1>','<subscription-id-2>' `
  -WorkspaceResourceId '<workspace-resource-id>' -Period 7d `
  -OutputDirectory '<new-private-folder>'
./scripts/Export-AzureWorkbookData-v1.0.21.ps1 -PrepareExcel -ValidateOnly -ZipPath '<new-private-folder>/workbook-export.zip'
./scripts/Export-AzureWorkbookData-v1.0.21.ps1 -PrepareExcel -ZipPath '<new-private-folder>/workbook-export.zip'
```

- **Expected:** `SelfTest: 183 passed, 0 failed.` Check `Origem_Execucao` and `Origem_Escopo`. `-Override` selects specific values; `-SelectionVariants` samples. `-TemplatePath` accepts reviewed historical JSON. See `Get-Help` for options.
- **Copilot in Excel:** on an approved account, the optional [prompt](COPILOT-PROMPT.md) drafts a human-reviewed verification plan; it does not assign risk or priority.

## Preview features

Preview sources checked on 2026-12-25; availability can change.

| Item | Where the workbook uses it | Source |
|---|---|---|
| Defender for Cloud Health Reports API (`2023-05-01-preview`) | Workloads → Defender coverage (health reports) | [Health Reports - List](https://learn.microsoft.com/en-us/rest/api/defenderforcloud-composite/health-reports/list?view=rest-defenderforcloud-composite-preview)|
| Security Contacts API (`2023-12-01-preview`) | Governance → Recommendations and benchmark (Defender), security contacts | [Security Contacts - List](https://learn.microsoft.com/en-us/rest/api/defenderforcloud-composite/security-contacts/list?view=rest-defenderforcloud-composite-preview)|
| Diagnostic Settings API (`2021-05-01-preview`) | Telemetry → Key Vault auditing (chosen vault) | [Diagnostic Settings - List](https://learn.microsoft.com/en-us/rest/api/monitor/diagnostic-settings/list?view=rest-monitor-2021-05-01-preview)|
| Microsoft cloud security benchmark v2 (initiative and `AI` family) | Governance → Azure Policy and Recommendations and benchmark (Defender) | [MCSB v2 (preview)](https://learn.microsoft.com/en-us/security/benchmark/azure/overview)|
| Azure Impact Reporting | Reference only in Governance → Lifecycle | [Impact Reporting (preview)](https://learn.microsoft.com/en-us/azure/azure-impact-reporting/) |
| Resource Graph extended properties | VM power state in inventory and review panels | [Extended properties (preview)](https://learn.microsoft.com/en-us/azure/governance/resource-graph/concepts/query-language#extended-properties) |
| Defender for Cloud DevOps Security workbook | Mentioned in Overview → References | [Defender for Cloud workbooks](https://learn.microsoft.com/en-us/azure/defender-for-cloud/custom-dashboards-azure-workbooks)|

## Validation performed

- This revision: offline package checks, bilingual query comparison and exporter self-tests in both languages. Portal rendering, desktop Excel and Copilot output were not re-verified.
- Historical (2026-12-22): 1.0.14 exporter and Copilot prompt were checked in a lab; authorized exports and selected ARM comparisons are recorded in the [changelog](CHANGELOG.md). These were samples, not coverage guarantees.

## Official documentation

- [Workbooks](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-overview) · [limits](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-limits) · [visual indicators and icons](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-traffic-lights)
- [Resource Graph](https://learn.microsoft.com/en-us/azure/governance/resource-graph/overview) · [Management groups](https://learn.microsoft.com/en-us/azure/governance/management-groups/overview)
- [CAF — Secure](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/secure/overview) · [Defender for Cloud risk prioritization](https://learn.microsoft.com/en-us/azure/defender-for-cloud/risk-prioritization) · [Azure Policy compliance states](https://learn.microsoft.com/en-us/azure/governance/policy/concepts/compliance-states)

## Limits

- `-Full` can remove a terminal `take 1000` and follow continuations, not other query or service limits.
- ARG accepts 1,000 subscriptions per query; some ARM panels read only the first page.
- Both templates stay below 2,000,000 bytes. Saved [workbook size](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-limits#saved-size-limit) is a separate limit.

## Notice, AI use and attributions

Maintained by Fabio Rodrigues Vieira Costa, without warranty ([disclaimer](../../DISCLAIMER.md), [MIT License](../../LICENSE)); the AI notice is at the top of this guide. The workbook runs predefined queries without generative AI. Screenshots in `media/` are real (lab). Exports and screenshots contain names and IDs: keep them private and never post credentials.
