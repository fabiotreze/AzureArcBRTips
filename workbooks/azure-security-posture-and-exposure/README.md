# Azure — Security Posture and Exposure (v1.0.2)

Read-only Azure Monitor workbook for reviewing security posture and exposure across selected subscriptions and, optionally, one Log Analytics workspace. An optional PowerShell exporter collects the same data locally and can prepare a text-only Excel file. Portuguese: [README.pt-BR.md](README.pt-BR.md).

**The workbook does NOT replace:** Microsoft Defender XDR · Microsoft Defender for Endpoint · Microsoft Defender for Identity · Microsoft Sentinel · Microsoft Entra admin center · Azure DevOps · GitHub Advanced Security · incident response tools · monitoring of on-premises Active Directory and AD CS · posture tools for other clouds (AWS Security Hub, Oracle Cloud Guard).

**The workbook is:** a data consolidator · support for prioritizing analysis · a verification checklist · the basis of a continuous improvement program. **It is not:** a recommendation or a formal assessment (see [How to interpret the results](#how-to-interpret-the-results)).

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Fazure-security-posture-and-exposure-v1.0.2-en-us-azuredeploy.json)

> This button opens the Azure portal. Deployment is optional. Confirming it creates or updates the workbook resource and requires write access. Workbook queries are read-only, and [manual setup](#use-the-template-in-the-azure-portal) remains available.

## Package

| File | Purpose |
|---|---|
| [`azure-security-posture-and-exposure-workbook-v1.0.2-compact-en-us.json`](../azure-security-posture-and-exposure-workbook-v1.0.2-compact-en-us.json) | Workbook template, English (US) |
| [`azure-security-posture-and-exposure-workbook-v1.0.2-compact-pt-br.json`](../azure-security-posture-and-exposure-workbook-v1.0.2-compact-pt-br.json) | Workbook template, Portuguese (Brazil); same queries, panels and scope |
| [`azure-security-posture-and-exposure-v1.0.2-en-us-azuredeploy.json`](../../templates/azure-security-posture-and-exposure-v1.0.2-en-us-azuredeploy.json) | ARM template used by the **Deploy to Azure** button (embeds the EN-US JSON unchanged) |
| [`Export-AzureWorkbookData-v1.0.2.ps1`](../../scripts/Export-AzureWorkbookData-v1.0.2.ps1) | Optional read-only exporter and offline Excel preparation |
| `README.md`, `README.pt-BR.md`, `CHANGELOG.md` | This guide and the version history |

## What the workbook shows

- **Top controls:** Management group → Subscriptions → Period → Workspace (Logs).
- **Two independent scopes:** inventory and posture (Azure Resource Graph) use the selected subscriptions; Logs use only the selected workspace and Period and do not inherit the subscription filter. The workspace can live in another subscription.
- **Tabs:** Overview, Governance, Telemetry, Identity, Network, Data and secrets, Workloads, AI, DevSecOps, SecOps and, last, **Plan**.
- **Guidance** is the only global toggle (Off by default). It shows or hides explanatory text and does not change data.
- **Tabs and sections** use the portal tab style. With Guidance Off, each tab shows one sentence; with On, the positioning, the questions table and each panel's notes appear. The workbook follows the portal theme; for the dark theme, use **Portal settings → Appearance → Dark**.
- **Plan** offers nine evidence sources: Configuration, Network, Defender, Plans, RBAC, Policy, Exemptions, Advisor and Guardrails.
- Each source's native signal is shown unchanged: Defender severity, Advisor impact, Policy compliance state and effect. The workbook creates no priority scale and does not equate signals from different sources.

| Question | Where to answer it |
|---|---|
| Which posture and exposure signals are visible in this scope? | Overview, Network, Data and secrets, Workloads, AI |
| Can we investigate? | Telemetry (coverage, retention and data quality) |
| Who is responsible? | Identity, Defender for Cloud governance and Governance |
| What should we analyze first? | Plan: findings by source with each source's native signal; analysis order is the team's decision |

## Lab screens

Real portal captures from a lab environment, with identifiers hidden.

![Overview, Indicators section: 200 of 204 resources without an owner tag, 10 of 10 assessed-service resources without a private endpoint, and 4 of 4 workspaces with retention below 90 days.](media/asp-indicators-en-us.png)

![Plan, Defender source: evidence rows with the native signal "Native Defender severity: High" highlighted in red; item IDs are hidden.](media/asp-plan-defender-en-us.png)

## Use the template in the Azure portal

1. Azure portal → **Monitor** → **Workbooks** → **New**.
2. Open the **Advanced Editor** (`</>`), keep **Gallery Template**, replace the content with one of the JSON files and select **Apply**.
3. Choose management group, subscriptions, period and, if needed, the workspace.
4. To keep the use read-only, close the workbook without saving. Saving creates a workbook resource in Azure (a write operation) and is not required.

Required access: read permission on the subscriptions (Resource Graph) and on the workspace (Logs). Some panels depend on tables, solutions or roles that may not exist in your environment.

## How to interpret the results

- **Configuration is not reachability or traffic.** An NSG rule or a role assignment shows what is configured; confirming effective reach, use and need is part of the verification.
- **Each source has its own signal.** Defender severity, Advisor impact and Policy state/effect are not the same scale. Advisor impact is not severity. Do not add up or equate scores from different sources.
- **Missing data does not prove missing risk.** Empty, partial, denied, blocked or skipped results are coverage gaps, not "all clear".
- **Current snapshot.** Inventory reflects the time of the query, not a historical series.
- **Portal grid ≠ full environment.** Each Plan grid shows up to 1,000 rows per source, ordered by reading and native signal (Defender by severity, Advisor by impact; RBAC and Configuration by the export criterion). The Plan summary shows each source's total. For every row, use the exporter with `-Full`. Ordering is not prioritizing.
- Some ARM panels read only the first response page. Management-group cost is not queried by default.

## Optional: PowerShell exporter

Requirements: PowerShell 7.2+, the `Az.Accounts` module and a session already signed in to the intended tenant. The script does not sign in, prompt or change context. Authorization must be at **subscription** scope; resource-group-only read access is not supported. Only read requests are sent.

Run the commands below from the repository root (the folder that contains `scripts/` and `workbooks/`). The script finds the templates in `workbooks/` automatically. If you download the files standalone, keep the script and both JSON files together in one folder; the script checks its own folder first. `-TemplatePath` still accepts an explicit file. `-Execute` accepts only these two templates, checked by SHA-256 (renamed copies are recognized).

```powershell
Connect-AzAccount -Tenant '<tenant-id>'

# Offline self-test (mock transport, no Azure calls)
./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -SelfTest -Language en-us

# Offline plan: inventory and predicted states, no Azure calls
./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -Language en-us -SubscriptionId '<subscription-id>' -WorkspaceResourceId '<workspace-resource-id>'

# Complete read-only export to one private ZIP
./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -Execute -Full -Zip -IncludeOnDemand -Language en-us `
  -TenantId '<tenant-id>' -ManagementGroupId '<management-group-id>' `
  -SubscriptionId '<subscription-id-1>','<subscription-id-2>' `
  -WorkspaceResourceId '<workspace-resource-id>' -Period 7d `
  -OutputDirectory '<new-private-folder>'
```

Scope, volume and limits:

- `-TenantId` must match the current context; subscriptions (1–50) must belong to it and sit under `-ManagementGroupId`. The management group never widens the subscription list.
- `-WorkspaceResourceId` is one full resource ID per run; without it, Logs panels are skipped.
- **`-Full` returns the complete output.** It removes the exporter's own caps (rows, pages and metrics) and the workbook grid display cap: the final `| take 1000` of Resource Graph and Logs queries is not sent, and Resource Graph returns every row through paging (`$skipToken`). Each entry's notes in `manifest.json` record the removal. Other row operators (for example `top N by` in charts and tiles) keep their original meaning. Not combinable with `-MaxRows`/`-SampleRows`.
- **Service limits still apply.** Resource Graph returns up to 1,000 rows per page (the exporter pages to the end). Logs have no paging in this API: the result goes up to the service limit (500,000 rows or the maximum response size); if reached, the entry is `partial`.
- **429 handling.** Subscriptions go together in the same Resource Graph query (not one query per subscription). The exporter honors the Resource Graph quota headers (`x-ms-user-quota-remaining` and `x-ms-user-quota-resets-after`) and retries HTTP 429/503 up to 5 times, honoring `Retry-After` (up to 60 seconds per wait). If the error persists, the entry is `error-throttled` or `partial`, never empty.
- Defaults: `-MaxRows 1000`, `-MaxRequests 1500` (5000 with `-Full`), `-TimeoutSec 120`, `-SampleRows 0`, `-SelectionVariants 0`. If the request budget runs out, the remaining entries are `skipped-budget`.
- Panels that need a selection stay blocked unless you pass `-Override` or `-SelectionVariants`. `-IncludeOnDemand` also runs on-demand panels. Management-group cost runs only with `-AllowManagementGroupScope`.
- Output stays local; UNC, OneDrive and Cloud Shell clouddrive paths are refused (Cloud Shell needs `-AcknowledgeCloudShellStorage`). Check `status.json`, `manifest.json` and `summary.csv`: states such as `empty`, `partial`, `denied`, `blocked-*` and `skipped-*` are reported separately.
- To compare with the portal, use the same language, subscriptions, workspace, period and selections. With `-Full`, the export has more rows than the portal grid.

## Optional: prepare Excel offline

Runs without Azure sign-in or network and only reads the ZIP. Validate first on any OS; creating the `.xlsx` requires Windows with desktop Excel.

```powershell
./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -PrepareExcel -ValidateOnly -ZipPath '<new-private-folder>/workbook-export.zip'
./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -PrepareExcel -ZipPath '<new-private-folder>/workbook-export.zip'
```

The result, `workbook-export-origens.xlsx` next to the ZIP (or `-ExcelPath`), has three text-only sheets:

- `Origem_Execucao`: every `summary.csv` row;
- `Origem_Evidencias`: every row of the nine Plan sources, with `ArquivoOrigem`;
- `Origem_Resumo`: each Plan source's total rows in the environment, to check that the evidence is complete.

Existing files are never overwritten. ZIPs from exporters 1.0.0 and 1.0.1 are still accepted. In 1.0.0 runs, Defender, Advisor, Policy and Configuration may have stopped at 1,000 rows; `Origem_Resumo` shows the gap.

## Optional workflow: verification plan with Copilot

Open `workbook-export-origens.xlsx` in Excel with Copilot (or attach it to Microsoft 365 Copilot) and use the prompt below. No manual import is needed: everything comes from the three source sheets. Review the result before sharing it. If Copilot does not finish (for example, it stays in "Thinking" without creating the sheets), stop it, open a new chat and send the prompt in two messages: first up to step 3, adding "Do only steps 1 to 3 now"; then "Now do steps 4 to 8 with the same rules".

````text
Goal: create, in this same file, the sheets Comece_Aqui, Plano, Cobertura and Reconciliacao from Origem_Execucao, Origem_Evidencias and Origem_Resumo (a read-only export of the "Azure — Security Posture and Exposure" workbook). Do not change the source sheets. Use only the data in this file. Write in English and keep source values untranslated (for example "Assigned role: Owner", "Native Defender severity: High"). Leitura holds the export keys "Observado" (observed), "Conferir" (review) and "Ver Defender" (see Defender); show them with that English meaning. Keep the sheet names above so the plan matches the Portuguese guide.

The result is a verification checklist, not an assessment: it does not prove an incident, exploitation, impact, compliance or remediation. Do not create a score, a common scale, waves, deadlines or priority across sources. Each source keeps its own native signal: Defender severity, Advisor impact (not severity), Policy state and effect.

1. Completeness (do first and show it at the top of Comece_Aqui)
- Count Origem_Evidencias rows by Fonte and compare with Origem_Resumo.Linhas. Mapping: Configuration=Configuração, Network=Rede, Defender=Defender, Plans=Planos, RBAC=RBAC, Policy=Policy, Exemptions=Isenções, Advisor=Advisor, Guardrails=Guardrails.
- If a source has fewer evidence rows than its total, write "Sample: X of Y rows" for that source and do not use it to say what matters most in the environment; say a new export with -Full (exporter 1.0.1 or later) is needed. If Origem_Resumo is empty, write "Completeness cannot be verified".
- In Origem_Execucao, count by state. "empty" means success with zero rows and does not prove absence; partial, denied, error-*, blocked-*, skipped-* and needs-selection are coverage gaps. State how many Logs queries did not run for lack of a workspace.
- The event window is not in the evidence; ConsultaUTC is the collection time.

2. Plano (one row per IdItem)
- One row per IdItem in Origem_Evidencias, with every source column, plus: Front, Routing, Check, Where to confirm, Official reference, Evidence to return, Decision, Agreed date, Validation evidence (the last three empty).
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
- Columns: Subscription, Scope, Front, Routing, Item or group, Evidence in Plano, Native signal, Why open it now, Where to confirm, Official reference, Evidence to return, If confirmed, next step to evaluate, How to find it in Plano.
- Compute each row's text from that row's own evidence (counts, roles, ports, names). Never copy text from another row.
- Where to confirm: the portal path (IAM at the scope; NSG › inbound rules › effective security rules on the NIC or subnet; Defender for Cloud › Recommendations; Policy › Compliance; Advisor › Recommendations).
- Official reference: a named link from ComoCorrigir. If confirmed, next step to evaluate: use the Acao text (for Defender, the remediation guidance after ":") and ComoCorrigir. Write "no guidance in the export" only when both Acao and ComoCorrigir are empty.
- Defender contextual risk is not in the export: write "Confirm at the source".

5. Cobertura
- One row per Origem_Execucao query with state, reason, rows returned and written, sourceTruncated and clippedAfterFetch, plus the completeness comparison from step 1. Totals by state.

6. Reconciliacao
- Exact IdItem check in both directions (source → Plano and Plano → source): empty, duplicated, without destination, outside the source. Also show evidence by Front in Comece_Aqui × rows in Plano and the completeness from step 1. A reconciled file does not mean a covered environment.

7. Determinism
- Same input, same output: use only the rules above and always sort by Subscription, the fixed Front order, Routing (Review first, See in Defender, Review in batch, Evidence missing to decide) and the orders in step 4; break ties by name.

8. Limits
- Do not send email, create tickets or tasks, or change Azure or any other system.
- In chat, in up to 8 lines: completeness by source, how many items per routing, main gaps and what the plan does not prove.
````

**Next round:** after fixes, export again with the same scope and `-Full` and run the same prompt. Compare by `IdItem`. A missing item indicates a fix only when both runs are complete (`Origem_Resumo` equals the evidence), with the same subscriptions and no new coverage gaps; otherwise, confirm at the source.

## AI use and human review

Microsoft 365 Copilot and GitHub Copilot in Visual Studio Code assisted with the workbook queries, PowerShell exporter, and documentation. The maintainer reviewed the work. Testing included selected panels in a lab and the exporter's offline self-test; it was not an end-to-end validation of both language versions.

The Azure Monitor workbook uses predefined queries and does not run generative AI. Copilot in Excel is a separate, optional step that produces a draft verification plan. Check it against the source before relying on it. AI-generated promotional illustrations are not product screenshots. This is a personal project with no official support or endorsement.

References (not a compliance claim): [Microsoft Responsible AI Standard v2](https://download.microsoft.com/download/40ddfca2-a33a-4d51-9ea9-d3c4137e988e/Microsoft-Responsible-AI-Standard-v2-General-Requirements-3.pdf) · [Responsible use of GitHub Copilot features](https://docs.github.com/copilot/responsible-use) · [Copilot in Excel FAQ](https://support.microsoft.com/en-au/excel/copilot/frequently-asked-questions-about-copilot-in-excel)

## Disclaimer

The workbook includes this notice under **Overview → References → Legal notice**:

> **Important – sample script disclaimer (Microsoft):** This sample script is not supported under any Microsoft standard support program or service. The sample script is provided AS IS without warranty of any kind. Microsoft further disclaims all implied warranties including, without limitation, any implied warranties of merchantability or of fitness for a particular purpose. The entire risk arising out of the use or performance of the sample scripts and documentation remains with you. In no event shall Microsoft, its authors, or anyone else involved in the creation, production, or delivery of the scripts be liable for any damages whatsoever (including, without limitation, damages for loss of business profits, business interruption, loss of business information, or other pecuniary loss) arising out of the use of or inability to use the sample scripts or documentation, even if Microsoft has been advised of the possibility of such damages. ([source](https://github.com/MicrosoftDocs/SupportArticles-docs/blob/main/support/includes/script-disclaimer.md))

Validate results in your own environment before relying on them.
