# Changelog

## 1.0.1 — Complete export and native-signal ordering / Exportação completa e ordenação pelo sinal nativo

- Exporter: `-Full` drops the workbook grid cap (final `| take 1000`) in Resource Graph and Logs queries and pages Resource Graph to the end; the manifest notes record it. In v1.0.0, Defender, Advisor, Policy and Configuration could stop at 1,000 rows.
- Exporter: Resource Graph quota headers are honored; HTTP 429/503 retried up to 5 times with `Retry-After`; default request budget 5000 with `-Full`.
- Excel preparation: new `Origem_Resumo` sheet with each Plan source's total, to check completeness. v1.0.0 ZIPs remain accepted.
- Workbook: Plan grids ordered by reading and native signal before the 1,000-row cap (Defender severity, Advisor impact; RBAC and Configuration by the export criterion). Overview shows what the workbook is and does not replace. Wording uses each source's native signal, not a common severity. Guardrails static query copy synced with the grid query.
- Docs: positioning at the top of both READMEs, "How to interpret the results" section, revised Copilot prompt with completeness check and fixed routing rules, illustrative screens and a 56 s demo video (fictitious data).
- Excel preparation: `-ValidateOnly` warns instead of failing when the target Excel file already exists.

---

- Exportador: `-Full` remove o limite da grade do workbook (`| take 1000` final) nas consultas de Resource Graph e Logs e pagina o Resource Graph até o fim; as notas do manifest registram isso. Na v1.0.0, Defender, Advisor, Policy e Configuração podiam parar em 1.000 linhas.
- Exportador: respeita os cabeçalhos de cota do Resource Graph; repete HTTP 429/503 até 5 vezes com `Retry-After`; orçamento padrão de 5000 requisições com `-Full`.
- Preparação do Excel: nova planilha `Origem_Resumo` com o total de cada fonte do Plano, para conferir a completude. ZIPs da v1.0.0 continuam aceitos.
- Workbook: grades do Plano ordenadas pela leitura e pelo sinal nativo antes do limite de 1.000 linhas (Defender por severidade, Advisor por impacto; RBAC e Configuração pelo critério do export). A Visão geral mostra o que o workbook é e o que não substitui. Textos falam em sinal nativo de cada fonte, não em severidade comum. Cópia estática da consulta de Guardrails sincronizada com a grade.
- Documentação: posicionamento no topo dos dois READMEs, seção "Como interpretar os resultados", prompt do Copilot revisado (conferência de completude e regras fixas de encaminhamento), telas ilustrativas e vídeo de demonstração de 56 s (dados fictícios).
- Preparação do Excel: `-ValidateOnly` avisa, em vez de falhar, quando o Excel de destino já existe.

## 1.0.0 — Initial public release / Versão pública inicial

- Azure Monitor Workbook templates in English and Brazilian Portuguese for read-only security posture and exposure reviews.
- Optional PowerShell exporter and offline Excel preparation; usage guides and an Excel Copilot prompt in both languages.

---

- Templates do Azure Monitor Workbook em inglês e português do Brasil para revisão de postura de segurança e exposição em modo somente leitura.
- Exportador PowerShell e preparação offline do Excel opcionais; guias de uso e prompt do Copilot no Excel nos dois idiomas.
