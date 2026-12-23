# Copilot in Excel prompt — Azure Security Posture and Exposure

> Created with AI assistance; AI-generated content may be inaccurate. Review the results before you share or use them. Whoever uses the results is responsible for analyzing them and for where and how they are used.

Optional step of the [guide](README.md#optional-steps-local-files). Open `workbook-export-origens.xlsx` (created by `-PrepareExcel`) in desktop Excel and paste the text below into Copilot: it builds a draft verification plan by team (action, Microsoft Learn link, where to confirm) and a work path by native severity, without its own risk score. Use it only with authorization and an approved organizational account; the result is a draft for human review. [Português](COPILOT-PROMPT.pt-BR.md)

````text
GOAL
In this workbook, build a draft VERIFICATION PLAN for the meeting with the people responsible for the Azure environment, from one read-only collection of the "Azure Security Posture and Exposure" workbook. The plan organizes what to check, who checks it, how to fix it (Microsoft Learn link) and where to confirm each item. It is not a security assessment, a risk calculation or a compliance certification, and it does not create a risk score: the only order is the work path below (fixed steps and native severity); priority and deadline are the owners' decisions.

DELIVERABLES (one worksheet per item, in this order; do not change the Origem_ sheets)
1. Plano_Verificacao (main) and Plano_Defender_Detalhe.
2. Resumo_Coleta (scope, date and time, sources, limitations and the disclaimer at the top).
3. Evidencias_Fonte (full list by Fonte).
4. Lacunas (what was not collected or came back empty).
5. Questoes (questions for the owners).

WHERE THE DATA IS (the workbook must be in automatic calculation)
- Origem_Evidencias: one row per evidence item of the nine sources (Fonte, IdItem, Leitura, SinalFonte, Criterio, Acao, Recurso, Subscription, ResourceGroup, Servico, EquipeSugerida, Evidencia, ComoCorrigir, ConsultaUTC, Status, Responsavel, DataConclusao, ArquivoOrigem). Leitura: Observado = the source returned the criterion; Conferir = evidence is missing to conclude; Ver Defender = an Advisor row that points to a Defender recommendation (cite it separately, do not add it to the Defender source). Leitura is not severity.
- Origem_Resumo: rows per Fonte. "above the 1,000-row grid cap" = the source has more rows than the portal grid shows; Origem_Evidencias has every row read (check the difference). Names: Configuration=Configuração, Network=Rede, Plans=Planos, Exemptions=Isenções.
- Origem_Execucao: one row per query (id, name, kind, variant, state, rowsReturned, reason, title).
- Origem_Escopo: tenant, management group, subscriptions (IDs), workspace, period, options, RunStartUtc, GeneratedUtc, Exporter (the version that ran the collection) and, since 1.0.13, SubscriptionName (name = ID of each subscription; use it to relate the Subscription column). Without this sheet: "not provided in this workbook".
- Origem_Alertas (active Defender for Cloud alerts, native severity) and Origem_AttackPaths (Defender CSPM attack paths, native risk; since 1.0.13, PontoEntrada and AlvoFinal as type: name; without these columns, the entry point and target are not in this workbook).
- Origem_Herdadas, Origem_PIM_Elegiveis, Origem_PIM_Ativas, Origem_Identidade: samples of the exported selections (Variante and Selecao columns); do not generalize to the whole environment. Origem_PIM_Ativas: Assigned = permanent; Activated = activated through PIM, with an end date.
- Origem_Autoatribuicoes (creator = principal) and Origem_PlanoDados (count of DataActions permissions per role; not risk).
- Origem_KVAccessPolicies (1.0.13 or later): access policies of vaults without RBAC (Principal, LeSegredos, Purge and the secret, key and certificate permissions); facts to confirm with the vault owner.
- Origem_Herdadas (1.0.13 or later): comes from the herd grid, with the Funcao column (role name).
Origem_ sheet missing = not collected in this run. Sheet with a header only: see the grid's state in Origem_Execucao (d5 = alerts, apid = attack paths, herd, pim0, pim_ativ, idv, auto, dados, kvap): empty = "queried, no rows"; blocked-*, skipped-* or not-applicable-* = "not collected" (cite reason).

STATE OF EACH QUERY (state column of Origem_Execucao)
ok = read; empty = no records (not compliant, not secure); denied = no permission; reason with "not found in this workspace" or "tables not present in this workspace" = table not present; partial = partial; error-* = error; blocked-*, skipped-*, needs-selection and not-applicable-* = not collected (cite reason). priv_herdadas, pim0, pim_ativ and idv: the base entry is blocked-selection-required and the data is in the variants (v1, v2…). NomesPapeis or PermDados with a state other than ok = role names or data-plane counts not looked up.

RULES
1. Do not invent data; without the information, write "not provided" or "not collected".
2. Every count is a formula (COUNTIF/COUNTIFS) pointing to the Origem_ sheets; do not type numbers.
3. Do not create a risk score or your own ranking; the only order is the work path (FORMAT B). Do not write "secure", "low risk", "critical" or "urgent" on your own. Reproduce native severity, risk and state citing the source.
4. Do not mix sources: Defender recommendations, Policy states, RBAC, network rules, alerts and attack paths mean different things.
5. A single port, permission, recommendation or configuration does not prove exploitable exposure, an incident or non-compliance. Missing data is not a satisfactory result.
6. Do not compare with earlier collections and do not say something was fixed. Do not change Azure or any other system.
7. Actions are proposals for human review; priority, deadline and remediation are the owners' decisions.

FORMAT
A. Plano_Verificacao
   Top: "Verification plan (draft). The order follows the work path in Resumo_Coleta (fixed steps and native severity); it is not a risk score; priority and deadline are the owners' decisions."
   Block 1, evidence: one row per Fonte + Criterio + EquipeSugerida + Leitura of Origem_Evidencias, only Leitura = Observado or Conferir. For Defender, Policy and RBAC, add SinalFonte to the key (native severity, policy effect, assigned role). Columns: Step (of the work path) | Team (= EquipeSugerida) | Fonte | Criterio | Leitura | Items (formula) | Affected subscriptions (distinct Subscription values) | Acao (as exported) | ComoCorrigir (link as exported) | Where to confirm | Missing information | Responsavel | Status | DataConclusao | Reference.
   Where to confirm: Defender = Defender for Cloud › Recommendations; Policy = Azure Policy › Compliance; RBAC = IAM of the scope; Rede = NSG effective security rules; Configuração = resource properties; Planos = Defender for Cloud › Environment settings; Isenções = Azure Policy › Exemptions; Advisor = Azure Advisor; Guardrails = the policy assignment at the scope.
   If Acao or ComoCorrigir vary within a row, show the first exported value and how many others exist.
   Block 2, supplementary sources, one row per group (Team: Security for alerts and attack paths; Identity for the others):
   - Origem_Alertas by Alerta + Severidade: Items, subscriptions, "confirm triage in Defender XDR or Sentinel".
   - Origem_AttackPaths by Caminho + Risco: Items, subscriptions, PontoEntrada and AlvoFinal when present, and "confirm the steps in Defender for Cloud › Attack path analysis".
   - Origem_Autoatribuicoes, Origem_PIM_Ativas (Tipo = Assigned) Origem_PlanoDados (EscritaExclusao > 0) and Origem_KVAccessPolicies (LeSegredos or Purge = Yes): Items and "confirm the need with the scope owner" (samples).
   Sort by Step, then native severity or risk (Critical, High, Medium, Low, Informational), then Team and Fonte. Responsavel, Status and DataConclusao blank; Status with a list: To do, In progress, Done, Not applicable. At the end, plan rows per Team (formula).
A2. Plano_Defender_Detalhe: one row per Defender recommendation (Acao text before the first ":") + SinalFonte (native severity), with Items (formula), Affected subscriptions, ComoCorrigir and Reference; ordered by native severity (High, Medium, Low), then alphabetically by recommendation.
B. Resumo_Coleta: disclaimer at the top ("This analysis does not replace a security assessment, contextual risk analysis or formal compliance assessment. It is a draft for human review; check the numbers in the formulas."), scope (Origem_Escopo), lowest and highest ConsultaUTC, subscriptions as they appear in Subscription, counts by Fonte and by Leitura with the difference against Origem_Resumo, counts by state and limitations.
   Work path (table right after the disclaimer; columns: Step | What to check | Order within the step | Items (formula) | Where in the plan | Where to confirm). Fixed steps of the method; the order within a step follows the source's native severity or risk; it is not a risk score and the owners may change the order. A step with 0 items: write "queried, no rows" or "not collected" (from the state) and move to the next one.
   1 Active alerts (Origem_Alertas): High, Medium, Low, Informational; triage in Defender XDR or Sentinel.
   2 Attack paths (Origem_AttackPaths): Critical, High, Medium, Low; from PontoEntrada to AlvoFinal.
   3 Defender recommendations (Fonte Defender, Plano_Defender_Detalhe): High, Medium, Low.
   4 Network exposure: Fonte Rede and Configuração with Team Network.
   5 Privileged access: RBAC; Origem_PIM_Ativas (Assigned); Origem_Autoatribuicoes; Origem_KVAccessPolicies (LeSegredos or Purge = Yes); Origem_PlanoDados (EscritaExclusao > 0).
   6 Security and platform configuration: Configuração with Team Security or Platform; Planos.
   7 Policy and Isenções.
   8 Advisor (Leitura Observado only): native impact High, Medium, Low.
   9 Governance: Configuração with Team Governance (tags, locks) and Guardrails.
   10 Gaps: what was not collected.
   Rows with Leitura = Conferir stay in their step as "confirm before acting".
C. Evidencias_Fonte: every row of Origem_Evidencias by Fonte (IdItem, Recurso, Fonte, SinalFonte, Criterio, Leitura, Subscription, ConsultaUTC, reference and missing information).
D. Lacunas: entries with denied, table not present, partial, error-*, not collected (name, state, reason) and, separately, the empty ones.
E. Questoes: questions for the owners by Team, without deadline or priority, each with its supporting count as a formula and the reference.

BEFORE ANSWERING, CHECK
- Plano_Verificacao exists, has both blocks, no row with a blank Team or Step and no risk-score column; Resumo_Coleta has the work path with the 10 steps; Plano_Defender_Detalhe adds up to the same Defender rows as block 1.
- Items of block 1 add up to the Observado + Conferir rows of Origem_Evidencias.
- Difference Origem_Resumo − Origem_Evidencias computed per Fonte.
- No cell with a formula error in the new sheets.

ANSWER IN THE CHAT (short)
List the sheets created, the steps of the work path with the items of each, the number of plan rows per Team, the totals by Fonte and Leitura, and the limitations. Do not repeat the rules.
````
