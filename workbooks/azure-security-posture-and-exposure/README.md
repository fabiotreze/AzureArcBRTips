# Azure — Security Posture and Exposure (v1.0.0)

Read-only Azure Monitor workbook for reviewing security posture and exposure across selected subscriptions and, optionally, one Log Analytics workspace. An optional PowerShell exporter collects the same data locally and can prepare a text-only Excel file. Portuguese: [README.pt-BR.md](README.pt-BR.md).

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Fazure-security-posture-and-exposure-v1.0.0-en-us-azuredeploy.json)

> This button opens the Azure portal. Deployment is optional. Confirming it creates or updates the workbook resource and requires write access. Workbook queries are read-only, and [manual setup](#use-the-template-in-the-azure-portal) remains available.

## Package

| File | Purpose |
|---|---|
| [`azure-security-posture-and-exposure-workbook-v1.0.0-compact-en-us.json`](../azure-security-posture-and-exposure-workbook-v1.0.0-compact-en-us.json) | Workbook template, English (US) |
| [`azure-security-posture-and-exposure-workbook-v1.0.0-compact-pt-br.json`](../azure-security-posture-and-exposure-workbook-v1.0.0-compact-pt-br.json) | Workbook template, Portuguese (Brazil); same queries, panels and scope |
| [`Export-AzureWorkbookData-v1.0.0.ps1`](../../scripts/Export-AzureWorkbookData-v1.0.0.ps1) | Optional read-only exporter and offline Excel preparation |
| `README.md`, `README.pt-BR.md` | This guide |

## What the workbook shows

- **Top controls:** Management group → Subscriptions → Period → Workspace (Logs).
- **Two independent scopes:** inventory and posture (Azure Resource Graph) use the selected subscriptions; Logs use only the selected workspace and Period and do not inherit the subscription filter. The workspace can live in another subscription.
- **Tabs:** Overview, Governance, Telemetry, Identity, Network, Data and secrets, Workloads, AI, DevSecOps, SecOps and, last, **Plan**.
- **Guidance** is the only global toggle (Off by default). It shows or hides explanatory text and does not change data.
- **Plan** offers nine evidence sources: Configuration, Network, Defender, Plans, RBAC, Policy, Exemptions, Advisor and Guardrails.
- Each source's native signal is shown unchanged (Defender severity, Advisor impact, Policy compliance state and effect). The workbook adds no priority scale of its own.

## Use the template in the Azure portal

1. Azure portal → **Monitor** → **Workbooks** → **New**.
2. Open the **Advanced Editor** (`</>`), keep **Gallery Template**, replace the content with one of the JSON files and select **Apply**.
3. Choose management group, subscriptions, period and, if needed, the workspace.
4. To keep the use read-only, close the workbook without saving. Saving creates a workbook resource in Azure (a write operation) and is not required.

Required access: read permission on the subscriptions (Resource Graph) and on the workspace (Logs). Some panels depend on tables, solutions or roles that may not exist in your environment.

## Limits

- Inventory is a current snapshot, not historical measurement.
- Many grids show up to 1,000 rows; some ARM panels read only the first response page.
- Empty, partial, denied or blocked results are not proof of absence.
- Management-group cost is not queried by default.

## Optional: PowerShell exporter

Requirements: PowerShell 7.2+, the `Az.Accounts` module and a session already signed in to the intended tenant. The script does not sign in, prompt or change context. Authorization must be at **subscription** scope; resource-group-only read access is not supported. Only read requests are sent.

Run the commands below from the repository root (the folder that contains `scripts/` and `workbooks/`). The script finds the templates in `workbooks/` automatically. If you download the files standalone, keep the script and both JSON files together in one folder; the script checks its own folder first. `-TemplatePath` still accepts an explicit file. `-Execute` accepts only these two templates, checked by SHA-256 (renamed copies are recognized).

```powershell
Connect-AzAccount -Tenant '<tenant-id>'

# Offline self-test (mock transport, no Azure calls)
./scripts/Export-AzureWorkbookData-v1.0.0.ps1 -SelfTest -Language en-us

# Offline plan: inventory and predicted states, no Azure calls
./scripts/Export-AzureWorkbookData-v1.0.0.ps1 -Language en-us -SubscriptionId '<subscription-id>' -WorkspaceResourceId '<workspace-resource-id>'

# Read-only export to one private ZIP
./scripts/Export-AzureWorkbookData-v1.0.0.ps1 -Execute -Full -Zip -IncludeOnDemand -Language en-us `
  -TenantId '<tenant-id>' -ManagementGroupId '<management-group-id>' `
  -SubscriptionId '<subscription-id-1>','<subscription-id-2>' `
  -WorkspaceResourceId '<workspace-resource-id>' -Period 7d `
  -OutputDirectory '<new-private-folder>'
```

Scope and defaults:

- `-TenantId` must match the current context; subscriptions (1–50) must belong to it and sit under `-ManagementGroupId`. The management group never widens the subscription list.
- `-WorkspaceResourceId` is one full resource ID per run; without it, Logs panels are skipped.
- Defaults: `-MaxRows 1000`, `-MaxRequests 1500`, `-TimeoutSec 120`, `-SampleRows 0`, `-SelectionVariants 0`.
- `-Full` removes the exporter's own row, page and metrics caps (not combinable with `-MaxRows`/`-SampleRows`); query limits in the template and service limits stay.
- Panels that need a selection stay blocked unless you pass `-Override` or `-SelectionVariants`. `-IncludeOnDemand` also runs on-demand panels. Management-group cost runs only with `-AllowManagementGroupScope`.
- Output stays local; UNC, OneDrive and Cloud Shell clouddrive paths are refused (Cloud Shell needs `-AcknowledgeCloudShellStorage`). Check `status.json`, `manifest.json` and `summary.csv`: states such as `empty`, `partial`, `denied`, `blocked-*` and `skipped-*` are reported separately.
- To compare with the portal, use the same language, subscriptions, workspace, period and selections.

## Optional: prepare Excel offline

Runs without Azure sign-in or network and only reads the ZIP. Validate first on any OS; creating the `.xlsx` requires Windows with desktop Excel.

```powershell
./scripts/Export-AzureWorkbookData-v1.0.0.ps1 -PrepareExcel -ValidateOnly -ZipPath '<new-private-folder>/workbook-export.zip'
./scripts/Export-AzureWorkbookData-v1.0.0.ps1 -PrepareExcel -ZipPath '<new-private-folder>/workbook-export.zip'
```

The result, `workbook-export-origens.xlsx` next to the ZIP (or `-ExcelPath`), has two text-only sheets: `Origem_Execucao` (every `summary.csv` row) and `Origem_Evidencias` (every row of the nine Plan sources, with `ArquivoOrigem`). Existing files are never overwritten.

## Optional workflow: action plan with Copilot

Attach `workbook-export-origens.xlsx` to Microsoft 365 Copilot (or open it in Excel with Copilot) and use the prompt below. Review the result before sharing it.

````text
Goal: build one Excel action-plan workbook from the attached file workbook-export-origens.xlsx, a read-only export of the "Azure — Security Posture and Exposure" workbook v1.0.0. Use only the data in this file.

1. Source checks (do first)
- Confirm the sheets Origem_Execucao and Origem_Evidencias exist and report their row counts.
- In Origem_Execucao, count rows by state. For the nine Plan units (dados_configuracao, dados_rede, dados_defender, dados_planos, dados_rbac, dados_policy, dados_isencoes, dados_advisor, dados_guardrails) report state, rowsReturned, rowsWritten, sourceTruncated and clippedAfterFetch.
- "empty" means the query succeeded with zero rows; it is not proof of absence. partial, denied, error-*, blocked-*, skipped-* and needs-selection are coverage gaps, not empty results.
- If a required sheet or column is missing, stop and report it. Do not infer missing data.

2. Native signals
- Keep SinalFonte and the source values exactly as exported (Defender severity, Advisor impact, Policy compliance state and effect, Plans pricing tier).
- Do not create scores, priority tiers, waves or deadlines, and do not rank across sources. Sort within each Fonte by its native signal, then by Subscription and Recurso.

3. ID reconciliation
- Key: IdItem. Keep duplicates: count occurrences (Ocorrencias), keep the first row and list every ArquivoOrigem.
- Group by Recurso normalized (lowercase, trimmed, no trailing "/") to show resources reported by more than one source, without merging their signals.
- Rows without IdItem go to a separate list. Never invent IDs.

4. Team routes
- Use EquipeSugerida as exported and show OwnerPelaTag next to it when present. Leave blanks blank and mark them "to confirm". Never invent owners, names or email addresses.

5. Evidence examples (conditional)
- Only if rows about minimum TLS exist (Criterio, Evidencia or Acao mentions TLS), show up to 3 examples with IdItem, Recurso and Evidencia copied exactly; otherwise write "No TLS rows in this export".
- Only if dados_rbac has rows, show up to 3 examples the same way; otherwise write "No RBAC rows in this export".
- Never create example values, resource names or counts.

6. Coverage
- Every conclusion is limited to the subscriptions, workspace and period present in the export. If they are not visible in the file, say so instead of assuming them.

7. Output (single deliverable, no duplication)
- One new workbook with exactly three sheets:
  Coverage: one row per Plan unit (unit, state, rows, truncation flags, note) plus totals by state.
  Plan: one row per distinct IdItem with IdItem, Fonte, SinalFonte, Leitura, Criterio, Acao, Recurso, Subscription, ResourceGroup, Servico, EquipeSugerida, OwnerPelaTag, ComoCorrigir, Ocorrencias, ArquivoOrigem, ConsultaUTC, Status, Responsavel, DataConclusao (keep the last three empty for tracking).
  Reconciliation: resources reported by several sources, rows without IdItem and coverage gaps that affect interpretation.
- Do not copy the source sheets again; reference rows through ArquivoOrigem.
- Do not send email, create tickets or tasks, post messages, or change Azure or any other system.

8. In the chat, summarize in up to 10 lines: counts, coverage gaps and what this plan does not prove.
````

## Disclaimer

The workbook includes this notice under **Overview → References → Legal notice**:

> **Important – sample script disclaimer (Microsoft):** This sample script is not supported under any Microsoft standard support program or service. The sample script is provided AS IS without warranty of any kind. Microsoft further disclaims all implied warranties including, without limitation, any implied warranties of merchantability or of fitness for a particular purpose. The entire risk arising out of the use or performance of the sample scripts and documentation remains with you. In no event shall Microsoft, its authors, or anyone else involved in the creation, production, or delivery of the scripts be liable for any damages whatsoever (including, without limitation, damages for loss of business profits, business interruption, loss of business information, or other pecuniary loss) arising out of the use of or inability to use the sample scripts or documentation, even if Microsoft has been advised of the possibility of such damages. ([source](https://github.com/MicrosoftDocs/SupportArticles-docs/blob/main/support/includes/script-disclaimer.md))

Validate results in your own environment before relying on them.
