# Azure — Postura de segurança e exposição (v1.0.0)

Workbook do Azure Monitor, somente leitura, para revisar postura de segurança e exposição nas subscriptions selecionadas e, opcionalmente, em um workspace do Log Analytics. Um exportador PowerShell opcional coleta os mesmos dados localmente e pode preparar um arquivo Excel só com texto. English: [README.md](README.md).

[![Implantar no Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Fazure-security-posture-and-exposure-v1.0.0-pt-br-azuredeploy.json)

> Este botão abre o portal do Azure. A implantação é opcional. Confirmá-la cria ou atualiza o recurso de workbook e exige permissão de gravação. As consultas do workbook são somente leitura, e a [configuração manual](#usar-o-template-no-portal-do-azure) continua disponível.

## Pacote

| Arquivo | Finalidade |
|---|---|
| [`azure-security-posture-and-exposure-workbook-v1.0.0-compact-pt-br.json`](../azure-security-posture-and-exposure-workbook-v1.0.0-compact-pt-br.json) | Template do workbook, português (Brasil) |
| [`azure-security-posture-and-exposure-workbook-v1.0.0-compact-en-us.json`](../azure-security-posture-and-exposure-workbook-v1.0.0-compact-en-us.json) | Template do workbook, inglês (EUA); mesmas consultas, painéis e escopo |
| [`Export-AzureWorkbookData-v1.0.0.ps1`](../../scripts/Export-AzureWorkbookData-v1.0.0.ps1) | Exportador opcional somente leitura e preparação offline do Excel |
| `README.md`, `README.pt-BR.md` | Este guia |

## O que o workbook mostra

- **Controles do topo:** Management group → Subscriptions → Período → Workspace (Logs).
- **Dois escopos independentes:** inventário e postura (Azure Resource Graph) usam as subscriptions selecionadas; Logs usam só o workspace e o Período selecionados e não herdam o filtro de subscriptions. O workspace pode estar em outra subscription.
- **Abas:** Visão geral, Governança, Telemetria, Identidade, Rede, Dados e segredos, Workloads, IA, DevSecOps, SecOps e, por último, **Plano**.
- **Orientações** é o único controle global (Off por padrão). Mostra ou oculta textos explicativos e não altera dados.
- **Plano** oferece nove fontes de evidência: Configuração, Rede, Defender, Planos, RBAC, Policy, Isenções, Advisor e Guardrails.
- O sinal nativo de cada fonte aparece sem conversão (severidade do Defender, impacto do Advisor, estado de conformidade e efeito do Policy). O workbook não acrescenta escala de prioridade própria.

## Usar o template no portal do Azure

1. Portal do Azure → **Monitor** → **Workbooks** → **Novo**.
2. Abra o **Editor Avançado** (`</>`), mantenha **Gallery Template**, substitua o conteúdo por um dos arquivos JSON e selecione **Aplicar**.
3. Escolha management group, subscriptions, período e, se necessário, o workspace.
4. Para manter o uso somente leitura, feche o workbook sem salvar. Salvar cria um recurso de workbook no Azure (operação de gravação) e não é necessário.

Acesso necessário: permissão de leitura nas subscriptions (Resource Graph) e no workspace (Logs). Alguns painéis dependem de tabelas, soluções ou funções que podem não existir no seu ambiente.

## Limites

- O inventário é um retrato atual, não medição histórica.
- Muitas grades mostram até 1.000 linhas; alguns painéis ARM leem só a primeira página da resposta.
- Resultado vazio, parcial, negado ou bloqueado não prova ausência.
- O custo no management group não é consultado por padrão.

## Opcional: exportador PowerShell

Requisitos: PowerShell 7.2+, módulo `Az.Accounts` e sessão já autenticada no tenant pretendido. O script não faz login, não pede dados e não troca o contexto. A autorização deve ser no escopo de **subscription**; leitura apenas em resource group não é suportada. Só são enviadas requisições de leitura.

Execute os comandos abaixo a partir da raiz do repositório (a pasta que contém `scripts/` e `workbooks/`). O script localiza os templates em `workbooks/` automaticamente. Se baixar os arquivos isoladamente, mantenha o script e os dois JSONs juntos em uma pasta; o script verifica primeiro a própria pasta. `-TemplatePath` continua aceitando um arquivo explícito. `-Execute` aceita só estes dois templates, conferidos por SHA-256 (cópias renomeadas são reconhecidas).

```powershell
Connect-AzAccount -Tenant '<id-do-tenant>'

# Autoteste offline (transporte simulado, sem chamadas ao Azure)
./scripts/Export-AzureWorkbookData-v1.0.0.ps1 -SelfTest -Language pt-br

# Planejamento offline: inventário e estados previstos, sem chamadas ao Azure
./scripts/Export-AzureWorkbookData-v1.0.0.ps1 -Language pt-br -SubscriptionId '<id-da-subscription>' -WorkspaceResourceId '<id-do-recurso-do-workspace>'

# Exportação somente leitura para um único ZIP privado
./scripts/Export-AzureWorkbookData-v1.0.0.ps1 -Execute -Full -Zip -IncludeOnDemand -Language pt-br `
  -TenantId '<id-do-tenant>' -ManagementGroupId '<id-do-management-group>' `
  -SubscriptionId '<id-da-subscription-1>','<id-da-subscription-2>' `
  -WorkspaceResourceId '<id-do-recurso-do-workspace>' -Period 7d `
  -OutputDirectory '<nova-pasta-privada>'
```

Escopo e padrões:

- `-TenantId` deve ser o do contexto atual; as subscriptions (1–50) devem pertencer a ele e estar sob `-ManagementGroupId`. O management group nunca amplia a lista de subscriptions.
- `-WorkspaceResourceId` é um ID de recurso completo por execução; sem ele, os painéis de Logs são ignorados.
- Padrões: `-MaxRows 1000`, `-MaxRequests 1500`, `-TimeoutSec 120`, `-SampleRows 0`, `-SelectionVariants 0`.
- `-Full` remove os limites próprios do exportador de linhas, páginas e métricas (não combina com `-MaxRows`/`-SampleRows`); limites das consultas do template e do serviço continuam.
- Painéis que dependem de seleção ficam bloqueados, salvo com `-Override` ou `-SelectionVariants`. `-IncludeOnDemand` executa também os painéis sob demanda. Custo do management group só roda com `-AllowManagementGroupScope`.
- A saída fica local; caminhos UNC, OneDrive e clouddrive do Cloud Shell são recusados (no Cloud Shell é preciso `-AcknowledgeCloudShellStorage`). Confira `status.json`, `manifest.json` e `summary.csv`: estados como `empty`, `partial`, `denied`, `blocked-*` e `skipped-*` são informados separadamente.
- Para comparar com o portal, use o mesmo idioma, subscriptions, workspace, período e seleções.

## Opcional: preparar o Excel offline

Roda sem login no Azure e sem rede, e só lê o ZIP. Valide antes em qualquer sistema; criar o `.xlsx` exige Windows com Excel desktop.

```powershell
./scripts/Export-AzureWorkbookData-v1.0.0.ps1 -PrepareExcel -ValidateOnly -ZipPath '<nova-pasta-privada>/workbook-export.zip'
./scripts/Export-AzureWorkbookData-v1.0.0.ps1 -PrepareExcel -ZipPath '<nova-pasta-privada>/workbook-export.zip'
```

O resultado, `workbook-export-origens.xlsx` ao lado do ZIP (ou `-ExcelPath`), tem duas planilhas só com texto: `Origem_Execucao` (todas as linhas do `summary.csv`) e `Origem_Evidencias` (todas as linhas das nove fontes do Plano, com `ArquivoOrigem`). Arquivos existentes nunca são sobrescritos.

## Fluxo opcional: plano de ação com o Copilot

Anexe `workbook-export-origens.xlsx` ao Microsoft 365 Copilot (ou abra no Excel com o Copilot) e use o prompt abaixo. Revise o resultado antes de compartilhar.

````text
Objetivo: montar uma única pasta de trabalho Excel de plano de ação a partir do arquivo anexado workbook-export-origens.xlsx, exportação somente leitura do workbook "Azure — Postura de segurança e exposição" v1.0.0. Use somente os dados deste arquivo.

1. Verificação das fontes (faça primeiro)
- Confirme que existem as planilhas Origem_Execucao e Origem_Evidencias e informe a quantidade de linhas de cada uma.
- Em Origem_Execucao, conte as linhas por state. Para as nove unidades do Plano (dados_configuracao, dados_rede, dados_defender, dados_planos, dados_rbac, dados_policy, dados_isencoes, dados_advisor, dados_guardrails), informe state, rowsReturned, rowsWritten, sourceTruncated e clippedAfterFetch.
- "empty" significa consulta bem-sucedida com zero linhas; não prova ausência. partial, denied, error-*, blocked-*, skipped-* e needs-selection são lacunas de cobertura, não resultados vazios.
- Se faltar uma planilha ou coluna necessária, pare e informe. Não deduza dados ausentes.

2. Sinais nativos
- Mantenha SinalFonte e os valores da fonte exatamente como exportados (severidade do Defender, impacto do Advisor, estado de conformidade e efeito do Policy, camada de preço dos Planos).
- Não crie notas, níveis de prioridade, ondas ou prazos, e não ordene entre fontes diferentes. Ordene dentro de cada Fonte pelo sinal nativo e depois por Subscription e Recurso.

3. Reconciliação de IDs
- Chave: IdItem. Preserve duplicatas: conte as ocorrências (Ocorrencias), mantenha a primeira linha e liste todos os ArquivoOrigem.
- Agrupe por Recurso normalizado (minúsculas, sem espaços nas pontas, sem "/" final) para mostrar recursos citados por mais de uma fonte, sem fundir os sinais.
- Linhas sem IdItem vão para uma lista separada. Nunca invente IDs.

4. Rotas para as equipes
- Use EquipeSugerida como exportada e mostre OwnerPelaTag ao lado quando houver. Deixe vazios como vazios e marque "a confirmar". Nunca invente responsáveis, nomes ou e-mails.

5. Exemplos de evidência (condicionais)
- Somente se houver linhas sobre TLS mínimo (Criterio, Evidencia ou Acao citando TLS), mostre até 3 exemplos com IdItem, Recurso e Evidencia copiados exatamente; caso contrário, escreva "Sem linhas de TLS nesta exportação".
- Somente se dados_rbac tiver linhas, mostre até 3 exemplos da mesma forma; caso contrário, escreva "Sem linhas de RBAC nesta exportação".
- Nunca crie valores, nomes de recursos ou contagens de exemplo.

6. Cobertura
- Toda conclusão se limita às subscriptions, ao workspace e ao período presentes na exportação. Se não estiverem visíveis no arquivo, diga isso em vez de presumir.

7. Saída (entrega única, sem duplicação)
- Uma nova pasta de trabalho com exatamente três planilhas:
  Cobertura: uma linha por unidade do Plano (unidade, state, linhas, indicadores de truncamento, observação) e totais por state.
  Plano: uma linha por IdItem distinto com IdItem, Fonte, SinalFonte, Leitura, Criterio, Acao, Recurso, Subscription, ResourceGroup, Servico, EquipeSugerida, OwnerPelaTag, ComoCorrigir, Ocorrencias, ArquivoOrigem, ConsultaUTC, Status, Responsavel, DataConclusao (mantenha as três últimas vazias para acompanhamento).
  Reconciliacao: recursos citados por várias fontes, linhas sem IdItem e lacunas de cobertura que afetam a interpretação.
- Não copie de novo as planilhas de origem; referencie as linhas por ArquivoOrigem.
- Não envie e-mails, não crie tickets ou tarefas, não publique mensagens e não altere o Azure nem qualquer outro sistema.

8. No chat, resuma em até 10 linhas: contagens, lacunas de cobertura e o que este plano não comprova.
````

## Aviso legal

O workbook traz este aviso em **Visão geral → Referências → Aviso legal** (texto original em inglês):

> **Important – sample script disclaimer (Microsoft):** This sample script is not supported under any Microsoft standard support program or service. The sample script is provided AS IS without warranty of any kind. Microsoft further disclaims all implied warranties including, without limitation, any implied warranties of merchantability or of fitness for a particular purpose. The entire risk arising out of the use or performance of the sample scripts and documentation remains with you. In no event shall Microsoft, its authors, or anyone else involved in the creation, production, or delivery of the scripts be liable for any damages whatsoever (including, without limitation, damages for loss of business profits, business interruption, loss of business information, or other pecuniary loss) arising out of the use of or inability to use the sample scripts or documentation, even if Microsoft has been advised of the possibility of such damages. ([fonte](https://github.com/MicrosoftDocs/SupportArticles-docs/blob/main/support/includes/script-disclaimer.md))

Valide os resultados no seu ambiente antes de usá-los.
