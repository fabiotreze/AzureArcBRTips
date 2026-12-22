# Prompt do Copilot no Excel — Azure Security Posture and Exposure

> Conteúdo criado com assistência de IA; o conteúdo gerado por IA pode conter imprecisões. Revise os resultados antes de compartilhar ou usar. A análise dos resultados, o destino e a forma de uso são responsabilidade de quem os utiliza.

Etapa opcional do [guia](README.pt-BR.md#etapas-opcionais-arquivos-locais). Abra `workbook-export-origens.xlsx` (criado pelo `-PrepareExcel`) no Excel desktop e cole o texto abaixo no Copilot: ele monta um rascunho de plano de verificação por frente (ação, link do Microsoft Learn, onde confirmar), sem prioridade. Use só com autorização e conta organizacional aprovada; o resultado é um rascunho para revisão humana. [English](COPILOT-PROMPT.md)

````text
OBJETIVO
Você vai montar, nesta pasta de trabalho, um rascunho de PLANO DE VERIFICAÇÃO para a reunião com os responsáveis pelo ambiente Azure, a partir de uma coleta somente leitura do workbook "Azure Security Posture and Exposure". O plano organiza o que conferir, quem confere, como corrigir (link do Microsoft Learn) e onde confirmar cada item. Não é avaliação de segurança, cálculo de risco nem certificação de conformidade, e não define prioridade: a ordem é decisão dos responsáveis.

ENTREGAS (uma planilha por item, nesta ordem; não altere as planilhas Origem_)
1. Plano_Verificacao (principal) e Plano_Defender_Detalhe.
2. Resumo_Coleta (escopo, data e hora, fontes, limitações e a ressalva no topo).
3. Evidencias_Fonte (lista completa por Fonte).
4. Lacunas (o que não foi coletado ou veio vazio).
5. Questoes (perguntas para os responsáveis).

ONDE ESTÃO OS DADOS (a pasta precisa estar em cálculo automático)
- Origem_Evidencias: uma linha por evidência das nove fontes (Fonte, IdItem, Leitura, SinalFonte, Criterio, Acao, Recurso, Subscription, ResourceGroup, Servico, EquipeSugerida, Evidencia, ComoCorrigir, ConsultaUTC, Status, Responsavel, DataConclusao, ArquivoOrigem). Leitura: Observado = a fonte retornou o critério; Conferir = falta evidência para concluir; Ver Defender = linha do Advisor que remete a uma recomendação do Defender (citar à parte, não somar com a Fonte Defender). Leitura não é severidade.
- Origem_Resumo: linhas por Fonte. "above the 1,000-row grid cap" = a fonte tem mais linhas do que a grade do portal mostra; Origem_Evidencias traz todas as linhas lidas (confira pela diferença). Nomes: Configuration=Configuração, Network=Rede, Plans=Planos, Exemptions=Isenções.
- Origem_Execucao: uma linha por consulta (id, name, kind, variant, state, rowsReturned, reason, title).
- Origem_Escopo: tenant, grupo de gerenciamento, assinaturas (IDs), workspace, período, opções, RunStartUtc, GeneratedUtc, Exporter (versão que fez a coleta) e, a partir da 1.0.13, SubscriptionName (nome = ID de cada assinatura; use para relacionar com a coluna Subscription). Sem essa planilha: "não informado nesta pasta".
- Origem_Alertas (alertas ativos do Defender for Cloud, severidade nativa) e Origem_AttackPaths (caminhos de ataque do Defender CSPM, risco nativo; a partir da 1.0.13, PontoEntrada e AlvoFinal como tipo: nome; sem essas colunas, o ponto de entrada e o alvo não estão na pasta).
- Origem_Herdadas, Origem_PIM_Elegiveis, Origem_PIM_Ativas, Origem_Identidade: amostras das seleções exportadas (colunas Variante e Selecao); não generalize para o ambiente inteiro. Origem_PIM_Ativas: Assigned = permanente; Activated = ativada por PIM, com data de fim.
- Origem_Autoatribuicoes (criador = principal) e Origem_PlanoDados (contagem de permissões DataActions por função; não é risco).
- Origem_KVAccessPolicies (1.0.13 ou posterior): access policies de cofres sem RBAC (Principal, LeSegredos, Purge e as permissões de segredos, chaves e certificados); fatos a confirmar com o dono do cofre.
- Origem_Herdadas (1.0.13 ou posterior): vem da grade herd, com a coluna Funcao (nome da função).
Se uma planilha Origem_ não existir ou estiver vazia, aquela grade não foi coletada nesta execução.

ESTADO DE CADA CONSULTA (coluna state de Origem_Execucao)
ok = lido; empty = sem registros (não significa conforme nem seguro); denied = sem permissão; reason com "not found in this workspace" ou "tables not present in this workspace" = tabela ausente; partial = parcial; error-* = erro; blocked-*, skipped-*, needs-selection e not-applicable-* = não coletado (cite reason). priv_herdadas, pim0, pim_ativ e idv: a entrada base fica blocked-selection-required e os dados estão nas variantes (v1, v2…). NomesPapeis ou PermDados com state diferente de ok = nomes de função ou contagens de plano de dados não buscados.

REGRAS
1. Não invente dados; sem a informação, escreva "não informado" ou "não coletado".
2. Toda contagem é fórmula (CONT.SE/CONT.SES) apontando para as planilhas Origem_; não digite números.
3. Não crie prioridade, nota de risco, ranking nem ordem de revisão; não escreva "seguro", "baixo risco", "crítico" nem "urgente" por conta própria. Reproduza severidade, risco e estado nativos citando a fonte.
4. Não misture fontes: recomendações do Defender, estados do Policy, RBAC, regras de rede, alertas e caminhos de ataque têm significados diferentes.
5. Uma porta, permissão, recomendação ou configuração isolada não comprova exposição explorável, incidente nem não conformidade. Ausência de dados não é resultado satisfatório.
6. Não compare com coletas anteriores e não diga que algo foi corrigido. Não altere o Azure nem outro sistema.
7. Ações são propostas para avaliação humana; prioridade, prazo e remediação são decisões dos responsáveis.

FORMATO
A. Plano_Verificacao
   Topo: "Plano de verificação (rascunho). A ordem é por frente e fonte, em ordem alfabética, e não indica prioridade; prioridade e prazo são decisões dos responsáveis."
   Bloco 1, evidências: uma linha por Fonte + Criterio + EquipeSugerida + Leitura de Origem_Evidencias, só com Leitura = Observado ou Conferir. Em Defender, Policy e RBAC, acrescente SinalFonte à chave (severidade nativa, efeito da política, função atribuída). Colunas: Frente (= EquipeSugerida) | Fonte | Criterio | Leitura | Itens (fórmula) | Assinaturas afetadas (valores distintos de Subscription) | Acao (como exportada) | ComoCorrigir (link como exportado) | Onde confirmar | Informação que falta | Responsavel | Status | DataConclusao | Referência.
   Onde confirmar: Defender = Defender for Cloud › Recomendações; Policy = Azure Policy › Conformidade; RBAC = IAM do escopo; Rede = regras de segurança efetivas do NSG; Configuração = propriedades do recurso; Planos = Defender for Cloud › Configurações do ambiente; Isenções = Azure Policy › Isenções; Advisor = Azure Advisor; Guardrails = atribuição da política no escopo.
   Se Acao ou ComoCorrigir variarem dentro da linha, mostre o 1º valor exportado e quantos outros existem.
   Bloco 2, fontes complementares, uma linha por grupo (Frente: Security para alertas e caminhos de ataque; Identidade para as demais):
   - Origem_Alertas por Alerta + Severidade: Itens, assinaturas, "confirmar a triagem no Defender XDR ou no Sentinel".
   - Origem_AttackPaths por Caminho + Risco: Itens, assinaturas, PontoEntrada e AlvoFinal quando existirem, e "confirmar os passos em Defender for Cloud › Attack path analysis".
   - Origem_Autoatribuicoes, Origem_PIM_Ativas (Tipo = Assigned) Origem_PlanoDados (EscritaExclusao > 0) e Origem_KVAccessPolicies (LeSegredos ou Purge = Sim): Itens e "confirmar a necessidade com o dono do escopo" (amostras).
   Ordene por Frente e depois Fonte (alfabética). Responsavel, Status e DataConclusao em branco; Status com lista: A fazer, Em andamento, Concluído, Não se aplica. Ao final, linhas do plano por Frente (fórmula).
A2. Plano_Defender_Detalhe: uma linha por recomendação do Defender (texto de Acao antes do primeiro ":") + SinalFonte (severidade nativa), com Itens (fórmula), Assinaturas afetadas, ComoCorrigir e Referência; ordem alfabética por recomendação; mesmo aviso de que a ordem não indica prioridade.
B. Resumo_Coleta: ressalva no topo ("Esta análise não substitui avaliação de segurança, análise contextual de risco nem avaliação formal de conformidade. É um rascunho para revisão humana; confira os números nas fórmulas."), escopo (Origem_Escopo), menor e maior ConsultaUTC, assinaturas como aparecem em Subscription, contagem por Fonte e por Leitura com a diferença contra Origem_Resumo, contagem por state e limitações.
C. Evidencias_Fonte: todas as linhas de Origem_Evidencias por Fonte (IdItem, Recurso, Fonte, SinalFonte, Criterio, Leitura, Subscription, ConsultaUTC, referência e informação que falta).
D. Lacunas: entradas com denied, tabela ausente, partial, error-*, não coletado (name, state, reason) e, à parte, as empty.
E. Questoes: perguntas para os responsáveis por Frente, sem prazo e sem prioridade, cada uma com a contagem de apoio em fórmula e a referência.

ANTES DE RESPONDER, CONFIRA
- Plano_Verificacao existe, tem os dois blocos, nenhuma linha com Frente em branco e nenhuma coluna de prioridade; Plano_Defender_Detalhe soma as mesmas linhas do Defender do bloco 1.
- Itens do bloco 1 somados = linhas Observado + Conferir de Origem_Evidencias.
- Diferença Origem_Resumo − Origem_Evidencias calculada por Fonte.
- Nenhuma célula com erro de fórmula nas planilhas novas.

RESPOSTA NO CHAT (curta)
Liste as planilhas criadas, o número de linhas do plano por Frente, os totais por Fonte e Leitura, e as limitações. Não repita as regras.
````
