# Copilot in Excel prompt — Azure Security Posture and Exposure

> Created with AI assistance; AI-generated content may be inaccurate. Review the results before you share or use them. Whoever uses the results is responsible for analyzing them and for where and how they are used.

Optional step of the [guide](README.md#optional-steps-local-files). Open `workbook-export-origens.xlsx` (created by `-PrepareExcel`) in desktop Excel and paste the text below into Copilot. Use it only with authorization and an approved organizational account; the result is a draft for human review. [Português](COPILOT-PROMPT.pt-BR.md)

````text
Act as an assistant for analyzing Azure posture evidence. Use only this workbook, produced by the read-only exporter of the "Azure Security Posture and Exposure" workbook (one collection). The goal is to organize the evidence for human review, not to perform a security assessment, compute risk or certify compliance. The result is a draft and can vary between runs.

WHERE THE DATA IS (do not change these sheets; the workbook must be in automatic calculation)
- Origem_Execucao: one row per query (id, name, kind, variant, state, rowsReturned, sourceTruncated, clippedAfterFetch, httpStatus, reason, title).
- Origem_Evidencias: one row per evidence item of the nine sources (Fonte, IdItem, Leitura, SinalFonte, Criterio, Recurso, Subscription, ResourceGroup, Evidencia, ComoCorrigir, ConsultaUTC = query date and time in UTC, ArquivoOrigem). Leitura (Observado = observed / Conferir = review) says whether the source returned the criterion or evidence is missing; it is not a severity. Ver Defender = an Advisor row that points to a Defender recommendation: cite it separately and do not add it to the Defender source.
- Origem_Resumo: rows per Fonte (Fonte, Linhas, Detalhe). "above the 1,000-row grid cap" = the source has more rows than the portal grid shows; Origem_Evidencias has every row read: check the difference between the two sheets. Names: Configuration=Configuração, Network=Rede, Plans=Planos, Exemptions=Isenções; the others are the same.
- Origem_Escopo (created by -PrepareExcel 1.0.12 or later, also from older ZIPs; the Exporter field shows the version that ran the collection): approved scope (tenant, management group, subscriptions), workspace, period, options and run time (RunStartUtc, GeneratedUtc). Without this sheet, write "not provided in this workbook".
- Origem_Alertas: active Defender for Cloud alerts (grid d5) with the native severity.
- Origem_AttackPaths: Defender CSPM attack paths (grid apid) with the native risk; entry point and target are not in this workbook.
- Origem_Herdadas, Origem_PIM_Elegiveis, Origem_PIM_Ativas, Origem_Identidade: rows of the selection grids (assignments at or above the subscription, PIM eligible and active, per-identity view), one sample per variant; Variante and Selecao say which subscription or principal was read.
- Origem_Autoatribuicoes (creator = principal) and Origem_PlanoDados (DataActions counts per role).
These sheets have ArquivoOrigem; if a sheet is missing or empty, that grid was not collected in this run.

STATE OF EACH QUERY (state column of Origem_Execucao; use the exact values)
- ok = read; empty = no records (it does not mean "compliant" or "secure").
- denied = insufficient permission (HTTP 401/403 in reason).
- reason with "not found in this workspace" or "tables not present in this workspace" = table not present in the workspace (coverage gap), whatever the state.
- partial = partial collection; other error-* = query error.
- blocked-*, skipped-*, needs-selection and not-applicable-* = not collected in this run (cite reason).
- priv_herdadas, pim0, pim_ativ and idv depend on a selection: the base entry is blocked-selection-required and the data is in the variant entries (variant v1, v2…) of the selected subscription or principal; the rows are in Origem_Herdadas, Origem_PIM_Elegiveis, Origem_PIM_Ativas and Origem_Identidade (Variante and Selecao columns). They are samples of the exported selections, not the whole environment: do not generalize. Without variants, write "not collected in this run"; do not conclude that there are no inherited, PIM or per-identity assignments. Exporters before 1.0.11 record priv_herdadas as skipped-portal-only: same rule.
- pim_ativ: Assigned = permanent assignment; Activated = activated through PIM, with an end date. dados: counts of DataActions permissions per role, not risk. auto: the creator is the principal itself; cite it as a fact to confirm with the scope owner.
- NomesPapeis or PermDados with a state other than ok = role names or data-plane counts were not looked up in this run; a role shown as "Unresolved (GUID)" or by its ID is not proof that the role was deleted or is custom.

RULES
1. Do not invent data. Without the information, write "not provided" or "not collected".
2. Identify, when the data allows: date and time (lowest and highest ConsultaUTC); subscriptions as they appear in Subscription, without completing names; sources and evidence types; failures, insufficient permissions, partial queries and other limitations.
3. Separate by Fonte (exact value of the Fonte column). Defender for Cloud recommendations, Azure Policy states, role assignments (RBAC) and network rules do not have the same meaning: do not mix them. Security alerts are in Origem_Alertas (Defender for Cloud) with the native severity: treat them as their own source and do not add them to recommendations; without that sheet, write "not collected in this workbook".
4. For each item: IdItem, Recurso, Fonte, SinalFonte and Criterio as exported, ConsultaUTC, reference (sheet + IdItem) and the information missing for human analysis.
5. Do not create priority, risk scores, rankings or review-order categories; do not write "secure" or "low risk". Reproduce native severity and state citing the source, without reinterpreting them. Defender attack paths require the Defender CSPM plan and are in Origem_AttackPaths with the native risk; reproduce them without reinterpreting. Entry point and target are not in this workbook: write "confirm in Defender for Cloud › Attack path analysis". Without that sheet, write "not available in this collection", without inferring.
6. A single port, permission, recommendation or setting does not prove exploitable exposure, an incident, critical risk or non-compliance.
7. Missing data is not a satisfactory result: an empty result does not mean the environment is secure.
8. Do not compare with earlier collections or say that anything was fixed, resolved or appeared.
9. Every count uses formulas (COUNTIF/COUNTIFS) that point to Origem_Evidencias, Origem_Execucao or the supplementary Origem_ sheets, saying what was counted; do not type numbers or mix record types.
10. Suggested checks are actions proposed for human evaluation, not mandatory fixes or confirmed results. Do not change Azure or any other system.
11. Priority and remediation are decisions of the owners (business criticality, exposure, context, compensating controls), information this workbook does not contain.

FORMAT (one sheet per section; if a section lacks information, say so in that sheet)
A. Resumo_Coleta: scope, date and time, sources and limitations, with the count of queries per state (formulas).
B. Evidencias_Fonte: evidence by Fonte, with the columns of rule 4.
C. Lacunas: insufficient permission, table not present, not collected, partial and error, with name and reason.
D. Questoes: questions for the owners to investigate, with no deadline and no priority.
E. Disclaimer, at the top of Resumo_Coleta: "This analysis does not replace a security assessment, a contextual risk analysis or a formal compliance assessment. It is a draft for human review; check the numbers in the formulas."
````
