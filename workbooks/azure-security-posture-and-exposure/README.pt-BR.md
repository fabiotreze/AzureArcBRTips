# Azure — Postura de segurança e exposição (v1.0.2)

Workbook do Azure Monitor, somente leitura, para revisar postura de segurança e exposição nas subscriptions selecionadas e, opcionalmente, em um workspace do Log Analytics. Um exportador PowerShell opcional coleta os mesmos dados localmente e pode preparar um arquivo Excel só com texto. English: [README.md](README.md).

**O workbook NÃO substitui:** Microsoft Defender XDR · Microsoft Defender for Endpoint · Microsoft Defender for Identity · Microsoft Sentinel · centro de administração do Microsoft Entra · Azure DevOps · GitHub Advanced Security · ferramentas de resposta a incidentes · monitoramento do Active Directory local e do AD CS · ferramentas de postura de outras nuvens (AWS Security Hub, Oracle Cloud Guard).

**O workbook é:** consolidador de dados · apoio à priorização da análise · roteiro de verificação · base de um programa de melhoria contínua. **Não é:** recomendação nem avaliação formal (ver [Como interpretar os resultados](#como-interpretar-os-resultados)).

[![Implantar no Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Fazure-security-posture-and-exposure-v1.0.2-pt-br-azuredeploy.json)

> Este botão abre o portal do Azure. A implantação é opcional. Confirmá-la cria ou atualiza o recurso de workbook e exige permissão de gravação. As consultas do workbook são somente leitura, e a [configuração manual](#usar-o-template-no-portal-do-azure) continua disponível.

## Pacote

| Arquivo | Finalidade |
|---|---|
| [`azure-security-posture-and-exposure-workbook-v1.0.2-compact-pt-br.json`](../azure-security-posture-and-exposure-workbook-v1.0.2-compact-pt-br.json) | Template do workbook, português (Brasil) |
| [`azure-security-posture-and-exposure-workbook-v1.0.2-compact-en-us.json`](../azure-security-posture-and-exposure-workbook-v1.0.2-compact-en-us.json) | Template do workbook, inglês (EUA); mesmas consultas, painéis e escopo |
| [`azure-security-posture-and-exposure-v1.0.2-pt-br-azuredeploy.json`](../../templates/azure-security-posture-and-exposure-v1.0.2-pt-br-azuredeploy.json) | Template ARM usado pelo botão **Implantar no Azure** (contém o JSON PT-BR sem alteração) |
| [`Export-AzureWorkbookData-v1.0.2.ps1`](../../scripts/Export-AzureWorkbookData-v1.0.2.ps1) | Exportador opcional somente leitura e preparação offline do Excel |
| `README.md`, `README.pt-BR.md`, `CHANGELOG.md` | Este guia e o histórico de versões |

## O que o workbook mostra

- **Controles do topo:** Management group → Subscriptions → Período → Workspace (Logs).
- **Dois escopos independentes:** inventário e postura (Azure Resource Graph) usam as subscriptions selecionadas; Logs usam só o workspace e o Período selecionados e não herdam o filtro de subscriptions. O workspace pode estar em outra subscription.
- **Abas:** Visão geral, Governança, Telemetria, Identidade, Rede, Dados e segredos, Workloads, IA, DevSecOps, SecOps e, por último, **Plano**.
- **Orientações** é o único controle global (Off por padrão). Mostra ou oculta textos explicativos e não altera dados.
- **Abas e seções** seguem o estilo de abas do portal. Com Orientações Off, cada aba mostra uma frase; com On aparecem o posicionamento, a tabela de perguntas e as notas de cada painel. O workbook segue o tema do portal; para o tema escuro, use **Configurações do portal → Aparência → Escuro**.
- **Plano** oferece nove fontes de evidência: Configuração, Rede, Defender, Planos, RBAC, Policy, Isenções, Advisor e Guardrails.
- O sinal nativo de cada fonte aparece sem conversão: severidade do Defender, impacto do Advisor, estado de conformidade e efeito do Policy. O workbook não cria escala de prioridade nem equipara sinais de fontes diferentes.

| Pergunta | Onde responder |
|---|---|
| Que sinais de postura e exposição estão visíveis neste escopo? | Visão geral, Rede, Dados e segredos, Workloads, IA |
| Conseguimos investigar? | Telemetria (cobertura, retenção e qualidade dos dados) |
| Quem é responsável? | Identidade, governança do Defender for Cloud e Governança |
| O que analisar primeiro? | Plano: achados por fonte com o sinal nativo de cada uma; a ordem de análise é decisão da equipe |

## Telas do laboratório

Capturas reais do portal em um ambiente de laboratório, com identificadores ocultos.

![Visão geral, seção Indicadores: 200 de 204 recursos sem tag de owner, 10 de 10 recursos dos serviços avaliados sem private endpoint e 4 de 4 workspaces com retenção abaixo de 90 dias.](media/asp-indicadores-pt-br.png)

![Plano, fonte Defender: linhas de evidência com o sinal nativo "Native Defender severity: High" destacado em vermelho; os IDs dos itens estão ocultos.](media/asp-plano-defender-pt-br.png)

## Usar o template no portal do Azure

1. Portal do Azure → **Monitor** → **Workbooks** → **Novo**.
2. Abra o **Editor Avançado** (`</>`), mantenha **Gallery Template**, substitua o conteúdo por um dos arquivos JSON e selecione **Aplicar**.
3. Escolha management group, subscriptions, período e, se necessário, o workspace.
4. Para manter o uso somente leitura, feche o workbook sem salvar. Salvar cria um recurso de workbook no Azure (operação de gravação) e não é necessário.

Acesso necessário: permissão de leitura nas subscriptions (Resource Graph) e no workspace (Logs). Alguns painéis dependem de tabelas, soluções ou funções que podem não existir no seu ambiente.

## Como interpretar os resultados

- **Configuração não é alcance nem tráfego.** Uma regra de NSG ou um papel atribuído mostra o que está configurado; confirmar alcance efetivo, uso e necessidade é parte da verificação.
- **Cada fonte tem o próprio sinal.** Severidade do Defender, impacto do Advisor e estado/efeito do Policy não são a mesma escala. Impacto do Advisor não é severidade. Não some nem equipare scores de fontes diferentes.
- **Ausência de dados não prova ausência de risco.** Resultado vazio, parcial, negado, bloqueado ou não executado é lacuna de cobertura, não "tudo certo".
- **Retrato atual.** O inventário reflete o momento da consulta, não uma série histórica.
- **Grade do portal ≠ ambiente completo.** Cada grade do Plano mostra até 1.000 linhas por fonte, ordenadas pela leitura e pelo sinal nativo (Defender por severidade, Advisor por impacto; RBAC e Configuração pelo critério do export). O resumo do Plano mostra o total de cada fonte. Para todas as linhas, use o exportador com `-Full`. Ordenar não é priorizar.
- Alguns painéis ARM leem só a primeira página da resposta. O custo no management group não é consultado por padrão.

## Opcional: exportador PowerShell

Requisitos: PowerShell 7.2+, módulo `Az.Accounts` e sessão já autenticada no tenant pretendido. O script não faz login, não pede dados e não troca o contexto. A autorização deve ser no escopo de **subscription**; leitura apenas em resource group não é suportada. Só são enviadas requisições de leitura.

Execute os comandos abaixo a partir da raiz do repositório (a pasta que contém `scripts/` e `workbooks/`). O script localiza os templates em `workbooks/` automaticamente. Se baixar os arquivos isoladamente, mantenha o script e os dois JSONs juntos em uma pasta; o script verifica primeiro a própria pasta. `-TemplatePath` continua aceitando um arquivo explícito. `-Execute` aceita só estes dois templates, conferidos por SHA-256 (cópias renomeadas são reconhecidas).

```powershell
Connect-AzAccount -Tenant '<id-do-tenant>'

# Autoteste offline (transporte simulado, sem chamadas ao Azure)
./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -SelfTest -Language pt-br

# Planejamento offline: inventário e estados previstos, sem chamadas ao Azure
./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -Language pt-br -SubscriptionId '<id-da-subscription>' -WorkspaceResourceId '<id-do-recurso-do-workspace>'

# Exportação somente leitura e completa para um único ZIP privado
./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -Execute -Full -Zip -IncludeOnDemand -Language pt-br `
  -TenantId '<id-do-tenant>' -ManagementGroupId '<id-do-management-group>' `
  -SubscriptionId '<id-da-subscription-1>','<id-da-subscription-2>' `
  -WorkspaceResourceId '<id-do-recurso-do-workspace>' -Period 7d `
  -OutputDirectory '<nova-pasta-privada>'
```

Escopo, volume e limites:

- `-TenantId` deve ser o do contexto atual; as subscriptions (1–50) devem pertencer a ele e estar sob `-ManagementGroupId`. O management group nunca amplia a lista de subscriptions.
- `-WorkspaceResourceId` é um ID de recurso completo por execução; sem ele, os painéis de Logs são ignorados.
- **`-Full` traz a saída completa.** Remove os limites próprios do exportador (linhas, páginas e métricas) e o limite de exibição da grade do workbook: o `| take 1000` final das consultas de Resource Graph e Logs não é enviado, e o Resource Graph devolve todas as linhas por paginação (`$skipToken`). As notas de cada entrada no `manifest.json` registram essa remoção. Outros operadores de linha (por exemplo, `top N by` de gráficos e cartões) mantêm o significado original. Não combina com `-MaxRows`/`-SampleRows`.
- **Limites do serviço continuam valendo.** Resource Graph devolve até 1.000 linhas por página (o exportador pagina até o fim). Logs não têm paginação nessa API: o resultado vai até o limite do serviço (500.000 linhas ou o tamanho máximo da resposta); se for atingido, a entrada fica `partial`.
- **Controle de 429.** As subscriptions vão juntas na mesma consulta do Resource Graph (não uma consulta por subscription). O exportador respeita os cabeçalhos de cota do Resource Graph (`x-ms-user-quota-remaining` e `x-ms-user-quota-resets-after`) e repete HTTP 429/503 até 5 vezes, respeitando `Retry-After` (até 60 segundos por espera). Persistindo o erro, a entrada fica `error-throttled` ou `partial`, nunca vazia.
- Padrões: `-MaxRows 1000`, `-MaxRequests 1500` (5000 com `-Full`), `-TimeoutSec 120`, `-SampleRows 0`, `-SelectionVariants 0`. Se o orçamento de requisições acabar, as entradas restantes ficam `skipped-budget`.
- Painéis que dependem de seleção ficam bloqueados, salvo com `-Override` ou `-SelectionVariants`. `-IncludeOnDemand` executa também os painéis sob demanda. Custo do management group só roda com `-AllowManagementGroupScope`.
- A saída fica local; caminhos UNC, OneDrive e clouddrive do Cloud Shell são recusados (no Cloud Shell é preciso `-AcknowledgeCloudShellStorage`). Confira `status.json`, `manifest.json` e `summary.csv`: estados como `empty`, `partial`, `denied`, `blocked-*` e `skipped-*` são informados separadamente.
- Para comparar com o portal, use o mesmo idioma, subscriptions, workspace, período e seleções. Com `-Full`, o export traz mais linhas que a grade do portal.

## Opcional: preparar o Excel offline

Roda sem login no Azure e sem rede, e só lê o ZIP. Valide antes em qualquer sistema; criar o `.xlsx` exige Windows com Excel desktop.

```powershell
./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -PrepareExcel -ValidateOnly -ZipPath '<nova-pasta-privada>/workbook-export.zip'
./scripts/Export-AzureWorkbookData-v1.0.2.ps1 -PrepareExcel -ZipPath '<nova-pasta-privada>/workbook-export.zip'
```

O resultado, `workbook-export-origens.xlsx` ao lado do ZIP (ou `-ExcelPath`), tem três planilhas só com texto:

- `Origem_Execucao`: todas as linhas do `summary.csv`;
- `Origem_Evidencias`: todas as linhas das nove fontes do Plano, com `ArquivoOrigem`;
- `Origem_Resumo`: total de linhas de cada fonte do Plano no ambiente, para conferir se as evidências estão completas.

Arquivos existentes nunca são sobrescritos. ZIPs dos exportadores 1.0.0 e 1.0.1 continuam aceitos. Nas coletas da 1.0.0, Defender, Advisor, Policy e Configuração podem ter parado em 1.000 linhas; `Origem_Resumo` mostra a diferença.

## Fluxo opcional: plano de verificação com o Copilot

Abra `workbook-export-origens.xlsx` no Excel com o Copilot (ou anexe ao Microsoft 365 Copilot) e use o prompt abaixo. O prompt não pede importação manual: tudo vem das três planilhas de origem. Revise o resultado antes de compartilhar. Se o Copilot não concluir (por exemplo, fica em "Thinking" sem criar as planilhas), pare, abra um chat novo e envie o prompt em duas mensagens: primeiro até o passo 3, acrescentando "Faça agora só os passos 1 a 3"; depois, "Agora faça os passos 4 a 8 com as mesmas regras".

````text
Objetivo: criar, neste mesmo arquivo, as planilhas Comece_Aqui, Plano, Cobertura e Reconciliacao a partir de Origem_Execucao, Origem_Evidencias e Origem_Resumo (exportação somente leitura do workbook "Azure — Postura de segurança e exposição"). Não altere as planilhas de origem. Use somente os dados deste arquivo. Escreva em português do Brasil, sem traduzir valores da fonte (por exemplo, "Assigned role: Owner", "Native Defender severity: High"). Leitura vem como "Observado", "Conferir" ou "Ver Defender".

O resultado é um roteiro de verificação, não uma avaliação: não comprova incidente, exploração, impacto, conformidade nem correção. Não crie nota, escala comum, ondas, prazos ou prioridade entre fontes. Cada fonte mantém o próprio sinal nativo: severidade do Defender, impacto do Advisor (não é severidade), estado e efeito do Policy.

1. Completude (faça primeiro e mostre no topo de Comece_Aqui)
- Conte as linhas de Origem_Evidencias por Fonte e compare com Origem_Resumo.Linhas. Correspondência: Configuration=Configuração, Network=Rede, Defender=Defender, Plans=Planos, RBAC=RBAC, Policy=Policy, Exemptions=Isenções, Advisor=Advisor, Guardrails=Guardrails.
- Se as evidências de uma fonte forem menos que o total, escreva "Amostra: X de Y linhas" para essa fonte e não use essa fonte para dizer o que é mais importante no ambiente; diga que é preciso exportar de novo com -Full (exportador 1.0.1 ou posterior). Se Origem_Resumo estiver vazia, escreva "Completude não verificável".
- Em Origem_Execucao, conte por state. "empty" é sucesso com zero linhas e não prova ausência; partial, denied, error-*, blocked-*, skipped-* e needs-selection são lacunas de cobertura. Liste quantas consultas de Logs não rodaram por falta de workspace.
- O período dos eventos não consta das evidências; ConsultaUTC é o horário da coleta.

2. Plano (uma linha por IdItem)
- Uma linha por IdItem de Origem_Evidencias, com todas as colunas de origem, mais: Frente, Encaminhamento, Verificação, Onde confirmar, Referência oficial, Evidência a devolver, Decisão, Prazo acordado, Evidência da validação (as três últimas vazias).
- Para o acompanhamento, use as colunas de origem Status, Responsavel e DataConclusao (Status = "A validar" quando vier vazio). Não crie colunas repetidas.
- Não inclua colunas que ficariam iguais em todas as linhas (por exemplo, grupo pai ou workload sem dado no export).

3. Encaminhamento (regras fixas, iguais para todas as assinaturas; sem limite de quantidade)
- Revisar primeiro:
  - RBAC com SinalFonte "Assigned role: Owner", "Assigned role: User Access Administrator" ou "Assigned role: Role Based Access Control Administrator", em qualquer escopo. Se não houver Owner, não escreva Owner.
  - Rede com Criterio contendo "management or data port" e NSG associado.
  - Defender com SinalFonte "Native Defender severity: Critical" ou "Native Defender severity: High".
- Revisar em lote:
  - RBAC com outros papéis (por exemplo, Contributor).
  - Rede com porta aberta para internet sem porta de administração ou dados; NSG sem associação (confirmar se continua sem uso).
  - Defender Medium e Low; Policy NonCompliant; Isenções; Configuração com Leitura "Observado" (tags e configurações de segurança, sem sinal nativo); Advisor de qualquer impacto e categoria que não seja Security; Planos e Guardrails com Leitura "Observado".
- Ver no Defender: Advisor com Leitura "Ver Defender" (categoria Security; pode repetir uma recomendação do Defender).
- Falta evidência para decidir: demais linhas com Leitura "Conferir" (inclui Planos com pricingTier=Free, Guardrails e Configuração com Leitura "Conferir", como locks).
- Cada linha recebe exatamente um encaminhamento. Se nenhuma regra se aplicar, use Revisar em lote e diga o motivo em "Por que abrir agora".
- Precedência: as regras específicas acima valem antes da regra de Leitura "Conferir"; por isso, NSG sem associação fica em Revisar em lote.
- Porta 443/HTTPS não é porta de administração. Auditoria (audit/auditIfNotExists) não bloqueia nada. Não deduza workload, criticidade ou ambiente pelo nome do recurso.

4. Comece_Aqui (roteiro por assinatura)
- Tabela com filtro por Assinatura. Uma linha por Assinatura + Frente + Encaminhamento + grupo, nesta ordem de frentes: Identidade, Rede, Defender, Policy, Isenções, Configuração, Advisor, Planos do Defender, Guardrails.
- Agrupe Defender por recomendação (o texto da Acao antes de ":"), com a severidade nativa e o número de recursos. Agrupe RBAC por papel e escopo (assinatura, grupo de recursos ou recurso). Agrupe Rede por NSG.
- Dentro de cada frente, ordene: Identidade por papel (Owner, User Access Administrator, Role Based Access Control Administrator, depois os demais) e por amplitude do escopo (assinatura, grupo de recursos, recurso); Defender por severidade (Critical, High, Medium, Low) e depois por número de recursos; Advisor por impacto (High, Medium, Low); Policy pelo nome da política e depois por número de recursos; demais frentes por nome. Nunca ordene valores de sinal em ordem alfabética. Número de recursos é contagem, não risco.
- Colunas: Assinatura, Escopo, Frente, Encaminhamento, Item ou grupo, Evidências no Plano, Sinal nativo, Por que abrir agora, Onde confirmar, Referência oficial, Evidência a devolver, Se confirmado, qual próximo passo avaliar, Como localizar no Plano.
- Calcule o texto de cada linha a partir das evidências dessa própria linha (contagens, papéis, portas, nomes). Nunca copie o texto de outra linha.
- Onde confirmar: caminho no portal (IAM do escopo; NSG › regras de entrada › regras de segurança efetivas na NIC ou sub-rede; Defender for Cloud › Recomendações; Policy › Conformidade; Advisor › Recomendações).
- Referência oficial: link nomeado a partir de ComoCorrigir. Se confirmado, qual próximo passo avaliar: use o texto de Acao (no Defender, a orientação de correção que vem depois de ":") e ComoCorrigir. Só escreva "sem orientação no export" quando Acao e ComoCorrigir estiverem vazios.
- Risco contextual do Defender não vem no export: escreva "Confirmar na fonte".

5. Cobertura
- Uma linha por consulta de Origem_Execucao com state, motivo, linhas retornadas e gravadas, sourceTruncated e clippedAfterFetch, mais a comparação de completude do passo 1. Totais por state.

6. Reconciliacao
- Conferência por IdItem exato nos dois sentidos (origem → Plano e Plano → origem): vazios, duplicados, sem destino, fora da origem. Mostre também evidências por Frente em Comece_Aqui × linhas no Plano e a completude do passo 1. Arquivo conciliado não significa ambiente coberto.

7. Determinismo
- Mesma entrada, mesma saída: use só as regras acima e ordene sempre por Assinatura, ordem fixa de Frente, Encaminhamento (Revisar primeiro, Ver no Defender, Revisar em lote, Falta evidência para decidir) e as ordens do passo 4; desempate por nome.

8. Limites
- Não envie e-mails, não crie tickets nem tarefas e não altere o Azure ou outro sistema.
- No chat, em até 8 linhas: completude por fonte, quantos itens em cada encaminhamento, principais lacunas e o que o plano não comprova.
````

**Próxima rodada:** depois das correções, exporte de novo com o mesmo escopo e `-Full` e rode o mesmo prompt. Compare por `IdItem`. Um item que sumiu só indica correção quando as duas coletas estão completas (`Origem_Resumo` igual às evidências), com as mesmas subscriptions e sem novas lacunas de cobertura; caso contrário, confirme na fonte.

## Uso de IA e revisão humana

O Microsoft 365 Copilot e o GitHub Copilot no Visual Studio Code ajudaram na elaboração das consultas do workbook, do exportador PowerShell e da documentação. O mantenedor revisou o trabalho. Os testes incluíram painéis selecionados em laboratório e o autoteste offline do exportador; não foram uma validação de ponta a ponta das duas versões de idioma.

O workbook do Azure Monitor usa consultas predefinidas e não executa IA generativa. O Copilot no Excel é uma etapa separada e opcional que gera um rascunho do roteiro de verificação. Confira o resultado na fonte antes de usá-lo. As ilustrações de divulgação geradas por IA não são capturas reais do produto. Este é um projeto pessoal, sem suporte ou endosso oficial.

Referências (não são declaração de conformidade): [Microsoft Responsible AI Standard v2](https://download.microsoft.com/download/40ddfca2-a33a-4d51-9ea9-d3c4137e988e/Microsoft-Responsible-AI-Standard-v2-General-Requirements-3.pdf) · [Responsible use of GitHub Copilot features](https://docs.github.com/copilot/responsible-use) · [Copilot in Excel FAQ](https://support.microsoft.com/en-au/excel/copilot/frequently-asked-questions-about-copilot-in-excel)

## Aviso legal

O workbook traz este aviso em **Visão geral → Referências → Aviso legal** (texto original em inglês):

> **Important – sample script disclaimer (Microsoft):** This sample script is not supported under any Microsoft standard support program or service. The sample script is provided AS IS without warranty of any kind. Microsoft further disclaims all implied warranties including, without limitation, any implied warranties of merchantability or of fitness for a particular purpose. The entire risk arising out of the use or performance of the sample scripts and documentation remains with you. In no event shall Microsoft, its authors, or anyone else involved in the creation, production, or delivery of the scripts be liable for any damages whatsoever (including, without limitation, damages for loss of business profits, business interruption, loss of business information, or other pecuniary loss) arising out of the use of or inability to use the sample scripts or documentation, even if Microsoft has been advised of the possibility of such damages. ([fonte](https://github.com/MicrosoftDocs/SupportArticles-docs/blob/main/support/includes/script-disclaimer.md))

Valide os resultados no seu ambiente antes de usá-los.
