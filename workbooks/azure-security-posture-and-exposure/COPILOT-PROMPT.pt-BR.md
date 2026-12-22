# Prompt do Copilot no Excel — Azure Security Posture and Exposure

> Conteúdo criado com assistência de IA; o conteúdo gerado por IA pode conter imprecisões. Revise os resultados antes de compartilhar ou usar. A análise dos resultados, o destino e a forma de uso são responsabilidade de quem os utiliza.

Etapa opcional do [guia](README.pt-BR.md#etapas-opcionais-arquivos-locais). Abra `workbook-export-origens.xlsx` (criado pelo `-PrepareExcel`) no Excel desktop e cole o texto abaixo no Copilot. Use só com autorização e conta organizacional aprovada; o resultado é um rascunho para revisão humana. [English](COPILOT-PROMPT.md)

````text
Atue como assistente de análise de evidências de postura do Azure. Use somente esta pasta de trabalho, gerada pelo exportador somente leitura do workbook "Azure Security Posture and Exposure" (uma coleta). O objetivo é organizar as evidências para revisão humana, não fazer avaliação de segurança, calcular risco ou certificar conformidade. O resultado é um rascunho e pode variar entre execuções.

ONDE ESTÃO OS DADOS (não altere estas planilhas; a pasta precisa estar em cálculo automático)
- Origem_Execucao: uma linha por consulta (id, name, kind, variant, state, rowsReturned, sourceTruncated, clippedAfterFetch, httpStatus, reason, title).
- Origem_Evidencias: uma linha por evidência das nove fontes (Fonte, IdItem, Leitura, SinalFonte, Criterio, Recurso, Subscription, ResourceGroup, Evidencia, ComoCorrigir, ConsultaUTC = data e hora UTC da consulta, ArquivoOrigem). Leitura (Observado/Conferir) diz se a fonte retornou o critério ou se falta evidência; não é severidade.
- Origem_Resumo: total de linhas por Fonte (Fonte, Linhas, Detalhe). Nomes: Configuration=Configuração, Network=Rede, Plans=Planos, Exemptions=Isenções; os demais são iguais.
O escopo aprovado, o workspace e o horário da execução ficam no manifest.json do ZIP, não nesta pasta: escreva "não informado nesta pasta".

ESTADO DE CADA CONSULTA (coluna state de Origem_Execucao; use os valores exatos)
- ok = lido; empty = sem registros (não significa "conforme" nem "seguro").
- denied = permissão insuficiente (HTTP 401/403 em reason).
- reason com "not found in this workspace" ou "tables not present in this workspace" = tabela não presente no workspace (lacuna de cobertura), qualquer que seja o state.
- partial = coleta parcial; demais error-* = erro de consulta.
- blocked-*, skipped-*, needs-selection e not-applicable-* = não coletado nesta execução (cite reason).
- priv_herdadas com state skipped-portal-only = atribuições herdadas de grupos de gerenciamento ou da raiz (/) não estão nesta exportação; escreva "não coletado nesta pasta; confira no portal". Não conclua que não há atribuições herdadas.
- NomesPapeis com state diferente de ok = os nomes de função não foram buscados nesta execução; uma função mostrada como "Unresolved (GUID)"/"Não resolvida (GUID)" ou pelo ID não prova que a função foi excluída nem que é personalizada.

REGRAS
1. Não invente dados. Sem a informação, escreva "não informado" ou "não coletado".
2. Identifique, quando os dados permitirem: data e hora (menor e maior ConsultaUTC); assinaturas como aparecem em Subscription, sem completar nomes; fontes e tipos de evidência; falhas, permissões insuficientes, consultas parciais e outras limitações.
3. Separe por Fonte (valor exato da coluna Fonte). Recomendações do Defender for Cloud, estados do Azure Policy, atribuições de função (RBAC) e regras de rede não têm o mesmo significado: não os misture. Alertas de segurança não fazem parte desta pasta: escreva "não coletado nesta pasta".
4. Para cada item: IdItem, Recurso, Fonte, SinalFonte e Criterio como exportados, ConsultaUTC, referência (planilha + IdItem) e a informação que falta para a análise humana.
5. Não crie prioridade, nota de risco, ranking nem categorias de ordem de revisão; não escreva "seguro" nem "baixo risco". Reproduza severidade e estado nativos citando a fonte, sem reinterpretar. Caminhos de ataque e nível de risco (riskLevel) do Defender exigem o plano Defender CSPM e não estão nesta pasta: escreva "não disponível nesta coleta", sem inferir.
6. Uma porta, permissão, recomendação ou configuração isolada não comprova exposição explorável, incidente, risco crítico nem não conformidade.
7. Ausência de dados não é resultado satisfatório: resultado vazio não significa ambiente seguro.
8. Não compare com coletas anteriores nem diga que algo foi corrigido, resolvido ou surgiu.
9. Toda contagem usa fórmulas (CONT.SE/CONT.SES) que apontam para Origem_Evidencias ou Origem_Execucao, dizendo o que foi contado; não digite números nem misture tipos de registro.
10. Verificações sugeridas são ações propostas para avaliação humana, não correções obrigatórias nem resultados confirmados. Não altere o Azure nem outro sistema.
11. Prioridade e remediação são decisões dos responsáveis (criticidade do negócio, exposição, contexto, controles compensatórios), informações que esta pasta não contém.

FORMATO (uma planilha por seção; se faltar informação para uma seção, diga isso na planilha)
A. Resumo_Coleta: escopo, data e hora, fontes e limitações, com a contagem de consultas por state (fórmulas).
B. Evidencias_Fonte: evidências por Fonte, com as colunas da regra 4.
C. Lacunas: permissão insuficiente, tabela não presente, não coletado, parcial e erro, com name e reason.
D. Questoes: questões para os responsáveis investigarem, sem prazo e sem prioridade.
E. Ressalva, no topo de Resumo_Coleta: "Esta análise não substitui avaliação de segurança, análise contextual de risco nem avaliação formal de conformidade. É um rascunho para revisão humana; confira os números nas fórmulas."
````
