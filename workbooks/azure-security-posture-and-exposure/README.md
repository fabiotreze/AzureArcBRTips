# Azure — Security Posture and Exposure

> **Personal, independent project.** This workbook is not an official Microsoft product or documentation and has no institutional endorsement. See the [disclaimer](../../DISCLAIMER.md) and the [security policy](../../SECURITY.md).
>
> **AI assistance and human review.** AI tools assisted the authoring. The workbook runs predefined queries without generative AI. The optional Copilot in Excel step is a separate use of AI, on your own export, and produces a draft that requires human review and confirmation at official sources (see [Notice, AI use and attributions](#notice-ai-use-and-attributions)). Keep environment data, exports and diagnostics private.
>
> **Scope:** findings are evidence to check at the source; no data does not prove no exposure, and the results do not certify security or compliance.

**Current version: 1.0.6** · **Languages:** English / Português · **Mode:** read-only queries of the evaluated resources. Deploying or saving creates or updates a workbook resource; queries consume Resource Graph, Log Analytics and Cost Management quotas, and exported files can contain sensitive data ([permissions](#requirements-and-permissions)).

[English](README.md) · [Português](README.pt-BR.md) · [Changelog](CHANGELOG.md) · [Workbook JSON](../azure-security-posture-and-exposure-workbook-v1.0.6-compact-en-us.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Fazure-security-posture-and-exposure-v1.0.6-en-us-azuredeploy.json)

Azure Monitor workbook that gathers, with predefined read-only queries, the posture and exposure signals of the selected subscriptions and, optionally, one Log Analytics workspace. **Method:** own operational flow, inspired by Microsoft guidance (not official steps): collect available evidence → review source coverage, limits and recommendations → route to the owners for analysis and decision → reassess when appropriate (no automatic comparison). The [Cloud Adoption Framework Secure methodology](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/secure/overview) recommends recurring assessment, prioritized remediation and evidence-based reporting; the workbook, the exporter and Copilot do not fully implement CAF, Zero Trust or the Microsoft cloud security benchmark, do not compute risk and do not certify compliance.

## Package

| File | Purpose |
|---|---|
| [`azure-security-posture-and-exposure-workbook-v1.0.6-compact-en-us.json`](../azure-security-posture-and-exposure-workbook-v1.0.6-compact-en-us.json) | Workbook EN-US |
| [`azure-security-posture-and-exposure-workbook-v1.0.6-compact-pt-br.json`](../azure-security-posture-and-exposure-workbook-v1.0.6-compact-pt-br.json) | Workbook PT-BR (same queries) |
| [`azure-security-posture-and-exposure-v1.0.6-en-us-azuredeploy.json`](../../templates/azure-security-posture-and-exposure-v1.0.6-en-us-azuredeploy.json) | ARM template for the EN-US button |
| [`azure-security-posture-and-exposure-v1.0.6-pt-br-azuredeploy.json`](../../templates/azure-security-posture-and-exposure-v1.0.6-pt-br-azuredeploy.json) | ARM template for the PT-BR button |
| [`Export-AzureWorkbookData-v1.0.6.ps1`](../../scripts/Export-AzureWorkbookData-v1.0.6.ps1) | Read-only exporter and Excel preparation |

History: [changelog](CHANGELOG.md).

## What the workbook answers

| Question | Where to answer it |
|---|---|
| Which posture and exposure signals are visible? | Overview, Network, Data and secrets, Workloads, AI |
| Can we investigate? | Telemetry (coverage, retention and data quality) |
| Who is responsible? | Identity, Governance |
| What evidence does each source bring? | Plan: nine sources, each with its native signal; priority and decisions belong to the owners |

- **Two scopes:** inventory and posture (Azure Resource Graph) use the selected subscriptions; Logs use only the workspace and Period.
- **Reference model:** [CAF landing zones](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-areas) (who operates it), [Zero Trust](https://learn.microsoft.com/en-us/security/zero-trust/implement-overview) (what to protect) and [Microsoft cloud security benchmark](https://learn.microsoft.com/en-us/security/benchmark/azure/overview-mcsb-v1) (which control, GA-version families only; never a compliance score).
- **It does not replace** Microsoft Defender XDR, Microsoft Sentinel, the Microsoft Entra admin center or incident response tools.

## Quick path

1. **Import or deploy:** **Monitor** → **Workbooks** → **New** → **Advanced Editor** (`</>`), keep **Gallery Template**, paste the JSON → **Apply**. Closing without saving keeps the use read-only; the **Deploy to Azure** button creates a saved resource.
2. **Choose the scope:** Management group → Subscriptions → Period → Workspace.
3. **Read the Overview:** Scenario A/B/C and **Visibility map → What do you want to check?**
4. **Follow a tab, then the Plan**, with [Interpretation](#interpretation). Turn **Guidance** On to see the panel notes.
5. **Confirm at the source** before changing anything: IAM; NSG › effective security rules; Defender for Cloud, Policy or Advisor.

## Requirements and permissions

| Use | Minimum needed | Source |
|---|---|---|
| Inventory and posture | **Reader** on the subscriptions | [Resource Graph](https://learn.microsoft.com/en-us/azure/governance/resource-graph/overview#permissions-in-azure-resource-graph) |
| Defender for Cloud | **Reader** or **Security Reader** | [Roles](https://learn.microsoft.com/en-us/azure/defender-for-cloud/permissions) |
| Logs | **Log Analytics Reader**; protected tables need an explicit grant | [Access](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/manage-access) |
| Cost | **Cost Management Reader**; for EA, *AO view charges* enabled | [Cost Management](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/assign-access-acm-data) |
| Open a saved workbook | **Workbook Reader** | [Workbooks](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-overview#access-control) |
| Save / deploy | **Workbook Contributor** or **Monitoring Contributor** / **Monitoring Contributor** (includes `Microsoft.Resources/deployments`) on the resource group | [Button](https://learn.microsoft.com/en-us/azure/azure-resource-manager/templates/deploy-to-azure-button#prerequisites) |
| Exporter | `pwsh` (minimum version in the script's `#Requires`), `Az.Accounts`; roles at subscription scope (resource-group-only access is not supported) | — |
| Excel | Windows with desktop Excel; no sign-in or network | — |
| Copilot in Excel | License, authorization and an approved organizational account | [FAQ](https://support.microsoft.com/en-us/excel/copilot/frequently-asked-questions-about-copilot-in-excel) |

Missing permission shows up as empty, denied or partial, not as "no findings". Queries read the evaluated resources. Saving or deploying creates or updates a workbook resource; the other steps read Azure or write new local files. Queries consume Resource Graph, Log Analytics and Cost Management quotas shared with the portal, and exported files can contain sensitive data. Queries against Basic/Auxiliary logs and long-term retention, and reading metrics through the REST API, are billed ([cost and usage](https://learn.microsoft.com/en-us/azure/azure-monitor/fundamentals/cost-usage)).

<a name="how-to-interpret-the-results"></a>

## Interpretation

- **Missing data does not prove missing exposure.** Empty, denied, blocked or partial is a coverage gap. A table missing from the workspace = connector or solution not enabled: a coverage gap, not a zero.
- **Each source has its own signal** (Defender severity, Advisor impact, Policy state/effect); do not add up or equate them. Configuration is not effective reach.
- **States:** *Read* · *No rows observed* (not proof of absence) · *Not verified* (no workspace, denied, failed or throttled) · *Partial* · *Not applicable* (no possible selection) · *Not collected in this run* (outside the `-Include`/`-Kind` filter). None of them is zero.
- **Scenario A/B/C:** A = Defender CSPM and Defender for Servers; B = some paid plan, but not both; C = no paid plan, Foundational CSPM only ([CSPM plans](https://learn.microsoft.com/en-us/azure/defender-for-cloud/concept-cloud-security-posture-management)). It describes the availability of Defender data; it is not a grade.
- **Current snapshot:** Resource Graph is eventually consistent and keeps about 14 days of changes and backup jobs. Without `AzureActivity`, workspace panels show **Not verified**.
- **Panels:** zero backup jobs is not "no backups"; Microsoft Graph requests do not prove a completed download; an empty Service Health list does not rule out emerging issues.
- **Ideal** = initial reference for review; confirm in the Microsoft Learn documentation before deciding.

![Overview, Key indicators (lab, earlier version).](media/asp-indicators-en-us.png)

![Plan, Defender source, with the native signal highlighted (lab, IDs blurred).](media/asp-plan-defender-en-us.png)

## Optional steps (local files)

**export → prepare Excel → summary in Copilot.** One collection per run: `manifest.json` records the scope, the date and time (UTC) and the state of each query; the project does not compare collections. Run from the repository root; the script does not sign in. The exporter checks the SHA-256 of the workbook JSON bytes as stored on disk: use a clone made with the repository's `.gitattributes` (LF line endings) or files downloaded from GitHub; an older clone converted to CRLF fails that check.

### 0. Session and IDs

```powershell
Connect-AzAccount -Tenant '<tenant-id>'
(Get-AzContext).Tenant.Id                                     # tenant ID
Get-AzManagementGroup | Select-Object Name, DisplayName       # group ID = Name (root = tenant ID)
Get-AzSubscription -TenantId '<tenant-id>' | Select-Object Name, Id, State
# Workspace ID across the tenant (module Az.ResourceGraph)
Search-AzGraph -UseTenantScope -Query "resources | where type =~ 'microsoft.operationalinsights/workspaces' and name =~ '<workspace-name>' | project id"
# Alternative without Az.ResourceGraph: current subscription only
Get-AzResource -ResourceType 'Microsoft.OperationalInsights/workspaces' -Name '<workspace-name>' | Select-Object ResourceId
```

### 1. Export (read-only)

**What it does:** an offline self-test and one collection with `-Full` (no exporter caps), read requests only. Close the workbook in the portal during the collection.

```powershell
./scripts/Export-AzureWorkbookData-v1.0.6.ps1 -SelfTest -Language en-us

./scripts/Export-AzureWorkbookData-v1.0.6.ps1 -Execute -Full -Zip -IncludeOnDemand -Language en-us `
  -TenantId '<tenant-id>' -ManagementGroupId '<management-group-id>' `
  -SubscriptionId '<subscription-id-1>','<subscription-id-2>' `
  -WorkspaceResourceId '<workspace-resource-id>' -Period 7d `
  -OutputDirectory '<new-private-folder>'
```

**Maximum coverage:** add `-SelectionVariants 5` (panels that depend on a selection).

**What you get:** `workbook-export.zip` (`summary.csv`, `manifest.json`, `status.json`, `data/*.json`) and `rerun-incompletos.txt` in `<new-private-folder>`.

**Check:** `SelfTest: 147 passed, 0 failed.` (repeat with `-Language pt-br`); the collection prints `Final ZIP (private): …`. If any unit is `error-throttled`, `error-service`, `error-timeout` or `partial`, run the command in `rerun-incompletos.txt` (separate `-rerun-` folder) and keep the first ZIP.

### 2. Prepare Excel (offline)

**What it does:** validates the ZIP (any OS) and writes a text-only Excel file (Windows with desktop Excel).

```powershell
./scripts/Export-AzureWorkbookData-v1.0.6.ps1 -PrepareExcel -ValidateOnly -ZipPath '<new-private-folder>/workbook-export.zip'
./scripts/Export-AzureWorkbookData-v1.0.6.ps1 -PrepareExcel -ZipPath '<new-private-folder>/workbook-export.zip'
```

**What you get:** `workbook-export-origens.xlsx` next to the ZIP, with `Origem_Execucao` (`summary.csv` rows), `Origem_Evidencias` (the nine Plan sources) and `Origem_Resumo` (total per source).

**Check:** `Validation passed (-ValidateOnly). No workbook was created.`; then `ZIP unchanged, SHA-256 …`.

### 3. Evidence summary with Copilot in Excel

**What it does:** Copilot creates `Resumo_Coleta`, `Evidencias_Fonte`, `Lacunas` and `Questoes` without changing `Origem_*`: it summarizes only the evidence in the workbook, by source, with native states and severities as exported and the origin of each statement. It assigns no priority, risk or score. It sends the data to an AI service: only with authorization and an approved organizational account and location. Open `workbook-export-origens.xlsx` in Excel and paste:

<details>
<summary>Prompt to paste into Copilot in Excel</summary>

````text
Act as an assistant for analyzing Azure posture evidence. Use only this workbook, produced by the read-only exporter of the "Azure — Security Posture and Exposure" workbook (one collection). The goal is to organize the evidence for human review, not to perform a security assessment, compute risk or certify compliance. The result is a draft and can vary between runs.

WHERE THE DATA IS (do not change these sheets; the workbook must be in automatic calculation)
- Origem_Execucao: one row per query (id, name, kind, variant, state, rowsReturned, sourceTruncated, clippedAfterFetch, httpStatus, reason, title).
- Origem_Evidencias: one row per evidence item of the nine sources (Fonte, IdItem, Leitura, SinalFonte, Criterio, Recurso, Subscription, ResourceGroup, Evidencia, ComoCorrigir, ConsultaUTC = query date and time in UTC, ArquivoOrigem). Leitura (Observado = observed / Conferir = review) says whether the source returned the criterion or evidence is missing; it is not a severity.
- Origem_Resumo: rows per Fonte (Fonte, Linhas, Detalhe). Names: Configuration=Configuração, Network=Rede, Plans=Planos, Exemptions=Isenções; the others are the same.
The approved scope, the workspace and the run time are in the ZIP's manifest.json, not in this workbook: write "not provided in this workbook".

STATE OF EACH QUERY (state column of Origem_Execucao; use the exact values)
- ok = read; empty = no records (it does not mean "compliant" or "secure").
- denied = insufficient permission (HTTP 401/403 in reason).
- reason with "not found in this workspace" or "tables not present in this workspace" = table not present in the workspace (coverage gap), whatever the state.
- partial = partial collection; other error-* = query error.
- blocked-*, skipped-*, needs-selection and not-applicable-* = not collected in this run (cite reason).

RULES
1. Do not invent data. Without the information, write "not provided" or "not collected".
2. Identify, when the data allows: date and time (lowest and highest ConsultaUTC); subscriptions as they appear in Subscription, without completing names; sources and evidence types; failures, insufficient permissions, partial queries and other limitations.
3. Separate by Fonte (exact value of the Fonte column). Defender for Cloud recommendations, Azure Policy states, role assignments (RBAC) and network rules do not have the same meaning: do not mix them. Security alerts are not part of this workbook: write "not collected in this workbook".
4. For each item: IdItem, Recurso, Fonte, SinalFonte and Criterio as exported, ConsultaUTC, reference (sheet + IdItem) and the information missing for human analysis.
5. Do not create priority, risk scores, rankings or review-order categories; do not write "secure" or "low risk". Reproduce native severity and state citing the source, without reinterpreting them. Defender attack paths and risk level (riskLevel) require the Defender CSPM plan and are not in this workbook: write "not available in this collection", without inferring.
6. A single port, permission, recommendation or setting does not prove exploitable exposure, an incident, critical risk or non-compliance.
7. Missing data is not a satisfactory result: an empty result does not mean the environment is secure.
8. Do not compare with earlier collections or say that anything was fixed, resolved or appeared.
9. Every count uses formulas (COUNTIF/COUNTIFS) that point to Origem_Evidencias or Origem_Execucao, saying what was counted; do not type numbers or mix record types.
10. Suggested checks are actions proposed for human evaluation, not mandatory fixes or confirmed results. Do not change Azure or any other system.
11. Priority and remediation are decisions of the owners (business criticality, exposure, context, compensating controls), information this workbook does not contain.

FORMAT (one sheet per section; if a section lacks information, say so in that sheet)
A. Resumo_Coleta: scope, date and time, sources and limitations, with the count of queries per state (formulas).
B. Evidencias_Fonte: evidence by Fonte, with the columns of rule 4.
C. Lacunas: insufficient permission, table not present, not collected, partial and error, with name and reason.
D. Questoes: questions for the owners to investigate, with no deadline and no priority.
E. Disclaimer, at the top of Resumo_Coleta: "This analysis does not replace a security assessment, a contextual risk analysis or a formal compliance assessment. It is a draft for human review; check the numbers in the formulas."
````

</details>

**What you get:** a **draft** for human review. Priority and remediation are decisions of the owners (business criticality, exposure, context, compensating controls), data the project does not have.

**Check:** the counts in `Resumo_Coleta` are formulas that point to `Origem_*`; check them before use. The answer can vary between runs. If Copilot does not finish, open a new chat and ask for one section at a time (A to E).

### Parameters and options

| Parameter | Use |
|---|---|
| `-Language` | `en-us` or `pt-br`, the language of the workbook. |
| `-SubscriptionId` | 1–50 subscriptions of the current tenant, under `-ManagementGroupId` (which never widens the list). |
| `-WorkspaceResourceId`, `-Period` | One full ID per run (without it, Logs are skipped); default period `7d`. |
| `-OutputDirectory` | A new local folder; UNC, OneDrive and clouddrive paths are refused (Cloud Shell: `-AcknowledgeCloudShellStorage`). |
| without `-Execute` | Offline plan (`plan.json`, `inventory.csv`). |
| `-Full` | No exporter caps and no `\| take 1000`; not combinable with `-MaxRows`/`-SampleRows`. |
| `-Zip`, `-IncludeOnDemand` | One ZIP; includes on-demand panels. |
| `-SelectionVariants 0–5`, `-Override` | Panels that depend on a selection. |
| `-AllowManagementGroupScope` | Management-group cost. |
| `-Include`, `-Kind` | Filter units; the rest is `skipped-filtered`. |
| `-MaxRequests` | Default `1500` (`5000` with `-Full`); exceeding it gives `skipped-budget`. |
| `-Release`, `-TemplatePath` | Reviewed templates only (SHA-256). |
| `-ExcelPath` | Name of the `.xlsx` (step 2); existing files are never overwritten. |

<details>
<summary>Throttling and volume</summary>

- The portal and the exporter share quotas ([Resource Graph](https://learn.microsoft.com/en-us/azure/governance/resource-graph/concepts/guidance-for-throttled-requests), [Logs](https://learn.microsoft.com/en-us/azure/azure-monitor/fundamentals/service-limits)).
- HTTP 429/503: up to 3 retries after the wait the service asks for; 400/401/403/404 never. Each wait is capped at 120 s and a run at 900 s. If it persists, `error-throttled`, never zero.
- `rerun-incompletos.txt` leaves out `not-applicable-*`, `blocked-scope-widening` and partials caused only by a table missing from the workspace (re-running does not change the result).
- A Resource Graph request with more than 1,000 subscriptions is never sent (`blocked-scope-too-large`).
- Logs go up to 500,000 rows; beyond that, `partial`.
- In the CSV, values starting with `=`, `+`, `-` or `@` get one apostrophe; `data/*.json` keep the raw value.

</details>

## Preview features

Preview features can change or be withdrawn. The workbook is not updated automatically: re-check the status at each review.

| Item | Where the workbook uses it | Source | Checked on |
|---|---|---|---|
| Defender for Cloud Health Reports API (`2023-05-01-preview`) | Workloads → Defender coverage (health reports) | [Health Reports - List](https://learn.microsoft.com/en-us/rest/api/defenderforcloud-composite/health-reports/list?view=rest-defenderforcloud-composite-preview) | 2026-12-20 |
| Security Contacts API (`2023-12-01-preview`) | Governance → Recommendations and benchmark (Defender), security contacts | [Security Contacts - List](https://learn.microsoft.com/en-us/rest/api/defenderforcloud-composite/security-contacts/list?view=rest-defenderforcloud-composite-preview) | 2026-12-20 |
| Diagnostic Settings API (`2021-05-01-preview`) | Telemetry → Key Vault auditing (chosen vault) | [Diagnostic Settings - List](https://learn.microsoft.com/en-us/rest/api/monitor/diagnostic-settings/list?view=rest-monitor-2021-05-01-preview) | 2026-12-20 |
| Microsoft cloud security benchmark v2 (initiative and `AI` family) | Governance → Azure Policy (recommended initiatives) and Recommendations and benchmark (Defender), families | [MCSB v2 (preview)](https://learn.microsoft.com/en-us/security/benchmark/azure/overview) | 2026-12-20 |
| Report an impact (Service Health) | Mentioned in Governance → Lifecycle (action outside the workbook) | [Report an impact](https://learn.microsoft.com/en-us/azure/service-health/report-issue) | 2026-12-20 |
| Defender for Cloud DevOps Security workbook | Mentioned in Overview → References (where to confirm) | [Defender for Cloud workbooks](https://learn.microsoft.com/en-us/azure/defender-for-cloud/custom-dashboards-azure-workbooks) | 2026-12-20 |

In the workbook these items carry “Preview (checked on 2026-12-20)”. The families named in the texts are those of the GA version of the benchmark ([MCSB v1](https://learn.microsoft.com/en-us/security/benchmark/azure/overview-mcsb-v1)).

## Official documentation

- [Workbooks](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-overview) · [limits](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-limits)
- [Resource Graph](https://learn.microsoft.com/en-us/azure/governance/resource-graph/overview) · [query strategy](https://learn.microsoft.com/en-us/azure/governance/resource-graph/choose-query-strategy)
- [Management groups](https://learn.microsoft.com/en-us/azure/governance/management-groups/overview)
- [CAF — Secure](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/secure/overview) · [Defender for Cloud risk prioritization](https://learn.microsoft.com/en-us/azure/defender-for-cloud/risk-prioritization) · [Secure Score](https://learn.microsoft.com/en-us/azure/defender-for-cloud/secure-score-security-controls) · [Azure Policy compliance states](https://learn.microsoft.com/en-us/azure/governance/policy/concepts/compliance-states)

## Limits

- The Plan grid shows up to 1,000 rows per source; use `-Full` for every row. Ordering is not prioritizing.
- Workbooks limit results to 10,000; Resource Graph, to 1,000 subscriptions per query.
- The workbook resource exceeds 1 MB, above the [best practice](https://learn.microsoft.com/en-us/azure/azure-resource-manager/templates/best-practices#template-limits), and templates with the same structure were deployed successfully in a test.
- Some ARM panels read only the first page; management-group cost is not queried by default.
- The Copilot summary is an AI draft: it can vary between runs and can be wrong.

## Notice, AI use and attributions

**Independent project** by Fabio Rodrigues Vieira Costa, without warranty ([disclaimer](../../DISCLAIMER.md)). Microsoft 365 Copilot and GitHub Copilot assisted the authoring; the maintainer reviewed the work. Testing (self-test in both languages, authorized exports, offline Excel, Copilot in Excel and template deployment) did not validate every panel end to end. The screenshots in `media/` are real; any AI-generated image is labeled as an illustration. The workbook includes the [Microsoft sample script notice](https://github.com/MicrosoftDocs/SupportArticles-docs/blob/main/support/includes/script-disclaimer.md) under **Overview → References**.

**Data protection.** Exports, Excel files and screenshots contain names, IDs and identities: keep them private, follow your organization's rules and use placeholders such as `<tenant-id>`; never post credentials or unsanitized screenshots.
