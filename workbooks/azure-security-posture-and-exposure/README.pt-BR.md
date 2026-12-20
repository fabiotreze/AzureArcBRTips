# Azure — Postura de segurança e exposição

> **Projeto pessoal e independente.** Este workbook não é produto nem documentação oficial da Microsoft e não tem endosso institucional. Veja o [aviso legal](../../DISCLAIMER.md#aviso-legal) e a [política de segurança](../../SECURITY.md#política-de-segurança).
>
> **Apoio de IA e revisão humana.** Ferramentas de IA auxiliaram na elaboração. O workbook executa consultas predefinidas sem IA generativa. A etapa opcional do Copilot no Excel é um uso separado de IA, sobre a sua própria exportação, e gera um rascunho que exige revisão humana e confirmação nas fontes oficiais (veja [Aviso, uso de IA e atribuições](#aviso-uso-de-ia-e-atribuições)). Mantenha privados os dados, as exportações e os diagnósticos do ambiente.
>
> **Escopo:** os achados são evidências para conferir na fonte; ausência de dados não prova ausência de exposição, e os resultados não certificam segurança nem conformidade.

**Versão atual: 1.0.4** · **Idiomas:** English / Português · **Modo:** consultas somente leitura. Implantar ou salvar cria ou atualiza um recurso de workbook, sem alterar os recursos avaliados ([permissões](#requisitos-e-permissões)).

[English](README.md) · [Português](README.pt-BR.md) · [Changelog](CHANGELOG.md) · [JSON do workbook](../azure-security-posture-and-exposure-workbook-v1.0.4-compact-pt-br.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Fazure-security-posture-and-exposure-v1.0.4-pt-br-azuredeploy.json)

Workbook do Azure Monitor para revisar a postura de segurança e a exposição nas assinaturas selecionadas e, opcionalmente, em um workspace do Log Analytics. O workbook executa consultas predefinidas, somente leitura. Um exportador PowerShell opcional coleta os mesmos dados em arquivos locais, prepara offline um arquivo Excel só com texto e apoia um roteiro de verificação opcional rascunhado com o Copilot no Excel.

**Método:** revisão de postura baseada em evidências, no ciclo de sustentação de postura da [metodologia Secure do Cloud Adoption Framework](https://learn.microsoft.com/pt-br/azure/cloud-adoption-framework/secure/overview) (acessado em 19/12/2026): avaliação recorrente, relatório baseado em evidências e remediação priorizada pelos responsáveis. Não calcula risco nem certifica conformidade.

## Pacote

| Arquivo | Finalidade |
|---|---|
| [`azure-security-posture-and-exposure-workbook-v1.0.4-compact-pt-br.json`](../azure-security-posture-and-exposure-workbook-v1.0.4-compact-pt-br.json) | Template do workbook, português (Brasil) |
| [`azure-security-posture-and-exposure-workbook-v1.0.4-compact-en-us.json`](../azure-security-posture-and-exposure-workbook-v1.0.4-compact-en-us.json) | Template do workbook, inglês (EUA); mesmas consultas, painéis e escopo |
| [`azure-security-posture-and-exposure-v1.0.4-pt-br-azuredeploy.json`](../../templates/azure-security-posture-and-exposure-v1.0.4-pt-br-azuredeploy.json) | Template ARM do botão em português (Brasil); contém o JSON PT-BR sem alteração |
| [`azure-security-posture-and-exposure-v1.0.4-en-us-azuredeploy.json`](../../templates/azure-security-posture-and-exposure-v1.0.4-en-us-azuredeploy.json) | Template ARM do botão em inglês (EUA); contém o JSON EN-US sem alteração |
| [`Export-AzureWorkbookData-v1.0.4.ps1`](../../scripts/Export-AzureWorkbookData-v1.0.4.ps1) | Exportador opcional somente leitura e preparação offline do Excel |
| [`New-ComparisonWorkbook-v1.0.4.ps1`](../../scripts/New-ComparisonWorkbook-v1.0.4.ps1) | Auxiliar local opcional que acrescenta a coleta anterior a um novo arquivo Excel para a etapa de comparação |
| `README.md`, `README.pt-BR.md`, [`CHANGELOG.md`](CHANGELOG.md), `media/` | Este guia, o histórico de versões e as capturas do laboratório |

As versões anteriores continuam no histórico do Git e no [changelog](CHANGELOG.md).

## O que o workbook responde

**O workbook é:** consolidador de dados · apoio à priorização da análise · roteiro de verificação · base de um programa de melhoria contínua. **Não é:** recomendação nem avaliação formal (veja [Interpretação](#interpretação)).

**O workbook NÃO substitui:** Microsoft Defender XDR · Microsoft Defender for Endpoint · Microsoft Defender for Identity · Microsoft Sentinel · centro de administração do Microsoft Entra · Azure DevOps · GitHub Advanced Security · ferramentas de resposta a incidentes · monitoramento do Active Directory local e do AD CS · ferramentas de postura de outras nuvens (AWS Security Hub, Oracle Cloud Guard).

| Pergunta | Onde responder |
|---|---|
| Que sinais de postura e exposição estão visíveis neste escopo? | Visão geral, Rede, Dados e segredos, Cargas de trabalho, IA |
| Conseguimos investigar? | Telemetria (cobertura, retenção e qualidade dos dados) |
| Quem é responsável? | Identidade, governança do Defender for Cloud e Governança |
| O que analisar primeiro? | Plano: achados por fonte com o sinal nativo de cada uma; a ordem de análise é decisão da equipe |

- **Controles do topo:** Grupo de gerenciamento → Assinaturas → Período → Workspace (Logs).
- **Dois escopos independentes:** inventário e postura (Azure Resource Graph) usam as assinaturas selecionadas; os Logs usam só o workspace e o Período selecionados e não herdam o filtro de assinaturas. O workspace pode estar em outra assinatura.
- **Abas:** Visão geral, Governança, Telemetria, Identidade, Rede, Dados e segredos, Cargas de trabalho, IA, DevSecOps, SecOps e, por último, **Plano**.
- **Orientações** é o único controle global (Off por padrão). Off mostra uma frase por aba; On mostra o posicionamento, a tabela de perguntas, as notas de cada painel e a ajuda ⓘ. Não altera dados. O workbook segue o tema do portal (para o tema escuro: **Configurações do portal → Aparência → Escuro**).
- **Plano** oferece nove fontes de evidência: Configuração, Rede, Defender, Planos, RBAC, Policy, Isenções, Advisor e Guardrails. O sinal nativo de cada fonte aparece sem conversão: severidade do Defender, impacto do Advisor, estado de conformidade e efeito do Policy. O workbook não cria escala de prioridade nem equipara sinais de fontes diferentes.
- **Modelo de referência:** cada sinal é lido com três referências da Microsoft, cada uma com um papel. [CAF / zonas de destino do Azure](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-areas): onde o controle se aplica e quem opera (plataforma compartilhada ou carga de trabalho; área de design). [Zero Trust / Security Adoption Framework](https://learn.microsoft.com/en-us/security/zero-trust/implement-overview): o que proteger e por quê (Identidade, Pontos de extremidade, Aplicativos, Dados, Infraestrutura, Rede, IA; DevSecOps e SecOps são disciplinas do SAF usadas na navegação, não pilares de tecnologia). [Microsoft cloud security benchmark](https://learn.microsoft.com/en-us/security/benchmark/azure/introduction): qual controle é verificado, só com correspondência direta; leitura parcial nunca é pontuação de conformidade. A Microsoft relaciona os pilares às áreas de design em [Incorporar práticas de Zero Trust na zona de destino](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-area/security-zero-trust). O modelo está em **Visão geral → Referências** e no fim de cada aba.
- **Como encontrar:** **Visão geral → Mapa de visibilidade → O que você quer verificar?** lista caminhos Aba → Seção (por exemplo, Telemetria → Log de atividades; Governança → Recomendações e benchmark (Defender); Cargas de trabalho → Cobertura do Defender). São caminhos em texto.

## Caminho guiado

**No portal (somente leitura):**

1. Confira [Requisitos e permissões](#requisitos-e-permissões) e obtenha autorização da organização responsável pelo ambiente.
2. Faça a [Importação](#importação) do JSON do seu idioma e feche sem salvar, ou implante com o botão acima se quiser um recurso de workbook salvo.
3. Selecione grupo de gerenciamento, assinaturas, período e, se necessário, o workspace. Ligue **Orientações** quando precisar das notas.
4. Leia a **Visão geral**, depois as abas e depois o **Plano**, seguindo a [Interpretação](#interpretação).
5. Confirme cada achado na fonte antes de qualquer mudança ([Validação](#validação)).

**Etapas offline opcionais (arquivos locais):**

6. [Etapa 1 — exportação somente leitura](#etapa-opcional-1--exportação-somente-leitura): autoteste, uma exportação com o workbook fechado e reexecução só das unidades incompletas.
7. [Etapa 2 — preparar o Excel offline](#etapa-opcional-2--preparar-o-excel-offline): valide o ZIP e grave `workbook-export-origens.xlsx`.
8. [Etapa 3 — roteiro de verificação com o Copilot no Excel](#etapa-opcional-3--roteiro-de-verificação-com-o-copilot-no-excel): só com autorização e conta organizacional aprovada; o resultado é um rascunho para revisão humana.
9. [Etapa 4 — comparar com a coleta anterior](#etapa-opcional-4--comparar-com-a-coleta-anterior): depois de uma nova coleta, acrescente a anterior como planilhas `Anterior_*` e deixe o Copilot criar `Comparacao` (nunca "Corrigido").
10. Revise com os responsáveis e faça a [próxima rodada](#próxima-rodada).

## Requisitos e permissões

Use o menor privilégio. Cada pessoa vê só o que as próprias funções permitem; falta de permissão aparece como resultado vazio, negado ou parcial, não como "sem achados".

| Etapa | O que é preciso | Fonte |
|---|---|---|
| Inventário e postura (Azure Resource Graph) | Pelo menos acesso de leitura (por exemplo, **Reader**) nas assinaturas selecionadas. O Resource Graph só devolve resultados das assinaturas que você pode ler. | [Permissões do Resource Graph](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/overview#permissions-in-azure-resource-graph) |
| Recomendações e alertas do Defender for Cloud | **Reader** ou **Security Reader** na assinatura. | [Funções do Defender for Cloud](https://learn.microsoft.com/pt-br/azure/defender-for-cloud/permissions) |
| Logs (workspace selecionado) | Leitura dos dados do workspace, por exemplo **Log Analytics Reader** no workspace. Tabelas protegidas (versão prévia) exigem concessão explícita; sem ela, as consultas não retornam dados e não dão erro. | [Gerenciar o acesso aos workspaces do Log Analytics](https://learn.microsoft.com/pt-br/azure/azure-monitor/logs/manage-access) |
| Painéis de custo | **Cost Management Reader** (ou Contributor) na assinatura; o custo do grupo de gerenciamento exige a função no grupo de gerenciamento. Em contratos EA, *AO view charges* precisa estar habilitado. | [Atribuir acesso aos dados do Cost Management](https://learn.microsoft.com/pt-br/azure/cost-management-billing/costs/assign-access-acm-data) |
| Abrir um workbook compartilhado salvo | `microsoft.insights/workbooks/read`, por exemplo **Workbook Reader**, mais as funções de dados acima. | [Controle de acesso dos workbooks](https://learn.microsoft.com/pt-br/azure/azure-monitor/visualize/workbooks-overview#access-control) · [Funções internas do Monitor](https://learn.microsoft.com/pt-br/azure/role-based-access-control/built-in-roles/monitor) |
| Salvar o workbook | `microsoft.insights/workbooks/write`, por exemplo **Workbook Contributor** ou **Monitoring Contributor** no grupo de recursos. | idem |
| Implantar com um botão | Gravação no recurso de workbook e todas as operações em `Microsoft.Resources/deployments` no grupo de recursos de destino (por exemplo, **Monitoring Contributor**, que inclui as duas). | [Botão Implantar no Azure](https://learn.microsoft.com/pt-br/azure/azure-resource-manager/templates/deploy-to-azure-button#prerequisites) |
| Exportador opcional | PowerShell 7.2+, módulo `Az.Accounts` e sessão já autenticada no locatário pretendido. As mesmas funções de leitura no escopo de **assinatura** (leitura só em grupo de recursos não é suportada), leitura no workspace e Cost Management Reader para os painéis de custo. | este guia |
| Preparação opcional do Excel | Sem login no Azure e sem rede. `-ValidateOnly` roda em qualquer sistema; criar o `.xlsx` exige Windows com Excel desktop. | este guia |
| Auxiliar de comparação opcional | Windows com Excel desktop; dois `.xlsx` criados pelo `-PrepareExcel`. Sem login no Azure e sem rede. | este guia |
| Copilot no Excel opcional | Licença elegível e acesso habilitado pela organização; autorização para esses dados; conta e serviço organizacionais aprovados para eles. | [Perguntas frequentes do Copilot no Excel](https://support.microsoft.com/pt-br/excel/copilot/frequently-asked-questions-about-copilot-in-excel) |

**Efeitos de cada etapa**

| Etapa | Efeito |
|---|---|
| Abrir o JSON e executar as consultas | Lê dados do Azure. Nada é salvo. |
| Salvar o workbook ou implantar com um botão | Cria ou atualiza um recurso `microsoft.insights/workbooks` (operação de gravação). As consultas continuam somente leitura. |
| `-SelfTest` do exportador | Sem chamadas ao Azure (transporte simulado). Grava na pasta atual uma pasta `wbexport-selftest-<hora UTC>` com dados simulados. |
| Planejamento do exportador (sem `-Execute`) | Sem chamadas ao Azure. Grava `plan.json` e `inventory.csv` na pasta de saída. |
| `-Execute` do exportador | Envia só requisições de leitura ao Azure e grava CSV, JSON, `manifest.json`, `status.json`, `summary.csv`, `rerun-incompletos.txt` e, com `-Zip`, `workbook-export.zip` em `-OutputDirectory`. |
| `-PrepareExcel -ValidateOnly` | Lê o ZIP. Não grava nada. |
| `-PrepareExcel` | Lê o ZIP e grava um novo `.xlsx` local. Nunca sobrescreve arquivos. |
| `New-ComparisonWorkbook-v1.0.4.ps1` | Lê os dois `.xlsx` (A só leitura, B só copiado) e grava um novo `comparacao-<data-hora>.xlsx` local ao lado de B. Nada é enviado ao Azure. |
| Copilot no Excel | Edita o arquivo Excel que você abrir (novas planilhas). Não altera o Azure. Alterações salvas ficam visíveis para quem tem acesso ao arquivo. |

**Custos.** O Resource Graph é um serviço gratuito, com limitação de requisições ([visão geral](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/overview#throttling)). O Azure Monitor não cobra consultas de logs, exceto em logs Basic e Auxiliary e em dados em retenção de longo prazo, cobrados por GB examinado; e cobra a recuperação de métricas pela API REST ([custo e uso do Azure Monitor](https://learn.microsoft.com/pt-br/azure/azure-monitor/fundamentals/cost-usage); [custo dos Logs](https://learn.microsoft.com/pt-br/azure/azure-monitor/logs/cost-logs)). O workbook e o exportador leem três itens de métricas. O Copilot no Excel exige licença própria. Confira os preços atuais para o seu ambiente antes de executar.

## Importação

1. Portal do Azure → **Monitor** → **Workbooks** → **Novo**.
2. Abra o **Editor Avançado** (`</>`), mantenha **Gallery Template**, substitua o conteúdo por um dos arquivos JSON e selecione **Aplicar**.
3. Escolha grupo de gerenciamento, assinaturas, período e, se necessário, o workspace.
4. Para manter o uso somente leitura, feche o workbook sem salvar. Salvar cria um recurso de workbook no Azure (operação de gravação) e não é necessário.

Alguns painéis dependem de tabelas, soluções ou funções que podem não existir no seu ambiente.

## Interpretação

- **Configuração não é alcance nem tráfego.** Uma regra de NSG ou uma atribuição de função mostra o que está configurado; confirmar alcance efetivo, uso e necessidade é parte da verificação.
- **Cada fonte tem o próprio sinal.** Severidade do Defender, impacto do Advisor e estado/efeito do Policy não são a mesma escala. Impacto do Advisor não é severidade. Não some nem equipare pontuações de fontes diferentes.
- **Estados.** *Lido* = a fonte respondeu; *Sem linhas observadas* = leitura bem-sucedida sem correspondências (não prova ausência); *Não verificado* = sem workspace, negado, falhou, bloqueado ou resultado que não distingue tabela ausente de falta de dados; *Parcial* = resultado incompleto da fonte; *Não aplicável* = painel oculto neste estado, seleção que o workbook não mostra ou fonte de seleção sem linha selecionável (por exemplo, nenhum cluster AKS); *Não coletado nesta execução* (`skipped-filtered` do exportador) = a unidade ficou fora do filtro `-Include`/`-Kind` dessa execução (por exemplo, a reexecução do `rerun-incompletos.txt`), não é falha nem zero. Leitura com limitação (HTTP 429), falha ou parcial é *Não verificado* ou *Parcial*, nunca zero. Propriedade desconhecida aparece como *Não determinado*, nunca como ligada ou desligada.
- **Retrato atual.** O inventário reflete o momento da consulta, não uma série histórica.
- **Cenário A/B/C** (Visão geral → Ambiente): A = Defender CSPM e Defender for Servers ligados; B = algum plano pago do Defender, mas não os dois; C = nenhum plano pago (só o Foundational CSPM gratuito). Mostra quais sinais do Defender podem existir, não é nota de segurança: em C, não ver caminhos de ataque, priorização de risco ou alertas de servidores significa que a fonte não está habilitada ([planos de CSPM](https://learn.microsoft.com/pt-br/azure/defender-for-cloud/concept-cloud-security-posture-management) · [Defender for Servers](https://learn.microsoft.com/pt-br/azure/defender-for-cloud/defender-for-servers-overview)).
- **Backup** só mostra OK quando há jobs observados na janela; caso contrário, "Sem jobs observados no escopo e período". O Resource Graph guarda cerca de 14 dias de jobs; zero numa fonte não é "sem backup".
- **Custo de IA "Mês anterior"** usa um intervalo Custom explícito (do primeiro ao último dia do mês anterior, UTC); mês atual e semana atual usam os presets do Cost Management.
- **Microsoft Graph** mostra "Requisições /content GET 2xx": requisições HTTP observadas, não prova de download concluído. A atividade de arquivos do **Microsoft 365** se limita a SharePoint e OneDrive.
- **Histórico de mudanças** (Resource Graph, retenção de 14 dias) usa um *Período efetivo* fixo (UTC), mostrado nos títulos: o Período ou 14 dias, o que for menor. Um resumo por dia antes de "Mudanças no período" filtra a lista e o total ao clicar num dia.
- **Log de atividades** tem três fontes separadas: o log de atividades do Azure lido ao vivo no ARM, os eventos `AzureActivity` no workspace selecionado e o histórico de alterações do Resource Graph (cerca de 14 dias). Sem eventos `AzureActivity` no período, os painéis do workspace mostram **Não verificado**, não "sem falhas".
- **Service Health** segue as [amostras do Resource Graph](https://learn.microsoft.com/pt-br/azure/service-health/resource-graph-samples) da Microsoft: avisos e manutenções planejadas contam como ativos enquanto o fim (`ImpactMitigationTime`) está no futuro; problemas de serviço enquanto `Status` é `Active`. Em avisos de saúde, o fim é o fim do aviso, não a data de aposentadoria (veja Aposentadorias de serviço do Advisor). Problemas emergentes não ficam ligados a assinaturas e não estão no Resource Graph: lista vazia não os descarta.
- **Atualidade do Resource Graph:** o Resource Graph tem consistência eventual; confirme no provedor do recurso antes de qualquer ação irreversível ([estratégia de consulta](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/choose-query-strategy)).

**Telas do laboratório.** Capturas reais do portal em um ambiente de laboratório, com identificadores ocultos. Foram feitas nos testes anteriores à publicação da v1.0.2, por isso alguns rótulos diferem da versão atual: na tela do Plano aparecem nomes de fonte em inglês e a leitura "Observed", que a versão atual mostra em português (por exemplo, "Isenções" e "Observado"), e textos como "subscriptions" e "tag" aparecem onde a versão atual usa "assinaturas" e "marca". Os números do laboratório são exemplos, não referência.

![Visão geral, Indicadores principais: tabela com Indicador, Valor, Fonte e Disponibilidade; por exemplo, "Recursos sem tag de owner: 200 de 204" e "Workspaces com retenção abaixo de 90 dias: 4 de 4".](media/asp-indicadores-pt-br.png)

![Plano, fonte Defender: blocos de linhas por fonte, o seletor Fonte da evidência e linhas de evidência com o sinal nativo "Native Defender severity: High" destacado em vermelho; os IDs dos itens estão desfocados.](media/asp-plano-defender-pt-br.png)

## Validação

**Valide o pacote antes de usar.**

- Revise o JSON, os templates ARM e o script antes de executá-los. Cada template ARM contém, sem alteração, o JSON do seu idioma; o `-Execute` aceita só os templates v1.0.4 revisados (e os pares publicados v1.0.3 e v1.0.2), conferidos por SHA-256 (cópias renomeadas são reconhecidas). `-Release` usa `1.0.4` por padrão; `-Release 1.0.3` ou `1.0.2` precisa desses JSONs ao lado do script ou em `workbooks/` (ou `-TemplatePath`).
- Execute o autoteste do exportador nos dois idiomas; ele deve terminar com `0 failed`.
- Teste primeiro fora de produção e, ao comparar o portal com uma exportação, use o mesmo idioma, assinaturas, workspace, período e seleções.
- Os dois templates ARM da v1.0.3 (EN-US e PT-BR; a v1.0.4 mantém a mesma estrutura de template) foram implantados com sucesso pelo Azure PowerShell num grupo de recursos de teste, embora o recurso de workbook seja maior que o 1 MB por definição de recurso que o Microsoft Learn recomenda como [boa prática](https://learn.microsoft.com/pt-br/azure/azure-resource-manager/templates/best-practices#template-limits). A implantação pelos botões usa os mesmos templates a partir do GitHub.

**Valide cada achado na fonte.** O workbook e a exportação apontam evidências; confirme-as no serviço dono do sinal (IAM do escopo; NSG › regras de entrada › regras de segurança efetivas na NIC ou sub-rede; Defender for Cloud › Recomendações; Policy › Conformidade; Advisor › Recomendações) e na documentação atual da Microsoft antes de qualquer mudança.

### Etapa opcional 1 — exportação somente leitura

Execute os comandos abaixo a partir da raiz do repositório (a pasta que contém `scripts/` e `workbooks/`). O script localiza os templates em `workbooks/` automaticamente. Se baixar os arquivos isoladamente, mantenha o script e os dois JSONs juntos em uma pasta; o script verifica primeiro a própria pasta. `-TemplatePath` continua aceitando um arquivo explícito. O script não faz login, não pede dados, não troca o contexto e só envia requisições de leitura.

**Como obter os IDs** (Az PowerShell, somente leitura, depois do `Connect-AzAccount`):

```powershell
(Get-AzContext).Tenant.Id                                   # ID do locatário
Get-AzManagementGroup | Select-Object Name, DisplayName     # ID do grupo de gerenciamento = Name; o ID do Tenant root group é o ID do locatário
Get-AzSubscription -TenantId '<id-do-locatario>' | Select-Object Name, Id, State
# ID do recurso do workspace do Log Analytics pelo nome, em todo o locatário (módulo Az.ResourceGraph)
Search-AzGraph -UseTenantScope -Query "resources | where type =~ 'microsoft.operationalinsights/workspaces' and name =~ '<nome-do-workspace>' | project id"
# Sem o Az.ResourceGraph: só a assinatura atual (Set-AzContext -Subscription '<id-da-assinatura>' muda só o seu contexto local)
Get-AzResource -ResourceType 'Microsoft.OperationalInsights/workspaces' -Name '<nome-do-workspace>' | Select-Object ResourceId
```

O ID do grupo de gerenciamento raiz é o mesmo valor do ID do locatário do Microsoft Entra ([grupos de gerenciamento](https://learn.microsoft.com/pt-br/azure/governance/management-groups/overview)).

```powershell
Connect-AzAccount -Tenant '<id-do-locatario>'

# Autoteste offline (transporte simulado, sem chamadas ao Azure)
./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -SelfTest -Language pt-br

# Planejamento offline: inventário e estados previstos, sem chamadas ao Azure
./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -Language pt-br -SubscriptionId '<id-da-assinatura>' -WorkspaceResourceId '<id-do-recurso-do-workspace>'

# Exportação somente leitura e completa para um único ZIP privado
./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -Execute -Full -Zip -IncludeOnDemand -Language pt-br `
  -TenantId '<id-do-locatario>' -ManagementGroupId '<id-do-grupo-de-gerenciamento>' `
  -SubscriptionId '<id-da-assinatura-1>','<id-da-assinatura-2>' `
  -WorkspaceResourceId '<id-do-recurso-do-workspace>' -Period 7d `
  -OutputDirectory '<nova-pasta-privada>'
```

**Cobertura máxima.** Acrescente `-SelectionVariants 5` ao mesmo comando para executar também os painéis que dependem de uma seleção (por exemplo, um cluster, uma conta de IA ou uma assinatura): o exportador escolhe até cinco valores da fonte de seleção e rotula essas entradas como variantes (`parity = variant`), não como a seleção do seu workbook.

```powershell
./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -Execute -Full -Zip -IncludeOnDemand -SelectionVariants 5 -Language pt-br `
  -TenantId '<id-do-locatario>' -ManagementGroupId '<id-do-grupo-de-gerenciamento>' `
  -SubscriptionId '<id-da-assinatura-1>','<id-da-assinatura-2>' `
  -WorkspaceResourceId '<id-do-recurso-do-workspace>' -Period 7d `
  -OutputDirectory '<nova-pasta-privada>'
```

#### Fluxo ponta a ponta

1. **Autoteste:** `./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -SelfTest -Language pt-br` (e `en-us`) deve terminar com `0 failed`.
2. **Uma exportação, com o workbook fechado:** `-Execute -Full -Zip` com `-TenantId`, `-ManagementGroupId`, `-SubscriptionId`, `-WorkspaceResourceId` e `-Period` grava `workbook-export.zip` em `-OutputDirectory`.
3. **Unidades incompletas:** execute o comando do `rerun-incompletos.txt` (ao lado do ZIP). Ele reexecuta só as unidades `error-throttled`, `error-service`, `error-timeout` e `partial` com `-Include`, numa pasta `-rerun-` separada; as demais aparecem ali como `skipped-filtered` (*Não coletado nesta execução*), então guarde o primeiro ZIP para elas. Um `partial` cuja única causa é uma tabela do Log Analytics que o workspace não tem (o `union isfuzzy` a ignorou) não é reexecutado: reexecutar não muda o resultado.
4. **Excel:** `-PrepareExcel -ValidateOnly -ZipPath <workbook-export.zip>` confere o ZIP em qualquer sistema, sem gravar arquivo; `-PrepareExcel -ZipPath <workbook-export.zip>` (Windows com Excel desktop) grava `workbook-export-origens.xlsx` com `Origem_Execucao`, `Origem_Evidencias` e `Origem_Resumo`.
5. **Copilot no Excel (opcional):** abra esse arquivo e cole o prompt da [Etapa 3](#etapa-opcional-3--roteiro-de-verificação-com-o-copilot-no-excel); ele pede ao Copilot que crie `Comece_Aqui`, `Plano`, `Cobertura` e `Reconciliacao` sem alterar as planilhas de origem. O Copilot no Excel pode deixar as referências oficiais como texto ("nome — URL") em vez de links clicáveis.
6. **Revisão com os responsáveis:** leia `Comece_Aqui`, `Plano`, `Cobertura` e `Reconciliacao`; preencha Decisão, Prazo acordado e Evidência da validação (e `Status`, `Responsavel`, `DataConclusao`) com cada responsável. Confirme na fonte antes de qualquer mudança: o Resource Graph tem consistência eventual.
7. **Próxima rodada:** nova exportação com o mesmo escopo; compare por `IdItem`. Item que sumiu é "Não observado nesta coleta" e só sugere correção quando as duas coletas estão completas, com as mesmas assinaturas e sem novas lacunas de cobertura.
8. **Opcional — comparar com a coleta anterior (Windows com Excel desktop):** veja a [Etapa 4](#etapa-opcional-4--comparar-com-a-coleta-anterior).

#### Como executar com menos interrupções

1. **Autoteste primeiro:** `./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -SelfTest -Language pt-br` (e `en-us`) roda offline, com transporte simulado, e deve terminar com `0 failed`.
2. **Uma execução principal, com o workbook fechado.** O portal e o exportador usam as mesmas cotas dos serviços: o Resource Graph conta consultas por usuário numa janela de tempo ([orientação sobre limitação](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/concepts/guidance-for-throttled-requests)); o Azure Resource Manager usa baldes de tokens por assinatura e entidade de segurança ([limites de solicitações](https://learn.microsoft.com/pt-br/azure/azure-resource-manager/management/request-limits-and-throttling)); os Logs e o log de atividades têm limites de requisições por usuário ([limites do Azure Monitor](https://learn.microsoft.com/pt-br/azure/azure-monitor/fundamentals/service-limits)); a Query API do Cost Management limita por unidades de processamento de consulta, com cotas por locatário ([limites](https://learn.microsoft.com/pt-br/azure/cost-management-billing/costs/manage-automation)). Não atualize o workbook, principalmente IA → Consumo e custo, enquanto o exportador coleta.
3. **O exportador espera sozinho quando há limitação.** As requisições são sequenciais. HTTP 429/503 têm no máximo 3 novas tentativas depois da espera pedida pelo serviço (`Retry-After`, `x-ms-user-quota-resets-after`, `x-ms-ratelimit-microsoft.costmanagement-*-retry-after` do Cost Management); 400/401/403/404 nunca são repetidos; erro de transporte tem uma nova tentativa; cada espera tem teto de 120 s e a execução gasta no máximo 900 s em esperas. As chamadas do Cost Management são espaçadas: pelo menos 3 s entre elas e 20 s no mesmo escopo quando o serviço não devolve cabeçalho de cota restante. A Microsoft documenta as cotas da Query API por locatário e os cabeçalhos `x-ms-ratelimit-microsoft.costmanagement-qpu-*` ([limites](https://learn.microsoft.com/pt-br/azure/cost-management-billing/costs/manage-automation)), não um espaçamento por chamada: esse espaçamento é uma heurística do exportador, não um valor da Microsoft. Requisição ainda limitada depois das tentativas fica registrada como `error-throttled` (Não verificado), nunca como zero.
4. **Reexecute só o que ficou incompleto.** Ao fim de uma execução `-Execute`, o `rerun-incompletos.txt` (ao lado do ZIP e dentro dele) traz o comando exato, com o mesmo escopo, período, idioma e opções mais `-Include`, para as unidades que terminaram `error-throttled`, `error-service`, `error-timeout` ou `partial`, e as fontes de seleção e totais de que dependem. `not-applicable-*` e `blocked-scope-widening` não são reexecutados, nem um `partial` causado só por tabelas do Log Analytics que o workspace não tem. No Log Analytics, o motivo (reason) diz por quê: a tabela ou coluna ausente é nomeada (`SEM0100`), e um parcial do `union isfuzzy` lista as tabelas ignoradas (lacuna de cobertura: o conector ou a solução não está habilitado nesse workspace).
5. **O histórico de mudanças vai até 14 dias** ([retenção](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/changes/resource-graph-changes)). O Resource Graph devolve no máximo 1.000 registros por página e continua com `$skipToken` ([trabalhar com grandes conjuntos de dados](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/concepts/work-with-data)); quando informa truncamento sem token, o exportador (com `-Full`) divide a mesma janela fixa por dia UTC, mescla, remove duplicatas e compara a contagem com o total do painel (`ok` se igual; senão `partial`).
6. **Custo recorrente ou grande:** use as exportações do Cost Management em vez de consultas sob demanda repetidas ([boas práticas](https://learn.microsoft.com/pt-br/azure/cost-management-billing/automate/usage-details-best-practices); [conjuntos pequenos sob demanda](https://learn.microsoft.com/pt-br/azure/cost-management-billing/automate/get-small-usage-datasets-on-demand)).

#### Escopo, volume e limites

- `-TenantId` deve ser o do contexto atual; as assinaturas (1–50) devem pertencer a ele e estar sob `-ManagementGroupId`. O grupo de gerenciamento nunca amplia a lista de assinaturas.
- `-WorkspaceResourceId` é um ID de recurso completo por execução; sem ele, os painéis de Logs são ignorados.
- **`-Full` traz a saída completa.** Remove os limites próprios do exportador (linhas, páginas e métricas) e o limite de exibição da grade do workbook: o `| take 1000` final das consultas de Resource Graph e Logs não é enviado, e o Resource Graph devolve todas as linhas por paginação (`$skipToken`). As notas de cada entrada no `manifest.json` registram essa remoção. Outros operadores de linha (por exemplo, `top N by` de gráficos e cartões) mantêm o significado original. Não combina com `-MaxRows`/`-SampleRows`.
- **Limites do serviço continuam valendo.** O Resource Graph devolve até 1.000 linhas por página (o exportador pagina até o fim). Os Logs não têm paginação nessa API: o resultado vai até o limite do serviço (500.000 linhas ou o tamanho máximo da resposta); se for atingido, a entrada fica `partial`. Os **Logs** são lidos da tabela `PrimaryResult` pelo nome da coluna; linha malformada vira erro e resultado parcial nunca conta como zero válido.
- **Tamanho do escopo.** O exportador nunca envia uma requisição do Resource Graph com mais de 1.000 assinaturas (`blocked-scope-too-large`) e marca como `partial` a resposta limitada às primeiras 10.000 assinaturas ([solução de problemas](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/troubleshoot/general); [limitação](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/concepts/guidance-for-throttled-requests)).
- Padrões: `-MaxRows 1000`, `-MaxRequests 1500` (5000 com `-Full`), `-TimeoutSec 120`, `-SampleRows 0`, `-SelectionVariants 0`. Se o orçamento de requisições acabar, as entradas restantes ficam `skipped-budget`.
- Painéis que dependem de seleção ficam bloqueados, salvo com `-Override` ou `-SelectionVariants`. `-IncludeOnDemand` executa também os painéis sob demanda. O custo do grupo de gerenciamento só roda com `-AllowManagementGroupScope`.
- A saída fica local; caminhos UNC, OneDrive e clouddrive do Cloud Shell são recusados (no Cloud Shell é preciso `-AcknowledgeCloudShellStorage`). Confira `status.json`, `manifest.json` e `summary.csv`: estados como `empty`, `partial`, `denied`, `blocked-*` e `skipped-*` são informados separadamente.
- **Neutralização de fórmulas no CSV.** Um CSV aberto direto numa planilha pode avaliar células como fórmula. Valores de CSV que começam com `=`, `+`, `-`, `@`, TAB, CR (ou as formas de largura total) ou apóstrofo recebem um apóstrofo no início; remova exatamente um para recuperar o valor. `data/*.json` mantêm os valores brutos e são a evidência de referência. Cada entrada do `manifest.json` registra `csvNeutralizedCells`, e `csvFormulaNeutralization` resume a regra e as contagens por arquivo. Por isso números negativos aparecem como texto no CSV; para análise, use o JSON ou o `-PrepareExcel`.
- Para comparar com o portal, use o mesmo idioma, assinaturas, workspace, período e seleções. Com `-Full`, a exportação traz mais linhas que a grade do portal.

### Etapa opcional 2 — preparar o Excel offline

Roda sem login no Azure e sem rede, e só lê o ZIP. Valide antes em qualquer sistema; criar o `.xlsx` exige Windows com Excel desktop.

```powershell
./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -PrepareExcel -ValidateOnly -ZipPath '<nova-pasta-privada>/workbook-export.zip'
./scripts/Export-AzureWorkbookData-v1.0.4.ps1 -PrepareExcel -ZipPath '<nova-pasta-privada>/workbook-export.zip'
```

O resultado, `workbook-export-origens.xlsx` ao lado do ZIP (ou `-ExcelPath`), tem três planilhas só com texto:

- `Origem_Execucao`: todas as linhas do `summary.csv`;
- `Origem_Evidencias`: todas as linhas das nove fontes do Plano, com `ArquivoOrigem`;
- `Origem_Resumo`: total de linhas de cada fonte do Plano no ambiente, para conferir se as evidências estão completas.

Arquivos existentes nunca são sobrescritos. ZIPs dos exportadores 1.0.0, 1.0.1 e 1.0.2 continuam aceitos. Nos ZIPs 1.0.3 e 1.0.4, o `-PrepareExcel` remove o prefixo de neutralização do CSV (e recusa valores fora desse formato) antes de gravar as células como texto; as três planilhas ficam com os valores brutos. O arquivo é salvo em cálculo automático; o Copilot no Excel só edita pastas de trabalho com as Opções de Cálculo em Automático. Nas coletas da 1.0.0, Defender, Advisor, Policy e Configuração podem ter parado em 1.000 linhas; `Origem_Resumo` mostra a diferença.

### Etapa opcional 3 — roteiro de verificação com o Copilot no Excel

**Antes de começar.** Esta etapa envia o conteúdo da exportação a um serviço de IA. Use-a só com autorização da organização responsável pelo ambiente e por esse tratamento, com conta organizacional e serviço do Copilot aprovados para esses dados, e mantenha o arquivo em um local aprovado pela organização. Não use contas pessoais nem serviços não aprovados. O Copilot pode errar; a Microsoft orienta revisar, editar e verificar tudo o que o Copilot cria antes de confiar no resultado, e alterações do Copilot salvas no arquivo ficam visíveis para quem tem acesso a ele ([perguntas frequentes do Copilot no Excel](https://support.microsoft.com/pt-br/excel/copilot/frequently-asked-questions-about-copilot-in-excel)).

Abra `workbook-export-origens.xlsx` no Excel com o Copilot e use o prompt abaixo. O prompt não pede importação manual: tudo vem das três planilhas de origem. O resultado é um **rascunho**: revise-o com os responsáveis e confirme cada item na fonte oficial antes de agir ou compartilhar. O Copilot no Excel pode deixar as referências oficiais como texto ("nome — URL") em vez de links clicáveis; copie a URL para abri-la. Se o Copilot não concluir (por exemplo, fica em "Thinking" sem criar as planilhas), pare, abra um chat novo e envie o prompt em duas mensagens: primeiro até o passo 3, acrescentando "Faça agora só os passos 1 a 3"; depois, "Agora faça os passos 4 a 8 com as mesmas regras".

````text
Objetivo: criar, neste mesmo arquivo, as planilhas Comece_Aqui, Plano, Cobertura e Reconciliacao a partir de Origem_Execucao, Origem_Evidencias e Origem_Resumo (exportação somente leitura do workbook "Azure — Postura de segurança e exposição"). Não altere as planilhas de origem. Use somente os dados deste arquivo. Escreva em português do Brasil, sem traduzir valores da fonte (por exemplo, "Assigned role: Owner", "Native Defender severity: High"). Leitura vem como "Observado", "Conferir" ou "Ver Defender". O arquivo vem do -PrepareExcel (exportador 1.0.3 ou posterior): os valores já estão sem o apóstrofo de neutralização de fórmulas do CSV; a evidência bruta é o JSON em data/*.json do ZIP. Não trate um apóstrofo inicial como dado.

O resultado é um roteiro de verificação, não uma avaliação: não comprova incidente, exploração, impacto, conformidade nem correção. Toda conclusão cita IdItem, ArquivoOrigem, a evidência (Evidencia ou SinalFonte), o escopo efetivo (Assinatura e Escopo/Recurso) e o estado da consulta; sem esses dados, escreva "Não verificado". Item que sumiu entre coletas é "Não observado nesta coleta", nunca "Corrigido". Não crie nota, escala comum, ondas, prazos ou prioridade entre fontes. Cada fonte mantém o próprio sinal nativo: severidade do Defender, impacto do Advisor (não é severidade), estado e efeito do Policy.

1. Completude (faça primeiro e mostre no topo de Comece_Aqui)
- Conte as linhas de Origem_Evidencias por Fonte e compare com Origem_Resumo.Linhas. Correspondência: Configuration=Configuração, Network=Rede, Defender=Defender, Plans=Planos, RBAC=RBAC, Policy=Policy, Exemptions=Isenções, Advisor=Advisor, Guardrails=Guardrails.
- Se as evidências de uma fonte forem menos que o total, escreva "Amostra: X de Y linhas" para essa fonte e não use essa fonte para dizer o que é mais importante no ambiente. Recomende exportar de novo com -Full (exportador 1.0.1 ou posterior) só quando a diferença vier de limite local do exportador (clippedAfterFetch = True ou coleta sem -Full); se vier de permissão, throttling, sourceTruncated do serviço, seleção ausente ou retenção, diga a causa e não recomende -Full. Se Origem_Resumo estiver vazia, escreva "Completude não verificável".
- Em Origem_Execucao, traduza cada state para um estado único: ok = "Lido" (quando reason começa com "split into", o histórico de mudanças foi lido em janelas diárias e bateu com o total: diga isso); empty = "Sem linhas observadas" (leitura bem-sucedida, não prova ausência); partial = "Parcial" (incompleto, nunca zero nem ausência; cite o motivo, por exemplo a diferença em relação ao total *_tot); not-applicable-selection, not-applicable-no-candidate, skipped-hidden-in-this-state e blocked-selection-required com variantes executadas = "Não aplicável" (seleção que o workbook não mostra ou nenhuma linha selecionável, como nenhum cluster AKS; não é falha nem zero); skipped-filtered = "Não coletado nesta execução (filtro -Include/-Kind)" (a unidade ficou fora do filtro -Include ou -Kind desta execução, por exemplo na reexecução do rerun-incompletos.txt; não é falha, zero nem ausência; para essa unidade, use uma coleta que a incluiu); error-throttled (HTTP 429 depois das esperas e novas tentativas do exportador), error-service e error-timeout (erro do serviço ou de transporte), denied, error-* (demais), blocked-* (demais), skipped-no-workspace, skipped-on-demand, skipped-budget, needs-selection e planned-runtime-dependent = "Não verificado" com o motivo (reason), nunca zero e nunca "nenhum encontrado". Diga que o rerun-incompletos.txt, ao lado do ZIP da exportação, reexecuta só as unidades com limitação, erro de serviço/transporte ou parciais. Quando o reason disser que uma tabela não existe neste workspace ("not found in this workspace" ou "tables not present in this workspace"), a fonte ou o conector não está habilitado ali: relate como lacuna de cobertura com o estado já definido (Não verificado ou Parcial) e não recomende reexecutar nem -Full (o rerun-incompletos.txt deixa esses parciais de fora). Liste quantas consultas de Logs não rodaram por falta de workspace.
- Reconciliação (IdItem e contagens batem) não é cobertura (o que a fonte conseguiu ler). Mostre as duas separadas.
- O período dos eventos não consta das evidências; ConsultaUTC é o horário da coleta.

2. Plano (uma linha por IdItem)
- Uma linha por IdItem de Origem_Evidencias, com todas as colunas de origem (inclusive ArquivoOrigem), mais: Frente, Área ALZ, Pilar Zero Trust, Família MCSB, Encaminhamento, Verificação, Onde confirmar, Referência oficial, Evidência a devolver, Decisão, Prazo acordado, Evidência da validação (as três últimas vazias).
- Modelo de referência por Fonte (fixo; não deduza pelo nome do recurso). Área ALZ = onde se aplica e quem opera; Pilar Zero Trust = o que proteger; Família MCSB = só quando a correspondência é direta, senão deixe vazio:
  - RBAC: Gerenciamento de identidade e acesso · Identidade · PA.
  - Rede: Topologia de rede e conectividade · Rede · NS.
  - Defender: Segurança · Conferir (depende do recurso) · vazio (o mapeamento do MCSB fica no Defender for Cloud).
  - Policy e Isenções: Governança · Visibilidade, automação e orquestração · vazio.
  - Configuração: Segurança · Conferir (depende do recurso) · vazio.
  - Planos: Segurança · Visibilidade, automação e orquestração · vazio.
  - Advisor: Gerenciamento · vazio · vazio.
  - Guardrails: Governança · Visibilidade, automação e orquestração · vazio.
  O modelo explica o sinal; não é pontuação de conformidade nem maturidade.
- Para o acompanhamento, use as colunas de origem Status, Responsavel e DataConclusao (Status = "A validar" quando vier vazio). Não crie colunas repetidas.
- Não inclua colunas que ficariam iguais em todas as linhas (por exemplo, grupo pai ou carga de trabalho sem dado no export).

3. Encaminhamento (regras fixas, iguais para todas as assinaturas; sem limite de quantidade)
- Revisar primeiro:
  - RBAC com SinalFonte "Assigned role: Owner", "Assigned role: User Access Administrator" ou "Assigned role: Role Based Access Control Administrator", em qualquer escopo. Se não houver Owner, não escreva Owner.
  - Rede com Criterio contendo "management or data port" e NSG associado.
  - Defender com SinalFonte "Native Defender severity: Critical" ou "Native Defender severity: High".
- Revisar em lote:
  - RBAC com outras funções (por exemplo, Contributor).
  - Rede com porta aberta para internet sem porta de administração ou dados; NSG sem associação (confirmar se continua sem uso).
  - Defender Medium e Low; Policy NonCompliant; Isenções; Configuração com Leitura "Observado" (marcas e configurações de segurança, sem sinal nativo); Advisor de qualquer impacto e categoria que não seja Security; Planos e Guardrails com Leitura "Observado".
- Ver no Defender: Advisor com Leitura "Ver Defender" (categoria Security; pode repetir uma recomendação do Defender).
- Falta evidência para decidir: demais linhas com Leitura "Conferir" (inclui Planos com pricingTier=Free, Guardrails e Configuração com Leitura "Conferir", como bloqueios).
- Cada linha recebe exatamente um encaminhamento. Se nenhuma regra se aplicar, use Revisar em lote e diga o motivo em "Por que abrir agora".
- Precedência: as regras específicas acima valem antes da regra de Leitura "Conferir"; por isso, NSG sem associação fica em Revisar em lote.
- Porta 443/HTTPS não é porta de administração. Auditoria (audit/auditIfNotExists) não bloqueia nada. Não deduza carga de trabalho, criticidade ou ambiente pelo nome do recurso.

4. Comece_Aqui (roteiro por assinatura)
- Tabela com filtro por Assinatura. Uma linha por Assinatura + Frente + Encaminhamento + grupo, nesta ordem de frentes: Identidade, Rede, Defender, Policy, Isenções, Configuração, Advisor, Planos do Defender, Guardrails.
- Agrupe Defender por recomendação (o texto da Acao antes de ":"), com a severidade nativa e o número de recursos. Agrupe RBAC por função e escopo (assinatura, grupo de recursos ou recurso). Agrupe Rede por NSG.
- Dentro de cada frente, ordene: Identidade por função (Owner, User Access Administrator, Role Based Access Control Administrator, depois os demais) e por amplitude do escopo (assinatura, grupo de recursos, recurso); Defender por severidade (Critical, High, Medium, Low) e depois por número de recursos; Advisor por impacto (High, Medium, Low); Policy pelo nome da política e depois por número de recursos; demais frentes por nome. Nunca ordene valores de sinal em ordem alfabética. Número de recursos é contagem, não risco.
- Colunas: Assinatura, Escopo, Frente, Área ALZ, Pilar Zero Trust, Encaminhamento, Item ou grupo, Evidências no Plano, Sinal nativo, Por que abrir agora, Onde confirmar, Referência oficial, Evidência a devolver, Se confirmado, qual próximo passo avaliar, Como localizar no Plano.
- Calcule o texto de cada linha a partir das evidências dessa própria linha (contagens, funções, portas, nomes). Nunca copie o texto de outra linha.
- Onde confirmar: caminho no portal (IAM do escopo; NSG › regras de entrada › regras de segurança efetivas na NIC ou sub-rede; Defender for Cloud › Recomendações; Policy › Conformidade; Advisor › Recomendações).
- Referência oficial: link nomeado a partir de ComoCorrigir. Se confirmado, qual próximo passo avaliar: use o texto de Acao (no Defender, a orientação de correção que vem depois de ":") e ComoCorrigir. Só escreva "sem orientação no export" quando Acao e ComoCorrigir estiverem vazios.
- Risco contextual do Defender não vem no export: escreva "Confirmar na fonte".

5. Cobertura
- Uma linha por consulta de Origem_Execucao com id, name, variant, state, Estado (Lido, Sem linhas observadas, Não verificado, Parcial, Não aplicável ou Não coletado nesta execução), motivo, linhas retornadas e gravadas, sourceTruncated e clippedAfterFetch, mais a comparação de completude do passo 1. Totais por Estado e por state. Toda contagem de estados (erros, parciais, tabelas ausentes, sob demanda, seleção) é calculada em Origem_Execucao por state e reason (por exemplo, unidades cujo reason contém "not found in this workspace" ou "tables not present in this workspace") e é igual aos números da Cobertura; nunca estime.

6. Reconciliacao
- Conferência por IdItem exato nos dois sentidos (origem → Plano e Plano → origem): vazios, duplicados, sem destino, fora da origem; ArquivoOrigem de cada linha deve existir na origem. Mostre também evidências por Frente em Comece_Aqui × linhas no Plano e a completude do passo 1. Arquivo conciliado não significa ambiente coberto.
- Comparação com a coleta anterior (opcional): só se existirem as planilhas Anterior_Execucao, Anterior_Evidencias e Anterior_Resumo (coleta anterior; Origem_* é a coleta atual). Não altere Origem_* nem Anterior_*. Crie a planilha Comparacao:
  1. No topo, confira e mostre: (a) as duas coletas completas (linhas de Anterior_Evidencias por Fonte = Anterior_Resumo.Linhas e o mesmo para Origem_*, com a correspondência do passo 1); (b) o mesmo escopo (mesmos valores de Subscription nas duas coletas); (c) sem novas lacunas de cobertura: unidades (name + variant) com state ok ou empty em Anterior_Execucao e outro state em Origem_Execucao; liste as demais mudanças de state só como informação. Conclusão, exatamente uma destas: "Comparação possível" (se (a), (b) e (c) passaram) ou "Comparação limitada" com o motivo (se algum falhar; então não sugira correção para nenhum item); não use outra expressão.
  2. Compare por IdItem exato nos dois sentidos: "Presente nas duas coletas", "Novo nesta coleta" (só em Origem_Evidencias) e "Não observado nesta coleta" (só em Anterior_Evidencias). Nunca escreva "Corrigido".
  3. Para "Não observado nesta coleta": "candidato a confirmar correção na fonte" só quando (a), (b) e (c) passaram; caso contrário, "Não verificado".
  4. Mostre contagens por Fonte e por situação e liste os itens "Novo nesta coleta" e "Não observado nesta coleta" com IdItem, Fonte, SinalFonte, Recurso e ArquivoOrigem.

7. Determinismo
- Mesma entrada, mesma saída: use só as regras acima e ordene sempre por Assinatura, ordem fixa de Frente, Encaminhamento (Revisar primeiro, Ver no Defender, Revisar em lote, Falta evidência para decidir) e as ordens do passo 4; desempate por nome.

8. Limites
- Não envie e-mails, não crie tickets nem tarefas e não altere o Azure ou outro sistema.
- Não altere Origem_Execucao, Origem_Evidencias nem Origem_Resumo, nem a coluna ArquivoOrigem.
- No chat, em até 8 linhas: completude por fonte, quantos itens em cada encaminhamento, estados de cobertura (Lido, Sem linhas observadas, Não verificado, Parcial, Não aplicável, Não coletado nesta execução), principais lacunas e o que o plano não comprova.
````

### Etapa opcional 4 — comparar com a coleta anterior

Use esta etapa depois de uma nova coleta (B) para compará-la com a anterior (A) por `IdItem`. Exige Windows com Excel desktop e as mesmas regras de autorização, conta e local da [Etapa 3](#etapa-opcional-3--roteiro-de-verificação-com-o-copilot-no-excel).

1. Exporte a coleta B como na [Etapa 1](#etapa-opcional-1--exportação-somente-leitura) (mesmo escopo e `-Full`) e execute `-PrepareExcel -ZipPath <workbook-export.zip de B>`.
2. Execute o auxiliar. Ele grava um novo `comparacao-<data-hora>.xlsx` ao lado de B: as três planilhas de origem de B mais as de A como `Anterior_Execucao`, `Anterior_Evidencias` e `Anterior_Resumo`. A e B não são alterados; o arquivo novo é salvo em cálculo automático.

```powershell
./scripts/New-ComparisonWorkbook-v1.0.4.ps1 -ExcelA '<A>/workbook-export-origens.xlsx' -ExcelB '<B>/workbook-export-origens.xlsx'
```

3. Salve o arquivo novo no local aprovado pela organização para esses dados (por exemplo, o OneDrive dela), abra-o no Excel com o Copilot e cole o mesmo prompt da Etapa 3.
4. O Copilot cria `Comparacao`. Primeiro confere se as duas coletas estão completas, com o mesmo escopo e sem novas lacunas de cobertura (conclusão: "Comparação possível" ou "Comparação limitada"); depois classifica cada `IdItem` como "Presente nas duas coletas", "Novo nesta coleta" ou "Não observado nesta coleta", nunca "Corrigido". Um item "Não observado" é só candidato a confirmar a correção na fonte.

### Próxima rodada

Depois das correções, exporte de novo com o mesmo escopo e `-Full` e rode o mesmo prompt. Compare por `IdItem`. Um item que sumiu é "Não observado nesta coleta". Só sugere correção quando as duas coletas estão completas (`Origem_Resumo` igual às evidências), com as mesmas assinaturas e sem novas lacunas de cobertura; caso contrário, confirme na fonte. Para que o Copilot faça essa comparação, use a [Etapa 4](#etapa-opcional-4--comparar-com-a-coleta-anterior).

## Documentação oficial

Documentação da Microsoft usada nas afirmações deste guia (conferida em 19/12/2026; os serviços mudam, então confira a versão atual):

- Método: [Cloud Adoption Framework — visão geral do Secure](https://learn.microsoft.com/pt-br/azure/cloud-adoption-framework/secure/overview)
- Workbooks: [visão geral e controle de acesso](https://learn.microsoft.com/pt-br/azure/azure-monitor/visualize/workbooks-overview) · [limites](https://learn.microsoft.com/pt-br/azure/azure-monitor/visualize/workbooks-limits) · [funções internas do Monitor](https://learn.microsoft.com/pt-br/azure/role-based-access-control/built-in-roles/monitor)
- Resource Graph: [visão geral](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/overview) · [orientação sobre limitação](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/concepts/guidance-for-throttled-requests) · [estratégia de consulta](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/choose-query-strategy)
- Logs do Azure Monitor: [gerenciar o acesso](https://learn.microsoft.com/pt-br/azure/azure-monitor/logs/manage-access) · [limites do serviço](https://learn.microsoft.com/pt-br/azure/azure-monitor/fundamentals/service-limits) · [custo e uso](https://learn.microsoft.com/pt-br/azure/azure-monitor/fundamentals/cost-usage) · [custo dos Logs](https://learn.microsoft.com/pt-br/azure/azure-monitor/logs/cost-logs)
- Defender for Cloud: [funções e permissões](https://learn.microsoft.com/pt-br/azure/defender-for-cloud/permissions)
- Cost Management: [atribuir acesso](https://learn.microsoft.com/pt-br/azure/cost-management-billing/costs/assign-access-acm-data) · [automação e limites](https://learn.microsoft.com/pt-br/azure/cost-management-billing/costs/manage-automation)
- Implantação: [botão Implantar no Azure](https://learn.microsoft.com/pt-br/azure/azure-resource-manager/templates/deploy-to-azure-button) · [limites de templates ARM](https://learn.microsoft.com/pt-br/azure/azure-resource-manager/templates/best-practices#template-limits)
- Copilot no Excel: [introdução](https://support.microsoft.com/pt-br/excel/copilot/get-started-with-copilot-in-excel) · [perguntas frequentes](https://support.microsoft.com/pt-br/excel/copilot/frequently-asked-questions-about-copilot-in-excel)

## Limites

- **Ausência de dados não comprova ausência de exposição.** Resultado vazio, parcial, negado, bloqueado ou não executado é lacuna de cobertura, não "tudo certo". Consultas a tabelas protegidas do Log Analytics não retornam dados, e não dão erro, quando falta acesso.
- **Os achados não certificam segurança nem conformidade** e não comprovam incidente, exploração, impacto ou correção. São evidências a confirmar na fonte.
- **Grade do portal ≠ ambiente completo.** Cada grade do Plano mostra até 1.000 linhas por fonte, ordenadas pela leitura e pelo sinal nativo (Defender por severidade, Advisor por impacto; RBAC e Configuração pelo critério da exportação). O resumo do Plano mostra o total de cada fonte. Para todas as linhas, use o exportador com `-Full`. Ordenar não é priorizar.
- Os workbooks limitam os resultados de consultas a 10.000, e o Resource Graph a 1.000 assinaturas por consulta ([limites dos workbooks](https://learn.microsoft.com/pt-br/azure/azure-monitor/visualize/workbooks-limits)).
- Alguns painéis ARM leem só a primeira página da resposta. O custo do grupo de gerenciamento não é consultado por padrão.
- Os dados do Resource Graph têm consistência eventual, e o histórico de mudanças cobre cerca de 14 dias; os Logs dependem do que o workspace selecionado recebe e retém.
- A cobertura depende dos serviços, conectores e soluções habilitados e das suas permissões; alguns painéis dependem de tabelas ou funções que podem não existir no seu ambiente.
- O roteiro do Copilot no Excel é um rascunho gerado por IA: pode ficar incompleto ou errado e exige revisão humana e confirmação nas fontes oficiais.

## Aviso, uso de IA e atribuições

**Projeto independente.** Projeto pessoal de Fabio Rodrigues Vieira Costa. Não representa a Microsoft nem o empregador do autor, não é produto nem documentação oficial da Microsoft e não tem endosso institucional. Fornecido conforme as licenças do repositório, sem garantia. Veja o [aviso legal](../../DISCLAIMER.md#aviso-legal).

**IA na elaboração.** O Microsoft 365 Copilot e o GitHub Copilot no Visual Studio Code ajudaram na elaboração das consultas do workbook, do exportador PowerShell e da documentação. O mantenedor revisou o trabalho. Os testes desta versão incluíram o autoteste offline do exportador nos dois idiomas, exportações somente leitura em laboratório e em outros ambientes autorizados, a validação offline do Excel, execuções do Copilot no Excel sobre uma exportação completa de laboratório (incluindo a comparação entre duas coletas) e a implantação dos dois templates ARM num grupo de recursos de teste; não foram uma validação de ponta a ponta de todos os painéis nos dois idiomas.

**IA na execução.** O workbook do Azure Monitor executa consultas predefinidas e não executa IA generativa. O Copilot no Excel é uma etapa separada e opcional, que você executa sobre a sua própria exportação e que gera um rascunho do roteiro de verificação; ele exige revisão humana e confirmação nas fontes oficiais antes de qualquer uso.

**Imagens.** As capturas em `media/` são capturas reais do portal em laboratório, com identificadores ocultos. Qualquer imagem gerada por IA sobre este projeto é uma ilustração, não uma captura do produto, e é identificada como tal.

**Proteção de dados.** Exportações, arquivos Excel e capturas de tela podem conter nomes de recursos, IDs, identidades e configurações. Mantenha-os privados e siga as regras de classificação, compartilhamento e retenção da organização. Use marcadores como `<id-do-locatario>` nos exemplos; nunca compartilhe credenciais, relatórios reais, identificadores do ambiente ou capturas não sanitizadas em issues, chats ou repositórios públicos. Trate dados do ambiente com IA só com autorização e por contas e serviços organizacionais aprovados para esses dados.

Referências (não são declaração de conformidade): [Microsoft Responsible AI Standard v2](https://download.microsoft.com/download/40ddfca2-a33a-4d51-9ea9-d3c4137e988e/Microsoft-Responsible-AI-Standard-v2-General-Requirements-3.pdf) · [Responsible use of GitHub Copilot features](https://docs.github.com/copilot/responsible-use) · [Perguntas frequentes do Copilot no Excel](https://support.microsoft.com/pt-br/excel/copilot/frequently-asked-questions-about-copilot-in-excel)

**Aviso de terceiros.** O workbook traz este aviso em **Visão geral → Referências → Aviso legal (script de exemplo da Microsoft)** (texto original em inglês):

> **Important – sample script disclaimer (Microsoft):** This sample script is not supported under any Microsoft standard support program or service. The sample script is provided AS IS without warranty of any kind. Microsoft further disclaims all implied warranties including, without limitation, any implied warranties of merchantability or of fitness for a particular purpose. The entire risk arising out of the use or performance of the sample scripts and documentation remains with you. In no event shall Microsoft, its authors, or anyone else involved in the creation, production, or delivery of the scripts be liable for any damages whatsoever (including, without limitation, damages for loss of business profits, business interruption, loss of business information, or other pecuniary loss) arising out of the use of or inability to use the sample scripts or documentation, even if Microsoft has been advised of the possibility of such damages. ([fonte](https://github.com/MicrosoftDocs/SupportArticles-docs/blob/main/support/includes/script-disclaimer.md))

Nomes de produtos e serviços da Microsoft são marcas de seus titulares. Valide os resultados no seu ambiente antes de usá-los.
