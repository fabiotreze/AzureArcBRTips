# Azure — Security Posture and Exposure

> **Personal, independent project.** This workbook is not an official Microsoft product or documentation and has no institutional endorsement. See the [disclaimer](../../DISCLAIMER.md) and the [security policy](../../SECURITY.md).
>
> **AI assistance and human review.** AI tools assisted the authoring. The workbook runs predefined queries without generative AI. The optional Copilot in Excel step is a separate use of AI, on your own export, and produces a draft that requires human review and confirmation at official sources (see [Notice, AI use and attributions](#notice-ai-use-and-attributions)). Keep environment data, exports and diagnostics private.
>
> **Scope:** findings are evidence to check at the source; no data does not prove no exposure, and the results do not certify security or compliance.

**Current version: 1.0.4** · **Languages:** English / Português · **Mode:** read-only queries. Deploying or saving creates or updates a workbook resource without changing the assessed resources ([permissions](#requirements-and-permissions)).

[English](README.md) · [Português](README.pt-BR.md) · [Changelog](CHANGELOG.md) · [Workbook JSON](../azure-security-posture-and-exposure-workbook-v1.0.4-compact-en-us.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Fazure-security-posture-and-exposure-v1.0.4-en-us-azuredeploy.json)

Azure Monitor workbook for reviewing security posture and exposure across selected subscriptions and, optionally, one Log Analytics workspace. The workbook runs predefined, read-only queries. An optional PowerShell exporter collects the same data into local files, prepares a text-only Excel file offline and supports an optional verification plan drafted with Copilot in Excel.

**Method:** evidence-based posture review following the posture sustainment cycle of the [Cloud Adoption Framework Secure methodology](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/secure/overview) (accessed 2026-12-19): recurring assessment, evidence-based reporting and remediation prioritized by the owners. It does not compute risk or certify compliance.

## Package

| File | Purpose |
|---|---|
| [`azure-security-posture-and-exposure-workbook-v1.0.4-compact-en-us.json`](../azure-security-posture-and-exposure-workbook-v1.0.4-compact-en-us.json) | Workbook template, English (US) |
| [`azure-security-posture-and-exposure-workbook-v1.0.4-compact-pt-br.json`](../azure-security-posture-and-exposure-workbook-v1.0.4-compact-pt-br.json) | Workbook template, Portuguese (Brazil); same queries, panels and scope |
| [`azure-security-posture-and-exposure-v1.0.4-en-us-azuredeploy.json`](../../templates/azure-security-posture-and-exposure-v1.0.4-en-us-azuredeploy.json) | ARM template for the English (US) button; embeds the EN-US JSON unchanged |
| [`azure-security-posture-and-exposure-v1.0.4-pt-br-azuredeploy.json`](../../templates/azure-security-posture-and-exposure-v1.0.4-pt-br-azuredeploy.json) | ARM template for the Portuguese (Brazil) button; embeds the PT-BR JSON unchanged |
| [`Export-AzureWorkbookData-v1.0.4.ps1`](../../scripts/Export-AzureWorkbookData-v1.0.4.ps1) | Optional read-only exporter and offline Excel preparation |
| [`New-ComparisonWorkbook-v1.0.4.ps1`](../../scripts/New-ComparisonWorkbook-v1.0.4.ps1) | Optional local helper that adds the previous collection to a new Excel file for the comparison step |
| `README.md`, `README.pt-BR.md`, [`CHANGELOG.md`](CHANGELOG.md), `media/` | This guide, the version history and lab screenshots |

Earlier versions remain in the Git history and in the [changelog](CHANGELOG.md).

## What the workbook answers

**The workbook is:** a data consolidator · support for prioritizing analysis · a verification checklist · the basis of a continuous improvement program. **It is not:** a recommendation or a formal assessment (see [Interpretation](#interpretation)).

**The workbook does NOT replace:** Microsoft Defender XDR · Microsoft Defender for Endpoint · Microsoft Defender for Identity · Microsoft Sentinel · Microsoft Entra admin center · Azure DevOps · GitHub Advanced Security · incident response tools · monitoring of on-premises Active Directory and AD CS · posture tools for other clouds (AWS Security Hub, Oracle Cloud Guard).

| Question | Where to answer it |
|---|---|
| Which posture and exposure signals are visible in this scope? | Overview, Network, Data and secrets, Workloads, AI |
| Can we investigate? | Telemetry (coverage, retention and data quality) |
| Who is responsible? | Identity, Defender for Cloud governance and Governance |
| What should we analyze first? | Plan: findings by source with each source's native signal; analysis order is the team's decision |

- **Top controls:** Management group → Subscriptions → Period → Workspace (Logs).
- **Two independent scopes:** inventory and posture (Azure Resource Graph) use the selected subscriptions; Logs use only the selected workspace and Period and do not inherit the subscription filter. The workspace can live in another subscription.
- **Tabs:** Overview, Governance, Telemetry, Identity, Network, Data and secrets, Workloads, AI, DevSecOps, SecOps and, last, **Plan**.
- **Guidance** is the only global toggle (Off by default). Off shows one sentence per tab; On shows the positioning, the questions table, each panel's notes and the ⓘ help. It does not change data. The workbook follows the portal theme (for the dark theme: **Portal settings → Appearance → Dark**).
- **Plan** offers nine evidence sources: Configuration, Network, Defender, Plans, RBAC, Policy, Exemptions, Advisor and Guardrails. Each source's native signal is shown unchanged: Defender severity, Advisor impact, Policy compliance state and effect. The workbook creates no priority scale and does not equate signals from different sources.
- **Reference model:** every signal is read with three Microsoft references, each with one role. [CAF / Azure landing zones](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-areas): where the control applies and who operates it (shared platform or workload; design area). [Zero Trust / Security Adoption Framework](https://learn.microsoft.com/en-us/security/zero-trust/implement-overview): what to protect and why (Identity, Endpoints, Applications, Data, Infrastructure, Network, AI; DevSecOps and SecOps are SAF disciplines used for navigation, not technology pillars). [Microsoft cloud security benchmark](https://learn.microsoft.com/en-us/security/benchmark/azure/introduction): which control is checked, only with a direct correspondence; a partial reading is never a compliance score. Microsoft maps the pillars to the design areas in [Incorporate Zero Trust practices in your landing zone](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-area/security-zero-trust). The model is in **Overview → References** and at the end of each tab.
- **Finding things:** **Overview → Visibility map → What do you want to check?** lists Tab → Section paths (for example Telemetry → Activity log; Governance → Recommendations and benchmark (Defender); Workloads → Defender coverage). They are text paths.

## Guided path

**In the portal (read-only):**

1. Check [Requirements and permissions](#requirements-and-permissions) and get authorization from the organization responsible for the environment.
2. [Import](#import) the JSON of your language and close without saving, or deploy with the button above if a saved workbook resource is wanted.
3. Select management group, subscriptions, period and, if needed, the workspace. Turn **Guidance** On when you need the notes.
4. Read **Overview**, then the tabs, then **Plan**, following [Interpretation](#interpretation).
5. Confirm each finding at its source before any change ([Validation](#validation)).

**Optional offline steps (local files):**

6. [Step 1 — read-only export](#optional-step-1--read-only-export): self-test, one export with the workbook closed, then re-run only incomplete units.
7. [Step 2 — prepare Excel offline](#optional-step-2--prepare-excel-offline): validate the ZIP, then write `workbook-export-origens.xlsx`.
8. [Step 3 — verification plan with Copilot in Excel](#optional-step-3--verification-plan-with-copilot-in-excel): only with authorization and an approved organizational account; the result is a draft for human review.
9. [Step 4 — compare with the previous collection](#optional-step-4--compare-with-the-previous-collection): after a new collection, add the previous one as `Anterior_*` sheets and let Copilot create `Comparacao` (never "Fixed").
10. Review with the owners and run the [next round](#next-round).

## Requirements and permissions

Use least privilege. A user sees only what their roles allow; missing permission shows up as empty, denied or partial results, not as "no findings".

| Step | What you need | Source |
|---|---|---|
| Inventory and posture (Azure Resource Graph) | At least read access (for example **Reader**) on the selected subscriptions. Resource Graph returns results only for subscriptions you can read. | [Resource Graph permissions](https://learn.microsoft.com/en-us/azure/governance/resource-graph/overview#permissions-in-azure-resource-graph) |
| Defender for Cloud recommendations and alerts | **Reader** or **Security Reader** on the subscription. | [Defender for Cloud roles](https://learn.microsoft.com/en-us/azure/defender-for-cloud/permissions) |
| Logs (selected workspace) | Read access to the workspace data, for example **Log Analytics Reader** on the workspace. Protected tables (preview) need an explicit grant; without it, queries return no data and no error. | [Manage access to Log Analytics workspaces](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/manage-access) |
| Cost panels | **Cost Management Reader** (or Contributor) on the subscription; management-group cost needs it on the management group. For EA accounts, *AO view charges* must be enabled. | [Assign access to Cost Management data](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/assign-access-acm-data) |
| Open a saved shared workbook | `microsoft.insights/workbooks/read`, for example **Workbook Reader**, plus the data roles above. | [Workbooks access control](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-overview#access-control) · [Monitor built-in roles](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/monitor) |
| Save the workbook | `microsoft.insights/workbooks/write`, for example **Workbook Contributor** or **Monitoring Contributor** on the resource group. | same as above |
| Deploy with a button | Write access on the workbook resource and all operations on `Microsoft.Resources/deployments` in the target resource group (for example **Monitoring Contributor**, which includes both). | [Deploy to Azure button](https://learn.microsoft.com/en-us/azure/azure-resource-manager/templates/deploy-to-azure-button#prerequisites) |
| Optional exporter | PowerShell 7.2+, the `Az.Accounts` module and a session already signed in to the intended tenant. The same read roles at **subscription** scope (resource-group-only read access is not supported), read access to the workspace and Cost Management Reader for cost panels. | this guide |
| Optional Excel preparation | No Azure sign-in or network. `-ValidateOnly` runs on any OS; creating the `.xlsx` requires Windows with desktop Excel. | this guide |
| Optional comparison helper | Windows with desktop Excel; two `.xlsx` files created by `-PrepareExcel`. No Azure sign-in or network. | this guide |
| Optional Copilot in Excel | An eligible license and access enabled by your organization; authorization for that data; an organizational account and service approved for it. | [Copilot in Excel FAQ](https://support.microsoft.com/en-us/excel/copilot/frequently-asked-questions-about-copilot-in-excel) |

**Effects of each step**

| Step | Effect |
|---|---|
| Open the JSON and run the queries | Reads Azure data. Nothing is saved. |
| Save the workbook or deploy with a button | Creates or updates a `microsoft.insights/workbooks` resource (a write operation). The queries stay read-only. |
| Exporter `-SelfTest` | No Azure calls (mock transport). Writes a `wbexport-selftest-<UTC time>` folder with mock data in the current folder. |
| Exporter plan (without `-Execute`) | No Azure calls. Writes `plan.json` and `inventory.csv` to the output folder. |
| Exporter `-Execute` | Sends only read requests to Azure and writes CSV, JSON, `manifest.json`, `status.json`, `summary.csv`, `rerun-incompletos.txt` and, with `-Zip`, `workbook-export.zip` to `-OutputDirectory`. |
| `-PrepareExcel -ValidateOnly` | Reads the ZIP. Writes nothing. |
| `-PrepareExcel` | Reads the ZIP and writes one new local `.xlsx`. Never overwrites a file. |
| `New-ComparisonWorkbook-v1.0.4.ps1` | Reads the two `.xlsx` files (A read-only, B only copied) and writes one new local `comparacao-<timestamp>.xlsx` next to B. Nothing is sent to Azure. |
| Copilot in Excel | Edits the Excel file you open (new sheets). It does not change Azure. Saved changes are visible to anyone with access to the file. |

**Costs.** Resource Graph is a free, throttled service ([overview](https://learn.microsoft.com/en-us/azure/governance/resource-graph/overview#throttling)). Azure Monitor does not charge for log queries except for Basic and Auxiliary logs and data in long-term retention, which are billed per GB scanned; it charges for retrieving metrics through the REST API ([Azure Monitor cost and usage](https://learn.microsoft.com/en-us/azure/azure-monitor/fundamentals/cost-usage); [Logs cost](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/cost-logs)). The workbook and the exporter read three metrics items. Copilot in Excel requires its own license. Check current pricing for your environment before running.

## Import

1. Azure portal → **Monitor** → **Workbooks** → **New**.
2. Open the **Advanced Editor** (`</>`), keep **Gallery Template**, replace the content with one of the JSON files and select **Apply**.
3. Choose management group, subscriptions, period and, if needed, the workspace.
4. To keep the use read-only, close the workbook without saving. Saving creates a workbook resource in Azure (a write operation) and is not required.

Some panels depend on tables, solutions or roles that may not exist in your environment.

## Interpretation

- **Configuration is not reachability or traffic.** An NSG rule or a role assignment shows what is configured; confirming effective reach, use and need is part of the verification.
- **Each source has its own signal.** Defender severity, Advisor impact and Policy state/effect are not the same scale. Advisor impact is not severity. Do not add up or equate scores from different sources.
- **States.** *Read* = the source answered; *No rows observed* = a successful read with no matches (not proof of absence); *Not verified* = no workspace, denied, failed, blocked or a result that cannot tell a missing table from no data; *Partial* = incomplete source result; *Not applicable* = the panel is hidden in this state, the selection is a combination the workbook does not show, or the selection source has no selectable row (for example no AKS cluster); *Not collected in this run* (exporter `skipped-filtered`) = the unit was outside that run's `-Include`/`-Kind` filter (for example the `rerun-incompletos.txt` re-run), not a failure or a zero. A throttled (HTTP 429), failed or partial read is *Not verified* or *Partial*, never zero. Unknown properties are shown as *Not determined*, never as on or off.
- **Current snapshot.** Inventory reflects the time of the query, not a historical series.
- **Scenario A/B/C** (Overview → Environment): A = Defender CSPM and Defender for Servers on; B = some paid Defender plan, but not both; C = no paid plan (free Foundational CSPM only). It shows which Defender signals can exist, not a security score: in C, no attack paths, risk prioritization or server alerts means the source is not enabled ([CSPM plans](https://learn.microsoft.com/en-us/azure/defender-for-cloud/concept-cloud-security-posture-management) · [Defender for Servers](https://learn.microsoft.com/en-us/azure/defender-for-cloud/defender-for-servers-overview)).
- **Backup** shows OK only when backup jobs were observed in the window; otherwise "No jobs observed in scope and period". Resource Graph keeps about 14 days of jobs; zero in one source is not "no backups".
- **AI cost "Previous month"** uses an explicit Custom range (first to last day of the previous month, UTC); current month and current week use the Cost Management presets.
- **Microsoft Graph** shows "/content GET 2xx requests": observed HTTP requests, not proof of a completed download. **Microsoft 365** file activity is limited to SharePoint and OneDrive.
- **Change history** (Resource Graph, 14-day retention) uses one fixed *Effective window* (UTC) shown in the titles: Period or 14 days, whichever is shorter. A per-day summary before "Changes in the period" filters the list and its total when you select a day.
- **Activity log** has three separate sources: the Azure Activity Log read live from ARM, the `AzureActivity` events in the selected workspace and the Resource Graph change history (about 14 days). When the workspace has no `AzureActivity` events in the period, workspace panels show **Not verified**, not "no failures".
- **Service Health** follows Microsoft's [Resource Graph samples](https://learn.microsoft.com/en-us/azure/service-health/resource-graph-samples): advisories and planned maintenance count as active while their end time (`ImpactMitigationTime`) is in the future; service issues while `Status` is `Active`. For health advisories the end time is the advisory's end, not a retirement date (see Service retirements from Advisor). Emerging issues are not tied to subscriptions and are not in Resource Graph, so an empty list does not rule them out.
- **Resource Graph freshness:** Resource Graph is eventually consistent; confirm with the resource provider before any irreversible action ([query strategy](https://learn.microsoft.com/en-us/azure/governance/resource-graph/choose-query-strategy)).

**Lab screenshots.** Real portal captures from a lab environment with identifiers hidden. They were taken during v1.0.2 pre-release testing, so some labels differ from the current version: the English indicator values read "de" where the current version shows "of", and the Portuguese Plan screen shows English source names and the reading "Observed" where the current version shows Portuguese labels. Lab counts are examples, not benchmarks.

![Overview, Key indicators: a table with Indicator, Value, Source and Availability; for example "Resources without an owner tag: 200 de 204" and "Workspaces with retention below 90 days: 4 de 4".](media/asp-indicators-en-us.png)

![Plan, Defender source: rows-per-source tiles, the Evidence source selector and evidence rows with the native signal "Native Defender severity: High" highlighted in red; item IDs are blurred.](media/asp-plan-defender-en-us.png)

## Validation

**Validate the package before use.**

- Review the JSON, ARM templates and script before running them. Each ARM template embeds the JSON of its language unchanged; `-Execute` accepts only the reviewed v1.0.4 templates (and the published v1.0.3 and v1.0.2 pairs), checked by SHA-256 (renamed copies are recognized). `-Release` defaults to `1.0.4`; `-Release 1.0.3` or `1.0.2` needs those JSON files next to the script or in `workbooks/` (or `-TemplatePath`).
- Run the exporter self-test in both languages; it must end with `0 failed`.
- Test outside production first, with the same language, subscriptions, workspace, period and selections when you compare the portal with an export.
- Both ARM templates of v1.0.3 (EN-US and PT-BR; v1.0.4 keeps the same template structure) were deployed successfully with Azure PowerShell in a test resource group, although the workbook resource is larger than the 1 MB per resource definition that Microsoft Learn recommends as a [best practice](https://learn.microsoft.com/en-us/azure/azure-resource-manager/templates/best-practices#template-limits). Deploying through the buttons uses the same templates from GitHub.

**Validate each finding at its source.** The workbook and the export point to evidence; confirm it in the service that owns the signal (IAM at the scope; NSG › inbound rules › effective security rules on the NIC or subnet; Defender for Cloud › Recommendations; Policy › Compliance; Advisor › Recommendations) and in current Microsoft documentation before any change.

### Optional step 1 — read-only export

Run the commands below from the repository root (the folder that contains `scripts/` and `workbooks/`). The script finds the templates in `workbooks/` automatically. If you download the files standalone, keep the script and both JSON files together in one folder; the script checks its own folder first. `-TemplatePath` still accepts an explicit file. The script does not sign in, prompt or change context, and sends only read requests.

**How to get the IDs** (read-only Az PowerShell, after `Connect-AzAccount`):

```powershell
(Get-AzContext).Tenant.Id                                   # tenant ID
Get-AzManagementGroup | Select-Object Name, DisplayName     # management group ID = Name; the Tenant root group ID is the tenant ID
Get-AzSubscription -TenantId '<tenant-id>' | Select-Object Name, Id, State
# Log Analytics workspace resource ID by name, across the tenant (module Az.ResourceGraph)
Search-AzGraph -UseTenantScope -Query "resources | where type =~ 'microsoft.operationalinsights/workspaces' and name =~ '<workspace-name>' | project id"
# Without Az.ResourceGraph: current subscription only (Set-AzContext -Subscription '<subscription-id>' changes only your local context)
Get-AzResource -ResourceType 'Microsoft.OperationalInsights/workspaces' -Name '<workspace-name>' | Select-Object ResourceId
```

The root management group ID is the same value as the Microsoft Entra tenant ID ([management groups](https://learn.microsoft.com/en-us/azure/governance/management-groups/overview)).

```powershell
Connect-AzAccount -Tenant '<tenant-id>'

# Offline self-test (mock transport, no Azure calls)
./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -SelfTest -Language en-us

# Offline plan: inventory and predicted states, no Azure calls
./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -Language en-us -SubscriptionId '<subscription-id>' -WorkspaceResourceId '<workspace-resource-id>'

# Complete read-only export to one private ZIP
./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -Execute -Full -Zip -IncludeOnDemand -Language en-us `
  -TenantId '<tenant-id>' -ManagementGroupId '<management-group-id>' `
  -SubscriptionId '<subscription-id-1>','<subscription-id-2>' `
  -WorkspaceResourceId '<workspace-resource-id>' -Period 7d `
  -OutputDirectory '<new-private-folder>'
```

**Maximum coverage.** Add `-SelectionVariants 5` to the same command to also run the panels that depend on a selection (for example a cluster, an AI account or a subscription): the exporter picks up to five values from the selection source and labels those entries as variants (`parity = variant`), not as your workbook selection.

```powershell
./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -Execute -Full -Zip -IncludeOnDemand -SelectionVariants 5 -Language en-us `
  -TenantId '<tenant-id>' -ManagementGroupId '<management-group-id>' `
  -SubscriptionId '<subscription-id-1>','<subscription-id-2>' `
  -WorkspaceResourceId '<workspace-resource-id>' -Period 7d `
  -OutputDirectory '<new-private-folder>'
```

#### End-to-end flow

1. **Self-test:** `./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -SelfTest -Language en-us` (and `pt-br`) must end with `0 failed`.
2. **One export, with the workbook closed:** `-Execute -Full -Zip` with `-TenantId`, `-ManagementGroupId`, `-SubscriptionId`, `-WorkspaceResourceId` and `-Period` writes `workbook-export.zip` in `-OutputDirectory`.
3. **Incomplete units:** run the command in `rerun-incompletos.txt` (next to the ZIP). It re-runs only `error-throttled`, `error-service`, `error-timeout` and `partial` units with `-Include`, in a separate `-rerun-` folder; other units show there as `skipped-filtered` (*Not collected in this run*), so keep the first ZIP for them. A `partial` whose only cause is a Log Analytics table the workspace does not have (`union isfuzzy` skipped it) is not re-run: re-running does not change the result.
4. **Excel:** `-PrepareExcel -ValidateOnly -ZipPath <workbook-export.zip>` checks the ZIP on any OS without writing a file; `-PrepareExcel -ZipPath <workbook-export.zip>` (Windows with desktop Excel) writes `workbook-export-origens.xlsx` with `Origem_Execucao`, `Origem_Evidencias` and `Origem_Resumo`.
5. **Copilot in Excel (optional):** open that file and paste the prompt from [Step 3](#optional-step-3--verification-plan-with-copilot-in-excel); it asks Copilot to create `Comece_Aqui`, `Plano`, `Cobertura` and `Reconciliacao` without changing the source sheets. Copilot in Excel may leave official references as text ("name — URL") instead of clickable links.
6. **Review with the owners:** read `Comece_Aqui`, `Plano`, `Cobertura` and `Reconciliacao`; fill Decision, Agreed date and Validation evidence (and `Status`, `Responsavel`, `DataConclusao`) with each owner. Confirm at the source before any change: Resource Graph is eventually consistent.
7. **Next round:** a new export with the same scope; compare by `IdItem`. A missing item is "Not observed in this collection" and suggests a fix only when both runs are complete, with the same subscriptions and no new coverage gaps.
8. **Optional — compare with the previous collection (Windows with desktop Excel):** see [Step 4](#optional-step-4--compare-with-the-previous-collection).

#### Running with fewer interruptions

1. **Self-test first:** `./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -SelfTest -Language en-us` (and `pt-br`) runs offline with a mock transport and must end with `0 failed`.
2. **One main run, with the workbook closed.** The portal and the exporter draw on the same service quotas: Resource Graph counts queries per user in a time window ([throttling guidance](https://learn.microsoft.com/en-us/azure/governance/resource-graph/concepts/guidance-for-throttled-requests)); Azure Resource Manager uses token buckets per subscription and principal ([request limits and throttling](https://learn.microsoft.com/en-us/azure/azure-resource-manager/management/request-limits-and-throttling)); Logs and the Activity Log have per-user request limits ([Azure Monitor service limits](https://learn.microsoft.com/en-us/azure/azure-monitor/fundamentals/service-limits)); the Cost Management Query API throttles by query processing units with quotas per tenant ([rate limits](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/manage-automation)). Do not refresh the workbook, especially AI → Consumption and cost, while the exporter collects.
3. **The exporter waits on throttling by itself.** Requests are sequential. HTTP 429/503 are retried at most 3 times after the wait the service asks for (`Retry-After`, `x-ms-user-quota-resets-after`, Cost Management `x-ms-ratelimit-microsoft.costmanagement-*-retry-after`); 400/401/403/404 are never retried; a transport error is retried once; each wait is capped at 120 s and a run spends at most 900 s in retry waits. Cost Management calls are spaced: at least 3 s apart, and 20 s apart for the same scope when the service returns no remaining-quota header. Microsoft documents the Query API quotas per tenant and the `x-ms-ratelimit-microsoft.costmanagement-qpu-*` headers ([rate limits](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/manage-automation)), not a per-call spacing: this spacing is an exporter heuristic, not a Microsoft value. A request still throttled after the retries is recorded as `error-throttled` (Not verified), never as zero.
4. **Re-run only what is incomplete.** At the end of an `-Execute` run, `rerun-incompletos.txt` (next to the ZIP and inside it) has the exact command, with the same scope, period, language and options plus `-Include`, for the units that ended `error-throttled`, `error-service`, `error-timeout` or `partial`, and the selection sources and totals they need. `not-applicable-*` and `blocked-scope-widening` are not re-run, nor is a `partial` caused only by Log Analytics tables the workspace does not have. For Log Analytics, the reason says why: a missing table or column is named (`SEM0100`), and a `union isfuzzy` partial lists the tables it skipped (a coverage gap: the connector or solution is not enabled in that workspace).
5. **Change history is limited to 14 days** ([retention](https://learn.microsoft.com/en-us/azure/governance/resource-graph/changes/resource-graph-changes)). Resource Graph returns at most 1,000 records per page and continues with `$skipToken` ([working with large data sets](https://learn.microsoft.com/en-us/azure/governance/resource-graph/concepts/work-with-data)); when it reports truncation without a token, the exporter (with `-Full`) splits the same fixed window by UTC day, merges, removes duplicates and compares the count with the panel total (`ok` when equal, otherwise `partial`).
6. **Recurring or large cost data:** use Cost Management exports instead of repeated on-demand queries ([best practices](https://learn.microsoft.com/en-us/azure/cost-management-billing/automate/usage-details-best-practices); [small datasets on demand](https://learn.microsoft.com/en-us/azure/cost-management-billing/automate/get-small-usage-datasets-on-demand)).

#### Scope, volume and limits

- `-TenantId` must match the current context; subscriptions (1–50) must belong to it and sit under `-ManagementGroupId`. The management group never widens the subscription list.
- `-WorkspaceResourceId` is one full resource ID per run; without it, Logs panels are skipped.
- **`-Full` returns the complete output.** It removes the exporter's own caps (rows, pages and metrics) and the workbook grid display cap: the final `| take 1000` of Resource Graph and Logs queries is not sent, and Resource Graph returns every row through paging (`$skipToken`). Each entry's notes in `manifest.json` record the removal. Other row operators (for example `top N by` in charts and tiles) keep their original meaning. Not combinable with `-MaxRows`/`-SampleRows`.
- **Service limits still apply.** Resource Graph returns up to 1,000 rows per page (the exporter pages to the end). Logs have no paging in this API: the result goes up to the service limit (500,000 rows or the maximum response size); if reached, the entry is `partial`. **Logs** are read from the `PrimaryResult` table by column name; malformed rows are an error and a partial result is never counted as a valid zero.
- **Scope size.** The exporter never sends a Resource Graph request with more than 1,000 subscriptions (`blocked-scope-too-large`) and marks a response limited to the first 10,000 subscriptions as `partial` ([troubleshooting](https://learn.microsoft.com/en-us/azure/governance/resource-graph/troubleshoot/general); [throttling guidance](https://learn.microsoft.com/en-us/azure/governance/resource-graph/concepts/guidance-for-throttled-requests)).
- Defaults: `-MaxRows 1000`, `-MaxRequests 1500` (5000 with `-Full`), `-TimeoutSec 120`, `-SampleRows 0`, `-SelectionVariants 0`. If the request budget runs out, the remaining entries are `skipped-budget`.
- Panels that need a selection stay blocked unless you pass `-Override` or `-SelectionVariants`. `-IncludeOnDemand` also runs on-demand panels. Management-group cost runs only with `-AllowManagementGroupScope`.
- Output stays local; UNC, OneDrive and Cloud Shell clouddrive paths are refused (Cloud Shell needs `-AcknowledgeCloudShellStorage`). Check `status.json`, `manifest.json` and `summary.csv`: states such as `empty`, `partial`, `denied`, `blocked-*` and `skipped-*` are reported separately.
- **CSV formula neutralization.** A CSV opened directly in a spreadsheet can evaluate cells as formulas. CSV values that start with `=`, `+`, `-`, `@`, TAB, CR (or their full-width forms) or an apostrophe get one leading apostrophe; remove exactly one to recover the value. `data/*.json` keep the raw values and are the authoritative evidence. Each `manifest.json` entry records `csvNeutralizedCells`, and `csvFormulaNeutralization` summarizes the rule and per-file counts. Negative numbers therefore appear as text in the CSV; use the JSON or `-PrepareExcel` for analysis.
- To compare with the portal, use the same language, subscriptions, workspace, period and selections. With `-Full`, the export has more rows than the portal grid.

### Optional step 2 — prepare Excel offline

Runs without Azure sign-in or network and only reads the ZIP. Validate first on any OS; creating the `.xlsx` requires Windows with desktop Excel.

```powershell
./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -PrepareExcel -ValidateOnly -ZipPath '<new-private-folder>/workbook-export.zip'
./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -PrepareExcel -ZipPath '<new-private-folder>/workbook-export.zip'
```

The result, `workbook-export-origens.xlsx` next to the ZIP (or `-ExcelPath`), has three text-only sheets:

- `Origem_Execucao`: every `summary.csv` row;
- `Origem_Evidencias`: every row of the nine Plan sources, with `ArquivoOrigem`;
- `Origem_Resumo`: each Plan source's total rows in the environment, to check that the evidence is complete.

Existing files are never overwritten. ZIPs from exporters 1.0.0, 1.0.1 and 1.0.2 are still accepted. For 1.0.3 and 1.0.4 ZIPs, `-PrepareExcel` removes the CSV neutralization prefix (and refuses values that are not in that form) before writing text-only cells, so the three sheets keep the raw values. The file is saved in automatic calculation mode; Copilot in Excel edits only workbooks whose Calculation Options are set to Automatic. In 1.0.0 runs, Defender, Advisor, Policy and Configuration may have stopped at 1,000 rows; `Origem_Resumo` shows the gap.

### Optional step 3 — verification plan with Copilot in Excel

**Before you start.** This step sends the export content to an AI service. Use it only with authorization from the organization responsible for the environment and for that processing, with an organizational account and a Copilot service approved for that data, and keep the file in a location approved by your organization. Do not use personal accounts or unapproved services. Copilot can make mistakes; Microsoft asks users to review, edit and verify anything Copilot creates before relying on it, and saved Copilot changes are visible to anyone with access to the file ([Copilot in Excel FAQ](https://support.microsoft.com/en-us/excel/copilot/frequently-asked-questions-about-copilot-in-excel)).

Open `workbook-export-origens.xlsx` in Excel with Copilot and use the prompt below. No manual import is needed: everything comes from the three source sheets. The result is a **draft**: review it with the owners and confirm each item at its official source before acting or sharing. Copilot in Excel may leave official references as text ("name — URL") instead of clickable links; copy the URL to open it. If Copilot does not finish (for example, it stays in "Thinking" without creating the sheets), stop it, open a new chat and send the prompt in two messages: first up to step 3, adding "Do only steps 1 to 3 now"; then "Now do steps 4 to 8 with the same rules".

````text
Goal: create, in this same file, the sheets Comece_Aqui, Plano, Cobertura and Reconciliacao from Origem_Execucao, Origem_Evidencias and Origem_Resumo (a read-only export of the "Azure — Security Posture and Exposure" workbook). Do not change the source sheets. Use only the data in this file. Write in English and keep source values untranslated (for example "Assigned role: Owner", "Native Defender severity: High"). Leitura holds the export keys "Observado" (observed), "Conferir" (review) and "Ver Defender" (see Defender); show them with that English meaning. Keep the sheet names above so the plan matches the Portuguese guide. The file comes from -PrepareExcel (exporter 1.0.3 or later): values no longer carry the CSV formula-neutralization apostrophe; the raw evidence is the JSON in data/*.json inside the ZIP. Do not treat a leading apostrophe as data.

The result is a verification checklist, not an assessment: it does not prove an incident, exploitation, impact, compliance or remediation. Every conclusion cites IdItem, ArquivoOrigem, the evidence (Evidencia or SinalFonte), the effective scope (Assinatura and Escopo/Recurso) and the query state; without them, write "Not verified". An item missing between runs is "Not observed in this collection", never "Fixed". Do not create a score, a common scale, waves, deadlines or priority across sources. Each source keeps its own native signal: Defender severity, Advisor impact (not severity), Policy state and effect.

1. Completeness (do first and show it at the top of Comece_Aqui)
- Count Origem_Evidencias rows by Fonte and compare with Origem_Resumo.Linhas. Mapping: Configuration=Configuração, Network=Rede, Defender=Defender, Plans=Planos, RBAC=RBAC, Policy=Policy, Exemptions=Isenções, Advisor=Advisor, Guardrails=Guardrails.
- If a source has fewer evidence rows than its total, write "Sample: X of Y rows" for that source and do not use it to say what matters most in the environment. Recommend a new export with -Full (exporter 1.0.1 or later) only when the gap comes from an exporter local cap (clippedAfterFetch = True or a run without -Full); if it comes from permission, throttling, service sourceTruncated, a missing selection or retention, state the cause and do not recommend -Full. If Origem_Resumo is empty, write "Completeness cannot be verified".
- In Origem_Execucao, translate each state into one status: ok = "Read" (when reason starts with "split into", the change history was read in daily windows and matched its total: say so); empty = "No rows observed" (successful read, not proof of absence); partial = "Partial" (incomplete, never a zero or an absence; cite the reason, for example a gap against the *_tot count); not-applicable-selection, not-applicable-no-candidate, skipped-hidden-in-this-state and blocked-selection-required with executed variants = "Not applicable" (a selection the workbook does not show, or no selectable row such as no AKS cluster; not a failure and not a zero); skipped-filtered = "Not collected in this run (-Include/-Kind filter)" (the unit was outside this run's -Include or -Kind filter, for example in the rerun-incompletos.txt re-run; not a failure, a zero or an absence; for that unit, use a collection that included it); error-throttled (HTTP 429 after the exporter waited and retried), error-service and error-timeout (service or transport error), denied, other error-*, other blocked-*, skipped-no-workspace, skipped-on-demand, skipped-budget, needs-selection and planned-runtime-dependent = "Not verified" with the reason, never zero and never "none found". Say that rerun-incompletos.txt, next to the export ZIP, re-runs only the throttled, service/transport-error and partial units. When a reason says a table is not present in this workspace ("not found in this workspace" or "tables not present in this workspace"), the source or connector is not enabled there: report it as a coverage gap with the status already given (Not verified or Partial) and do not recommend re-running or -Full (rerun-incompletos.txt leaves those partials out). State how many Logs queries did not run for lack of a workspace.
- Reconciliation (IdItem and counts match) is not coverage (what the source could read). Show them separately.
- The event window is not in the evidence; ConsultaUTC is the collection time.

2. Plano (one row per IdItem)
- One row per IdItem in Origem_Evidencias, with every source column (including ArquivoOrigem), plus: Front, ALZ area, Zero Trust pillar, MCSB family, Routing, Check, Where to confirm, Official reference, Evidence to return, Decision, Agreed date, Validation evidence (the last three empty).
- Reference model by Fonte (fixed; do not infer from resource names). ALZ area = where it applies and who operates it; Zero Trust pillar = what to protect; MCSB family = only when the correspondence is direct, otherwise leave it empty:
  - RBAC: Identity and access management · Identity · PA.
  - Network: Network topology and connectivity · Network · NS.
  - Defender: Security · Review (depends on the resource) · empty (the MCSB mapping lives in Defender for Cloud).
  - Policy and Exemptions: Governance · Visibility, automation, and orchestration · empty.
  - Configuration: Security · Review (depends on the resource) · empty.
  - Plans: Security · Visibility, automation, and orchestration · empty.
  - Advisor: Management · empty · empty.
  - Guardrails: Governance · Visibility, automation, and orchestration · empty.
  The model explains the signal; it is not a compliance score or maturity level.
- For tracking, use the source columns Status, Responsavel and DataConclusao (Status = "To validate" when empty). Do not create duplicate columns.
- Do not add columns that would be identical in every row (for example parent group or workload with no data in the export).

3. Routing (fixed rules, the same for every subscription; no quantity limit)
- Review first:
  - RBAC with SinalFonte "Assigned role: Owner", "Assigned role: User Access Administrator" or "Assigned role: Role Based Access Control Administrator", at any scope. If there is no Owner, do not write Owner.
  - Network with Criterio containing "management or data port" and an associated NSG.
  - Defender with SinalFonte "Native Defender severity: Critical" or "Native Defender severity: High".
- Review in batch:
  - RBAC with other roles (for example Contributor).
  - Network with a port open to the internet that is not a management or data port; NSG without association (confirm it is still unused).
  - Defender Medium and Low; Policy NonCompliant; Exemptions; Configuration with Leitura "Observado" (tags and security settings, no native signal); Advisor of any impact and any category other than Security; Plans and Guardrails with Leitura "Observado".
- See in Defender: Advisor with Leitura "Ver Defender" (Security category; it may repeat a Defender recommendation).
- Evidence missing to decide: remaining rows with Leitura "Conferir" (includes Plans with pricingTier=Free, Guardrails and Configuration with Leitura "Conferir", such as locks).
- Every row gets exactly one routing. If no rule applies, use Review in batch and state why in "Why open it now".
- Precedence: the specific rules above apply before the Leitura "Conferir" rule; therefore an NSG without association stays in Review in batch.
- Port 443/HTTPS is not a management port. Audit (audit/auditIfNotExists) blocks nothing. Do not infer workload, criticality or environment from resource names.

4. Comece_Aqui (checklist by subscription)
- A table with a filter on Assinatura. One row per Subscription + Front + Routing + group, in this front order: Identity, Network, Defender, Policy, Exemptions, Configuration, Advisor, Defender plans, Guardrails.
- Group Defender by recommendation (the Acao text before ":"), with the native severity and the number of resources. Group RBAC by role and scope (subscription, resource group or resource). Group Network by NSG.
- Within each front, order: Identity by role (Owner, User Access Administrator, Role Based Access Control Administrator, then others) and by scope breadth (subscription, resource group, resource); Defender by severity (Critical, High, Medium, Low), then by number of resources; Advisor by impact (High, Medium, Low); Policy by policy name, then by number of resources; other fronts by name. Never sort signal values alphabetically. The number of resources is a count, not risk.
- Columns: Subscription, Scope, Front, ALZ area, Zero Trust pillar, Routing, Item or group, Evidence in Plano, Native signal, Why open it now, Where to confirm, Official reference, Evidence to return, If confirmed, next step to evaluate, How to find it in Plano.
- Compute each row's text from that row's own evidence (counts, roles, ports, names). Never copy text from another row.
- Where to confirm: the portal path (IAM at the scope; NSG › inbound rules › effective security rules on the NIC or subnet; Defender for Cloud › Recommendations; Policy › Compliance; Advisor › Recommendations).
- Official reference: a named link from ComoCorrigir. If confirmed, next step to evaluate: use the Acao text (for Defender, the remediation guidance after ":") and ComoCorrigir. Write "no guidance in the export" only when both Acao and ComoCorrigir are empty.
- Defender contextual risk is not in the export: write "Confirm at the source".

5. Cobertura
- One row per Origem_Execucao query with id, name, variant, state, Status (Read, No rows observed, Not verified, Partial, Not applicable or Not collected in this run), reason, rows returned and written, sourceTruncated and clippedAfterFetch, plus the completeness comparison from step 1. Totals by Status and by state. Every count of states (errors, partials, missing tables, on-demand, selection) is computed from Origem_Execucao by state and reason (for example, units whose reason contains "not found in this workspace" or "tables not present in this workspace") and equals the numbers shown in Cobertura; never estimate.

6. Reconciliacao
- Exact IdItem check in both directions (source → Plano and Plano → source): empty, duplicated, without destination, outside the source; each row's ArquivoOrigem must exist in the source. Also show evidence by Front in Comece_Aqui × rows in Plano and the completeness from step 1. A reconciled file does not mean a covered environment.
- Comparison with the previous collection (optional): only if the sheets Anterior_Execucao, Anterior_Evidencias and Anterior_Resumo exist (previous collection; Origem_* is the current collection). Do not change Origem_* or Anterior_*. Create the sheet Comparacao:
  1. At the top, check and show: (a) both collections complete (Anterior_Evidencias rows by Fonte = Anterior_Resumo.Linhas, and the same for Origem_*, with the mapping from step 1); (b) the same scope (same Subscription values in both collections); (c) no new coverage gaps: units (name + variant) whose state was ok or empty in Anterior_Execucao and is anything else in Origem_Execucao; list other state changes as information only. Conclusion, exactly one of: "Comparison possible" (if (a), (b) and (c) passed) or "Comparison limited" with the reason (if any fails; then suggest no fix for any item); no other wording.
  2. Compare by exact IdItem in both directions: "Present in both collections", "New in this collection" (only in Origem_Evidencias) and "Not observed in this collection" (only in Anterior_Evidencias). Never write "Fixed".
  3. For "Not observed in this collection": "candidate to confirm the fix at the source" only when (a), (b) and (c) passed; otherwise "Not verified".
  4. Show counts by Fonte and by situation, and list the "New in this collection" and "Not observed in this collection" items with IdItem, Fonte, SinalFonte, Recurso and ArquivoOrigem.

7. Determinism
- Same input, same output: use only the rules above and always sort by Subscription, the fixed Front order, Routing (Review first, See in Defender, Review in batch, Evidence missing to decide) and the orders in step 4; break ties by name.

8. Limits
- Do not send email, create tickets or tasks, or change Azure or any other system.
- Do not change Origem_Execucao, Origem_Evidencias or Origem_Resumo, or the ArquivoOrigem column.
- In chat, in up to 8 lines: completeness by source, how many items per routing, coverage statuses (Read, No rows observed, Not verified, Partial, Not applicable, Not collected in this run), main gaps and what the plan does not prove.
````

### Optional step 4 — compare with the previous collection

Use this step after a new collection (B) to compare it with the previous one (A) by `IdItem`. It needs Windows with desktop Excel and the same authorization, account and location rules as [Step 3](#optional-step-3--verification-plan-with-copilot-in-excel).

1. Export collection B as in [Step 1](#optional-step-1--read-only-export) (same scope and `-Full`) and run `-PrepareExcel -ZipPath <B workbook-export.zip>`.
2. Run the helper. It writes a new `comparacao-<timestamp>.xlsx` next to B: B's three source sheets plus A's as `Anterior_Execucao`, `Anterior_Evidencias` and `Anterior_Resumo`. A and B are not changed; the new file is saved in automatic calculation mode.

```powershell
./scripts/New-ComparisonWorkbook-v1.0.4.ps1 -ExcelA '<A>/workbook-export-origens.xlsx' -ExcelB '<B>/workbook-export-origens.xlsx'
```

3. Save the new file in the location approved by your organization for that data (for example, its OneDrive), open it in Excel with Copilot and paste the same prompt from Step 3.
4. Copilot creates `Comparacao`. It first checks that both collections are complete, have the same scope and no new coverage gaps (conclusion: "Comparison possible" or "Comparison limited"), then classifies each `IdItem` as "Present in both collections", "New in this collection" or "Not observed in this collection", never "Fixed". A "Not observed" item is only a candidate to confirm the fix at the source.

### Next round

After fixes, export again with the same scope and `-Full` and run the same prompt. Compare by `IdItem`. A missing item is "Not observed in this collection". It suggests a fix only when both runs are complete (`Origem_Resumo` equals the evidence), with the same subscriptions and no new coverage gaps; otherwise, confirm at the source. To let Copilot do this comparison, use [Step 4](#optional-step-4--compare-with-the-previous-collection).

## Official documentation

Microsoft documentation used for the statements in this guide (checked on 2026-12-19; services change, so check the current version):

- Method: [Cloud Adoption Framework — Secure overview](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/secure/overview)
- Workbooks: [overview and access control](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-overview) · [limits](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-limits) · [Monitor built-in roles](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/monitor)
- Resource Graph: [overview](https://learn.microsoft.com/en-us/azure/governance/resource-graph/overview) · [throttling guidance](https://learn.microsoft.com/en-us/azure/governance/resource-graph/concepts/guidance-for-throttled-requests) · [query strategy](https://learn.microsoft.com/en-us/azure/governance/resource-graph/choose-query-strategy)
- Azure Monitor Logs: [manage access](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/manage-access) · [service limits](https://learn.microsoft.com/en-us/azure/azure-monitor/fundamentals/service-limits) · [cost and usage](https://learn.microsoft.com/en-us/azure/azure-monitor/fundamentals/cost-usage) · [Logs cost](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/cost-logs)
- Defender for Cloud: [user roles and permissions](https://learn.microsoft.com/en-us/azure/defender-for-cloud/permissions)
- Cost Management: [assign access](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/assign-access-acm-data) · [automation and rate limits](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/manage-automation)
- Deployment: [Deploy to Azure button](https://learn.microsoft.com/en-us/azure/azure-resource-manager/templates/deploy-to-azure-button) · [ARM template limits](https://learn.microsoft.com/en-us/azure/azure-resource-manager/templates/best-practices#template-limits)
- Copilot in Excel: [get started](https://support.microsoft.com/en-us/excel/copilot/get-started-with-copilot-in-excel) · [FAQ](https://support.microsoft.com/en-us/excel/copilot/frequently-asked-questions-about-copilot-in-excel)

## Limits

- **Missing data does not prove missing exposure.** Empty, partial, denied, blocked or skipped results are coverage gaps, not "all clear". Queries against protected Log Analytics tables return no data, without an error, when the caller lacks access.
- **Findings do not certify security or compliance** and do not prove an incident, exploitation, impact or remediation. They are evidence to confirm at the source.
- **Portal grid ≠ full environment.** Each Plan grid shows up to 1,000 rows per source, ordered by reading and native signal (Defender by severity, Advisor by impact; RBAC and Configuration by the export criterion). The Plan summary shows each source's total. For every row, use the exporter with `-Full`. Ordering is not prioritizing.
- Workbooks limit query results to 10,000 results, and Resource Graph queries to 1,000 subscriptions at a time ([workbook limits](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-limits)).
- Some ARM panels read only the first response page. Management-group cost is not queried by default.
- Resource Graph data is eventually consistent and keeps about 14 days of change history; Logs depend on what the selected workspace receives and retains.
- Coverage depends on enabled services, connectors, solutions and your permissions; some panels need tables or roles that may not exist in your environment.
- The Copilot in Excel plan is a draft generated by AI: it can be incomplete or wrong and needs human review and confirmation in official sources.

## Notice, AI use and attributions

**Independent project.** This is a personal project by Fabio Rodrigues Vieira Costa. It does not represent Microsoft or the author's employer, is not official Microsoft software or documentation and has no institutional endorsement. Provided under the repository licenses, without warranty. See the [disclaimer](../../DISCLAIMER.md).

**AI in the authoring.** Microsoft 365 Copilot and GitHub Copilot in Visual Studio Code assisted with the workbook queries, PowerShell exporter, and documentation. The maintainer reviewed the work. Testing for this version included the exporter's offline self-test in both languages, read-only exports in a lab and in other authorized environments, offline Excel validation, Copilot in Excel runs on a full lab export (including the comparison between two collections) and the deployment of both ARM templates in a test resource group; it was not an end-to-end validation of every panel in both languages.

**AI when you run it.** The Azure Monitor workbook runs predefined queries and does not run generative AI. Copilot in Excel is a separate, optional step that you run on your own export and that produces a draft verification plan; it needs human review and confirmation at the official sources before anyone relies on it.

**Images.** The screenshots in `media/` are real portal captures from a lab, with identifiers hidden. Any AI-generated image about this project is an illustration, not a capture of the product, and is labeled as such.

**Data protection.** Exports, Excel files and screenshots can contain resource names, IDs, identities and configuration. Keep them private and follow your organization's classification, sharing and retention rules. Use placeholders such as `<tenant-id>` in examples; never share credentials, real reports, environment identifiers or unsanitized screenshots in issues, chats or public repositories. Process environment data with AI only with authorization and through organizational accounts and services approved for that data.

References (not a compliance claim): [Microsoft Responsible AI Standard v2](https://download.microsoft.com/download/40ddfca2-a33a-4d51-9ea9-d3c4137e988e/Microsoft-Responsible-AI-Standard-v2-General-Requirements-3.pdf) · [Responsible use of GitHub Copilot features](https://docs.github.com/copilot/responsible-use) · [Copilot in Excel FAQ](https://support.microsoft.com/en-us/excel/copilot/frequently-asked-questions-about-copilot-in-excel)

**Third-party notice.** The workbook includes this notice under **Overview → References → Legal notice (Microsoft sample script)**:

> **Important – sample script disclaimer (Microsoft):** This sample script is not supported under any Microsoft standard support program or service. The sample script is provided AS IS without warranty of any kind. Microsoft further disclaims all implied warranties including, without limitation, any implied warranties of merchantability or of fitness for a particular purpose. The entire risk arising out of the use or performance of the sample scripts and documentation remains with you. In no event shall Microsoft, its authors, or anyone else involved in the creation, production, or delivery of the scripts be liable for any damages whatsoever (including, without limitation, damages for loss of business profits, business interruption, loss of business information, or other pecuniary loss) arising out of the use of or inability to use the sample scripts or documentation, even if Microsoft has been advised of the possibility of such damages. ([source](https://github.com/MicrosoftDocs/SupportArticles-docs/blob/main/support/includes/script-disclaimer.md))

Microsoft product and service names are trademarks of their owners. Validate results in your own environment before relying on them.
