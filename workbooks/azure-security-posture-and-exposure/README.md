# Azure Security Posture and Exposure

> Created with AI assistance; AI-generated content may be inaccurate. Review the results before you share or use them. Whoever uses the results is responsible for analyzing them and for where and how they are used.
>
> Independent project, not affiliated with or endorsed by Microsoft. See the [disclaimer](../../DISCLAIMER.md) and the [security policy](../../SECURITY.md).

**Current version: 1.0.15** · **EN-US** · read-only queries

[Changelog](CHANGELOG.md) · [Workbook JSON](../azure-security-posture-and-exposure-workbook-v1.0.15-compact-en-us.json) · [Copilot prompt](COPILOT-PROMPT.md)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Fazure-security-posture-and-exposure-v1.0.15-en-us-azuredeploy.json)

[ARM template (EN-US)](../../templates/azure-security-posture-and-exposure-v1.0.15-en-us-azuredeploy.json) · [Annex (unchanged since 1.0.8)](REFERENCES-v1.0.8.md)

Azure Monitor workbook with predefined read-only queries over the selected subscriptions and, optionally, one Log Analytics workspace. It shows posture and exposure evidence to confirm at each source; it does not compute risk, rank findings or certify compliance.

## What the workbook answers

| Question | Where |
|---|---|
| Which posture and exposure signals are visible? | Overview, Network, Data and secrets, Workloads, AI |
| Can we investigate? | Telemetry (coverage, retention, data quality) |
| Who is responsible? | Identity, Governance |
| What evidence does each source bring? | Plan: nine sources, each with its native signal |

