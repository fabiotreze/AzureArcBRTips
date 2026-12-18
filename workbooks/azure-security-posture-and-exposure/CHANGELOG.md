# Changelog

## 1.0.2 — Portal tabs and table standard / Abas do portal e padrão de tabelas

- Workbook: tabs and sections use the portal tab style. Guidance Off shows one sentence per tab; the positioning boxes, the questions table and the detailed panel notes appear with Guidance On. The selected-scope panel was removed (the top selectors already show the scope).
- Workbook: table standard across all 351 panels: dates formatted, lists shown as text, native Defender, Advisor and Entra severity with the portal colors, public network access, Service Health level, states and totals with icons. Short titles without "up to 1,000 rows"; Service Health titles without HTML entities. Same sources, scopes and filters.
- Workbook: unreachable highlight rules removed; the saved size dropped about 5% and stays below the 2 MB workbook limit.
- Exporter: accepts the v1.0.2 templates and reads the portal tabs as UI selectors; ZIPs from exporters 1.0.0 and 1.0.1 remain accepted by -PrepareExcel.
- Docs: illustrative mock screens replaced by real lab captures (identifiers hidden) and a 32-second video with narration, burned-in captions, WebVTT captions and transcript; portal dark-theme tip.
- Docs: Copilot prompt aligned with the export values: every row gets one routing (Exemptions, Plans and Guardrails included), Configuration split by Leitura, tracking uses the source Status/Responsavel/DataConclusao columns.
- Workbook: Plano reading labels shown in Portuguese in the PT-BR template; indicator values in the EN-US template use "of" instead of "de".

---

- Workbook: abas e seções no estilo de abas do portal. Orientações Off mostra uma frase por aba; as caixas de posicionamento, a tabela de perguntas e as notas detalhadas dos painéis aparecem com Orientações On. O painel de escopo selecionado foi removido (os seletores do topo já mostram o escopo).
- Workbook: padrão de tabelas nos 351 painéis: datas formatadas, listas exibidas como texto, severidade nativa do Defender, Advisor e Entra com as cores do portal, acesso de rede público, nível do Service Health, estados e totais com ícones. Títulos curtos sem "até 1.000 linhas"; títulos do Service Health sem entidades HTML. Mesmas fontes, escopos e filtros.
- Workbook: regras de destaque inalcançáveis removidas; o tamanho salvo caiu cerca de 5% e fica abaixo do limite de 2 MB do workbook.
- Exportador: aceita os templates v1.0.2 e lê as abas do portal como seletores de interface; ZIPs dos exportadores 1.0.0 e 1.0.1 continuam aceitos pelo -PrepareExcel.
- Documentação: telas ilustrativas trocadas por capturas reais de laboratório (identificadores ocultos) e vídeo de 32 segundos com narração, legendas embutidas, legendas WebVTT e transcrição; dica de tema escuro no portal.
- Documentação: prompt do Copilot alinhado aos valores do export: toda linha recebe um encaminhamento (inclusive Isenções, Planos e Guardrails), Configuração separada pela Leitura, acompanhamento nas colunas de origem Status/Responsavel/DataConclusao.
- Workbook: rótulos de Leitura do Plano em português no template PT-BR; valores dos indicadores no template EN-US usam "of" em vez de "de".

## 1.0.1 — Complete export and native-signal ordering / Exportação completa e ordenação pelo sinal nativo

- Exporter: `-Full` drops the workbook grid cap (final `| take 1000`) in Resource Graph and Logs queries and pages Resource Graph to the end; the manifest notes record it. In v1.0.0, Defender, Advisor, Policy and Configuration could stop at 1,000 rows.
- Exporter: Resource Graph quota headers are honored; HTTP 429/503 retried up to 5 times with `Retry-After`; default request budget 5000 with `-Full`.
- Excel preparation: new `Origem_Resumo` sheet with each Plan source's total, to check completeness. v1.0.0 ZIPs remain accepted.
- Workbook: Plan grids ordered by reading and native signal before the 1,000-row cap (Defender severity, Advisor impact; RBAC and Configuration by the export criterion). Overview shows what the workbook is and does not replace. Wording uses each source's native signal, not a common severity. Guardrails static query copy synced with the grid query.
- Docs: positioning at the top of both READMEs, "How to interpret the results" section, revised Copilot prompt with completeness check and fixed routing rules.
- Excel preparation: `-ValidateOnly` warns instead of failing when the target Excel file already exists.

---

- Exportador: `-Full` remove o limite da grade do workbook (`| take 1000` final) nas consultas de Resource Graph e Logs e pagina o Resource Graph até o fim; as notas do manifest registram isso. Na v1.0.0, Defender, Advisor, Policy e Configuração podiam parar em 1.000 linhas.
- Exportador: respeita os cabeçalhos de cota do Resource Graph; repete HTTP 429/503 até 5 vezes com `Retry-After`; orçamento padrão de 5000 requisições com `-Full`.
- Preparação do Excel: nova planilha `Origem_Resumo` com o total de cada fonte do Plano, para conferir a completude. ZIPs da v1.0.0 continuam aceitos.
- Workbook: grades do Plano ordenadas pela leitura e pelo sinal nativo antes do limite de 1.000 linhas (Defender por severidade, Advisor por impacto; RBAC e Configuração pelo critério do export). A Visão geral mostra o que o workbook é e o que não substitui. Textos falam em sinal nativo de cada fonte, não em severidade comum. Cópia estática da consulta de Guardrails sincronizada com a grade.
- Documentação: posicionamento no topo dos dois READMEs, seção "Como interpretar os resultados", prompt do Copilot revisado (conferência de completude e regras fixas de encaminhamento).
- Preparação do Excel: `-ValidateOnly` avisa, em vez de falhar, quando o Excel de destino já existe.

## 1.0.0 — Initial public release / Versão pública inicial

- Azure Monitor Workbook templates in English and Brazilian Portuguese for read-only security posture and exposure reviews.
- Optional PowerShell exporter and offline Excel preparation; usage guides and an Excel Copilot prompt in both languages.

---

- Templates do Azure Monitor Workbook em inglês e português do Brasil para revisão de postura de segurança e exposição em modo somente leitura.
- Exportador PowerShell e preparação offline do Excel opcionais; guias de uso e prompt do Copilot no Excel nos dois idiomas.