- **Two scopes:** inventory and posture (Azure Resource Graph) use the selected subscriptions; Logs use the selected workspace and the panel's query-specific time window, including the baseline window for queries that compare a recent period with history.
- **Reference model:** [CAF landing zones](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-areas) (who operates it), [Zero Trust](https://learn.microsoft.com/en-us/security/zero-trust/implement-overview) (what to protect) and the [Microsoft cloud security benchmark](https://learn.microsoft.com/en-us/security/benchmark/azure/overview-mcsb-v1) (which control; MCSB v1; v2 is in preview (checked on 2026-12-20); never a compliance score).
- **It does not replace** Defender XDR, Sentinel, the Entra admin center or incident response tools.

## Quick path

1. Deploy with the button above or import the JSON ([Deployment and import](#deployment-and-import)).
2. Choose the scope: Management group → Subscriptions → Period → Workspace (optional).
3. Read the Overview (Scenario A/B/C, Indicators), then follow a tab. Turn **Guidance** On for the panel notes and sources.
4. Select the **▸** cell of a row (a name link opens the resource in the portal instead) to open its detail below; the detail shows what is selected. Select the same row again to clear.
5. Confirm at the source before changing anything: IAM; NSG effective security rules; Defender for Cloud, Policy or Advisor.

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

Missing permission shows up as empty, denied or partial, not as "no findings". Queries consume quotas shared with the portal; Basic/Auxiliary logs, long-term retention and REST metrics are billed ([cost and usage](https://learn.microsoft.com/en-us/azure/azure-monitor/fundamentals/cost-usage)).

## Deployment and import

- **Deploy to Azure** (button above): creates a saved workbook resource in the chosen resource group from the EN-US template only (`contentVersion` 1.0.15.0); it does not depend on another edition.
- **Import without saving:** **Monitor** → **Workbooks** → **New** → **Advanced Editor** (`</>`), keep **Gallery Template**, paste the [workbook JSON](../azure-security-posture-and-exposure-workbook-v1.0.15-compact-en-us.json) → **Apply**. Closing without saving keeps the use read-only.

<a name="how-to-interpret-the-results"></a>

## Interpretation

- **Inspect a query:** use the panel's native analytics action for Logs or Resource Graph when the portal renders it. If the action is unavailable, inspect the query in the workbook editor without saving, then use the same scope and time window at the source. Defender XDR Timeline is a separate view: correlate by device and UTC time; a workbook count is not an event-by-event match.
- **Missing data does not prove missing exposure.** Distinguish empty, denied, blocked and partial. A missing workspace table is not a zero; verify configuration, ingestion and access before attributing a cause.
- **Logs coverage:** without a workspace the affected panels are not queried. A required Entra or Azure DevOps table that cannot be read is reported as a query error, not as zero events. Multi-source sign-in and IP detail panels can return partial results; check query warnings. The Key Vault diagnostic destination is the configured ARM destination, not evidence that Logs was queried.
- **Workloads › Services and shell:** *Period* limits recent events; *Baseline* ends where that period starts. Coverage counts 24-hour intervals with at least one process event, not continuous collection. An unobserved pair is not labeled new if the baseline is insufficient. The encoded PowerShell count is grouped by `DeviceId`; compare **Runs** with `Execucoes` in Logs for the same workspace and time range.
- **Icons** (text always beside): green = matches the ideal, orange = differs, blue = information, red = error or failure reported by the source, grey = no data or not visible. Native severity: Critical/High red, Medium orange, Low blue. Inventory, cost and volume bars are blue.
- **Inherited access (Identity › Privileges):** Resource Graph grids list assignments at the subscription and below. Select a subscription (▸) to read, through the Azure API, every assignment at or above it: direct, management group (inherited) or Root (/) (inherited; not the tenant root group). The inherited grid names every role from the role definitions visible in the subscription (built-in and custom). *Created by* is the actor, not the principal. Configured assignments, not effective access (group membership, deny assignments and conditions are not evaluated).
- **PIM and per-identity view (Identity › Governance):** select a subscription (▸) for eligible and active assignments at or above it. `Assigned` can expire; `Activated` is a PIM activation ([Azure Authorization API example](https://learn.microsoft.com/rest/api/authorization/role-assignment-schedule-instances/list-for-scope)). Check dates and scope. Select a principal (▸) to check applicable assignments, including inherited and via group. Billing (EA/MCA) and reservation roles outside the subscriptions do not appear.
- **Each source has its own signal** (Defender severity, Advisor impact, Policy state); do not add them up. Configuration is not effective reach.
- **Scenario A/B/C** describes which Defender data exists (A = Defender CSPM and Defender for Servers; B = some paid plan; C = Foundational CSPM only); it is not a grade.
- **Snapshot:** Resource Graph keeps about 14 days of changes; without `AzureActivity`, workspace panels show **Not verified**.
- **Ideal** = initial reference for review; confirm in the Microsoft Learn documentation before deciding. Each "(ideal: …)" header has its source in Overview → References.

![Overview, Key indicators (lab, earlier version).](media/asp-indicators-en-us.png)

![Plan, Defender source, with the native signal highlighted (lab, IDs blurred).](media/asp-plan-defender-en-us.png)

## Optional steps (local files)

**Portal → ZIP → Excel.** The portal displays individual panels. The ZIP records the actual collection; the Excel file is a subset: Plan evidence, nine supplementary grids, execution, summary and scope. Workspace Logs do not inherit the subscription filter. The exporter checks the workbook SHA-256; use LF line endings.

```powershell
Connect-AzAccount -Tenant '<tenant-id>'
./scripts/Export-AzureWorkbookData-v1.0.15.ps1 -SelfTest -Language en-us
./scripts/Export-AzureWorkbookData-v1.0.15.ps1 -Execute -Full -Zip -IncludeOnDemand -Language en-us `
  -TenantId '<tenant-id>' -ManagementGroupId '<management-group-id>' `
  -SubscriptionId '<subscription-id-1>','<subscription-id-2>' `
  -WorkspaceResourceId '<workspace-resource-id>' -Period 7d `
  -OutputDirectory '<new-private-folder>'
./scripts/Export-AzureWorkbookData-v1.0.15.ps1 -PrepareExcel -ValidateOnly -ZipPath '<new-private-folder>/workbook-export.zip'
./scripts/Export-AzureWorkbookData-v1.0.15.ps1 -PrepareExcel -ZipPath '<new-private-folder>/workbook-export.zip'
```

- **Expected:** `SelfTest: 181 passed, 0 failed.` `-PrepareExcel` writes `workbook-export-origens.xlsx` next to the ZIP. Inspect `Origem_Execucao` for partial or sampled results and `Origem_Escopo` for collection options. Use `rerun-incompletos.txt` only when generated; it lists eligible units. Selections for inherited roles, PIM and identity can be supplied with `-Override` or sampled with `-SelectionVariants 1–5`; variants do not represent every selectable scope.
- **Options:** `-SelectionVariants 0–5`, `-Include`/`-Kind`, `-MaxRequests`, `-Release`/`-TemplatePath`, `-ExcelPath`; see `Get-Help ./scripts/Export-AzureWorkbookData-v1.0.15.ps1 -Full`.
- **Previous releases:** `main` carries only the current Workbook, ARM templates, and exporter. To use an older reviewed JSON with the current exporter, recover the original file from Git history and pass it with `-TemplatePath`.
- **Copilot in Excel** (optional, separate use of AI, approved account only): paste the [prompt](COPILOT-PROMPT.md); it builds a draft verification plan by team (action, Microsoft Learn link, where to confirm, owner and status columns) with a work path in ten steps by native severity (alerts, attack paths, Defender High → Low, network, privileged access, configuration, Policy, Advisor, governance, gaps) and summarizes the evidence, including alerts, attack paths and the identity samples, without its own risk score (priority stays with the owners), for human review.

## Preview features

Preview features can change or be withdrawn; the workbook marks them “Preview (checked on 2026-12-20)”. Benchmark: MCSB v1; v2 is in preview (checked on 2026-12-20).

| Item | Where the workbook uses it | Source |
|---|---|---|
| Defender for Cloud Health Reports API (`2023-05-01-preview`) | Workloads → Defender coverage (health reports) | [Health Reports - List](https://learn.microsoft.com/en-us/rest/api/defenderforcloud-composite/health-reports/list?view=rest-defenderforcloud-composite-preview)|
| Security Contacts API (`2023-12-01-preview`) | Governance → Recommendations and benchmark (Defender), security contacts | [Security Contacts - List](https://learn.microsoft.com/en-us/rest/api/defenderforcloud-composite/security-contacts/list?view=rest-defenderforcloud-composite-preview)|
| Diagnostic Settings API (`2021-05-01-preview`) | Telemetry → Key Vault auditing (chosen vault) | [Diagnostic Settings - List](https://learn.microsoft.com/en-us/rest/api/monitor/diagnostic-settings/list?view=rest-monitor-2021-05-01-preview)|
| Microsoft cloud security benchmark v2 (initiative and `AI` family) | Governance → Azure Policy and Recommendations and benchmark (Defender) | [MCSB v2 (preview)](https://learn.microsoft.com/en-us/security/benchmark/azure/overview)|
| Report an impact (Service Health) | Mentioned in Governance → Lifecycle | [Report an impact](https://learn.microsoft.com/en-us/azure/service-health/report-issue)|
| Defender for Cloud DevOps Security workbook | Mentioned in Overview → References | [Defender for Cloud workbooks](https://learn.microsoft.com/en-us/azure/defender-for-cloud/custom-dashboards-azure-workbooks)|

## Validation performed

**1.0.14 (2026-12-22).** The kinds of evidence below are kept apart.

- **Exporter (automated script with no manual step, pt-br and en-us, a lab and two authorized environments):** `-SelfTest` 175/175; 60, 56 and 52 checks passed, 0 failed, including one team vocabulary (Identity, Security) in the exported Plan rows and in both workbooks.
- **Copilot in Excel (lab):** the 1.0.14 prompt was accepted; Resumo_Coleta with the ten-step work path, Plano_Verificacao with the Step column, "queried, no rows" for empty alerts and attack paths, a single Security team.
- **1.0.13 (published 2026-12-22):** CI passed; inherited assignments named in every row (57, 30, 115), attack paths with entry point and target (8 of 8), Key Vault inventory and access policies equal to Resource Graph; no Managed HSM in the three environments.
- **1.0.12 (published 2026-12-22):** CI passed; Excel with 12 worksheets equal to the manifest on a real export (278 alerts, 9 attack paths).
- **1.0.11 (published 2026-12-22):** CI passed; inherited, PIM and per-identity grids equal to the Azure API in a lab and a second environment (13 = 13 with 2 inherited from a management group); paging beyond 115 assignments not exercised.

## Official documentation

- [Workbooks](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-overview) · [limits](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-limits) · [visual indicators and icons](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-traffic-lights)
- [Resource Graph](https://learn.microsoft.com/en-us/azure/governance/resource-graph/overview) · [Management groups](https://learn.microsoft.com/en-us/azure/governance/management-groups/overview)
- [CAF — Secure](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/secure/overview) · [Defender for Cloud risk prioritization](https://learn.microsoft.com/en-us/azure/defender-for-cloud/risk-prioritization) · [Azure Policy compliance states](https://learn.microsoft.com/en-us/azure/governance/policy/concepts/compliance-states)

## Limits

- Where applicable, `-Full` removes the terminal `take 1000` and follows available API continuation. It does not remove other query or service limits; a partial result remains incomplete. Equal counts do not prove complete coverage. Ordering is not prioritizing.
- Resource Graph accepts 1,000 subscriptions per query; some ARM panels read only the first page.
- The template is below 2,000,000 bytes and the 1.0.11 templates deployed; the exact service limit is not documented, so larger future templates can be rejected.

## Notice, AI use and attributions

Maintained by Fabio Rodrigues Vieira Costa, without warranty ([disclaimer](../../DISCLAIMER.md), [MIT License](../../LICENSE)); the AI notice is at the top of this guide. The workbook runs predefined queries without generative AI. Screenshots in `media/` are real (lab). Exports and screenshots contain names and IDs: keep them private and never post credentials.
