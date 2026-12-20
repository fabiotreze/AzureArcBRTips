# Azure — Postura de segurança e exposição

> **Projeto pessoal e independente.** Este workbook não é produto nem documentação oficial da Microsoft e não tem endosso institucional. Veja o [aviso legal](../../DISCLAIMER.md#aviso-legal) e a [política de segurança](../../SECURITY.md#política-de-segurança).
>
> **Apoio de IA e revisão humana.** Ferramentas de IA auxiliaram na elaboração. O workbook executa consultas predefinidas sem IA generativa. A etapa opcional do Copilot no Excel é um uso separado de IA, sobre a sua própria exportação, e gera um rascunho que exige revisão humana e confirmação nas fontes oficiais (veja [Aviso, uso de IA e atribuições](#aviso-uso-de-ia-e-atribuições)). Mantenha privados os dados, as exportações e os diagnósticos do ambiente.
>
> **Escopo:** os achados são evidências para conferir na fonte; ausência de dados não prova ausência de exposição, e os resultados não certificam segurança nem conformidade.

**Versão atual: 1.0.6** · **Idiomas:** English / Português · **Modo:** consultas somente leitura dos recursos avaliados. Implantar ou salvar cria ou atualiza um recurso de workbook; as consultas consomem cotas do Resource Graph, do Log Analytics e do Cost Management, e os arquivos exportados podem conter dados sensíveis ([permissões](#requisitos-e-permissões)).

[English](README.md) · [Português](README.pt-BR.md) · [Changelog](CHANGELOG.md) · [JSON do workbook](../azure-security-posture-and-exposure-workbook-v1.0.6-compact-pt-br.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Fazure-security-posture-and-exposure-v1.0.6-pt-br-azuredeploy.json)

Workbook do Azure Monitor que reúne, com consultas predefinidas somente leitura, os sinais de postura e exposição das assinaturas selecionadas e, opcionalmente, de um workspace do Log Analytics. **Método:** fluxo operacional próprio, inspirado em orientações da Microsoft (não são etapas oficiais): coletar evidências disponíveis → revisar cobertura, limites e recomendações das fontes → encaminhar aos responsáveis para análise e decisão → reavaliar quando apropriado (sem comparação automática). A [metodologia Secure do Cloud Adoption Framework](https://learn.microsoft.com/pt-br/azure/cloud-adoption-framework/secure/overview) recomenda avaliação recorrente, remediação priorizada e relatórios baseados em evidências; o workbook, o exportador e o Copilot não implementam integralmente o CAF, o Zero Trust nem o Microsoft cloud security benchmark, não calculam risco e não certificam conformidade.

## Pacote

| Arquivo | Finalidade |
|---|---|
| [`azure-security-posture-and-exposure-workbook-v1.0.6-compact-pt-br.json`](../azure-security-posture-and-exposure-workbook-v1.0.6-compact-pt-br.json) | Workbook PT-BR |
| [`azure-security-posture-and-exposure-workbook-v1.0.6-compact-en-us.json`](../azure-security-posture-and-exposure-workbook-v1.0.6-compact-en-us.json) | Workbook EN-US (mesmas consultas) |
| [`azure-security-posture-and-exposure-v1.0.6-pt-br-azuredeploy.json`](../../templates/azure-security-posture-and-exposure-v1.0.6-pt-br-azuredeploy.json) | Template ARM do botão PT-BR |
| [`azure-security-posture-and-exposure-v1.0.6-en-us-azuredeploy.json`](../../templates/azure-security-posture-and-exposure-v1.0.6-en-us-azuredeploy.json) | Template ARM do botão EN-US |
| [`Export-AzureWorkbookData-v1.0.6.ps1`](../../scripts/Export-AzureWorkbookData-v1.0.6.ps1) | Exportador somente leitura e preparação do Excel |

Histórico: [changelog](CHANGELOG.md).

## O que o workbook responde

| Pergunta | Onde responder |
|---|---|
| Que sinais de postura e exposição estão visíveis? | Visão geral, Rede, Dados e segredos, Cargas de trabalho, IA |
| Conseguimos investigar? | Telemetria (cobertura, retenção e qualidade dos dados) |
| Quem é responsável? | Identidade, Governança |
| Que evidência cada fonte traz? | Plano: nove fontes, cada uma com o sinal nativo; prioridade e decisão são dos responsáveis |

- **Dois escopos:** inventário e postura (Azure Resource Graph) usam as assinaturas selecionadas; os Logs usam só o workspace e o Período.
- **Modelo de referência:** [zonas de destino do CAF](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-areas) (quem opera), [Zero Trust](https://learn.microsoft.com/en-us/security/zero-trust/implement-overview) (o que proteger) e [Microsoft cloud security benchmark](https://learn.microsoft.com/en-us/security/benchmark/azure/overview-mcsb-v1) (qual controle, só famílias da versão GA; nunca pontuação de conformidade).
- **Não substitui** Microsoft Defender XDR, Microsoft Sentinel, o centro de administração do Microsoft Entra nem ferramentas de resposta a incidentes.

## Caminho rápido

1. **Importe ou implante:** **Monitor** → **Workbooks** → **Novo** → **Editor Avançado** (`</>`), mantenha **Gallery Template**, cole o JSON → **Aplicar**. Fechar sem salvar mantém o uso somente leitura; o botão **Deploy to Azure** cria um recurso salvo.
2. **Escolha o escopo:** Grupo de gerenciamento → Assinaturas → Período → Workspace.
3. **Leia a Visão geral:** Cenário A/B/C e **Mapa de visibilidade → O que você quer verificar?**
4. **Siga uma aba e depois o Plano**, com a [Interpretação](#interpretação). Ligue **Orientações** para ver as notas dos painéis.
5. **Confirme na fonte** antes de mudar algo: IAM; NSG › regras de segurança efetivas; Defender for Cloud, Policy ou Advisor.

## Requisitos e permissões

| Uso | Mínimo necessário | Fonte |
|---|---|---|
| Inventário e postura | **Reader** nas assinaturas | [Resource Graph](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/overview#permissions-in-azure-resource-graph) |
| Defender for Cloud | **Reader** ou **Security Reader** | [Funções](https://learn.microsoft.com/pt-br/azure/defender-for-cloud/permissions) |
| Logs | **Log Analytics Reader**; tabelas protegidas exigem concessão explícita | [Acesso](https://learn.microsoft.com/pt-br/azure/azure-monitor/logs/manage-access) |
| Custo | **Cost Management Reader**; em EA, *AO view charges* habilitado | [Cost Management](https://learn.microsoft.com/pt-br/azure/cost-management-billing/costs/assign-access-acm-data) |
| Abrir workbook salvo | **Workbook Reader** | [Workbooks](https://learn.microsoft.com/pt-br/azure/azure-monitor/visualize/workbooks-overview#access-control) |
| Salvar / implantar | **Workbook Contributor** ou **Monitoring Contributor** / **Monitoring Contributor** (inclui `Microsoft.Resources/deployments`) no grupo de recursos | [Botão](https://learn.microsoft.com/pt-br/azure/azure-resource-manager/templates/deploy-to-azure-button#prerequisites) |
| Exportador | `pwsh` (versão mínima no `#Requires` do script), `Az.Accounts`; funções no escopo de assinatura (só grupo de recursos não é suportado) | — |
| Excel | Windows com Excel desktop; sem login nem rede | — |
| Copilot no Excel | Licença, autorização e conta organizacional aprovada | [Perguntas frequentes](https://support.microsoft.com/pt-br/excel/copilot/frequently-asked-questions-about-copilot-in-excel) |

Falta de permissão aparece como vazio, negado ou parcial, não como "sem achados". As consultas leem os recursos avaliados. Salvar ou implantar cria ou atualiza um recurso de workbook; as demais etapas leem o Azure ou gravam arquivos locais novos. As consultas consomem cotas do Resource Graph, do Log Analytics e do Cost Management, compartilhadas com o portal, e os arquivos exportados podem conter dados sensíveis. Consultas a logs Basic/Auxiliary e à retenção de longo prazo e a leitura de métricas pela API REST são cobradas ([custo e uso](https://learn.microsoft.com/pt-br/azure/azure-monitor/fundamentals/cost-usage)).

<a name="como-interpretar-os-resultados"></a>

## Interpretação

- **Ausência de dados não prova ausência de exposição.** Vazio, negado, bloqueado ou parcial é lacuna de cobertura. Tabela ausente no workspace = conector ou solução não habilitado: lacuna de cobertura, não zero.
- **Cada fonte tem o próprio sinal** (severidade do Defender, impacto do Advisor, estado/efeito do Policy); não some nem equipare. Configuração não é alcance efetivo.
- **Estados:** *Lido* · *Sem linhas observadas* (não prova ausência) · *Não verificado* (sem workspace, negado, falhou ou limitado) · *Parcial* · *Não aplicável* (sem seleção possível) · *Não coletado nesta execução* (fora do filtro `-Include`/`-Kind`). Nenhum é zero.
- **Cenário A/B/C:** A = Defender CSPM e Defender for Servers; B = algum plano pago, mas não os dois; C = nenhum plano pago, só Foundational CSPM ([planos de CSPM](https://learn.microsoft.com/pt-br/azure/defender-for-cloud/concept-cloud-security-posture-management)). Descreve a disponibilidade de dados do Defender; não é nota.
- **Retrato atual:** o Resource Graph tem consistência eventual e guarda cerca de 14 dias de mudanças e jobs de backup. Sem `AzureActivity`, os painéis do workspace mostram **Não verificado**.
- **Painéis:** zero jobs de backup não é "sem backup"; requisições do Microsoft Graph não provam download concluído; Service Health vazio não descarta problemas emergentes.
- **Ideal** = referência inicial para revisão; confirme na documentação do Microsoft Learn antes de decidir.

![Visão geral, Indicadores principais (laboratório, versão anterior).](media/asp-indicadores-pt-br.png)

![Plano, fonte Defender, com o sinal nativo destacado (laboratório, IDs desfocados).](media/asp-plano-defender-pt-br.png)

## Etapas opcionais (arquivos locais)

**exportar → preparar o Excel → resumo no Copilot.** Uma coleta por execução: o `manifest.json` registra o escopo, a data e hora (UTC) e o estado de cada consulta; o projeto não compara coletas. Execute da raiz do repositório; o script não faz login. O exportador confere o SHA-256 dos bytes do JSON do workbook como está no disco: use um clone feito com o `.gitattributes` do repositório (fim de linha LF) ou os arquivos baixados do GitHub; um clone antigo convertido para CRLF não passa nessa conferência.

### 0. Sessão e IDs

```powershell
Connect-AzAccount -Tenant '<id-do-locatario>'
(Get-AzContext).Tenant.Id                                     # ID do locatário
Get-AzManagementGroup | Select-Object Name, DisplayName       # ID do grupo = Name (raiz = ID do locatário)
Get-AzSubscription -TenantId '<id-do-locatario>' | Select-Object Name, Id, State
# ID do workspace em todo o locatário (módulo Az.ResourceGraph)
Search-AzGraph -UseTenantScope -Query "resources | where type =~ 'microsoft.operationalinsights/workspaces' and name =~ '<nome-do-workspace>' | project id"
# Alternativa sem Az.ResourceGraph: só a assinatura atual
Get-AzResource -ResourceType 'Microsoft.OperationalInsights/workspaces' -Name '<nome-do-workspace>' | Select-Object ResourceId
```

### 1. Exportar (somente leitura)

**O que faz:** autoteste offline e uma coleta com `-Full` (sem os limites do exportador), só com leituras. Feche o workbook no portal durante a coleta.

```powershell
./scripts/Export-AzureWorkbookData-v1.0.6.ps1 -SelfTest -Language pt-br

./scripts/Export-AzureWorkbookData-v1.0.6.ps1 -Execute -Full -Zip -IncludeOnDemand -Language pt-br `
  -TenantId '<id-do-locatario>' -ManagementGroupId '<id-do-grupo-de-gerenciamento>' `
  -SubscriptionId '<id-da-assinatura-1>','<id-da-assinatura-2>' `
  -WorkspaceResourceId '<id-do-recurso-do-workspace>' -Period 7d `
  -OutputDirectory '<nova-pasta-privada>'
```

**Cobertura máxima:** acrescente `-SelectionVariants 5` (painéis que dependem de seleção).

**O que você obtém:** `workbook-export.zip` (`summary.csv`, `manifest.json`, `status.json`, `data/*.json`) e `rerun-incompletos.txt` em `<nova-pasta-privada>`.

**Conferir:** `SelfTest: 147 passed, 0 failed.` (repita com `-Language en-us`); a coleta mostra `Final ZIP (private): …`. Havendo unidades `error-throttled`, `error-service`, `error-timeout` ou `partial`, execute o comando do `rerun-incompletos.txt` (pasta `-rerun-` separada) e guarde o primeiro ZIP.

### 2. Preparar o Excel (offline)

**O que faz:** valida o ZIP (qualquer sistema) e grava um Excel só com texto (Windows com Excel desktop).

```powershell
./scripts/Export-AzureWorkbookData-v1.0.6.ps1 -PrepareExcel -ValidateOnly -ZipPath '<nova-pasta-privada>/workbook-export.zip'
./scripts/Export-AzureWorkbookData-v1.0.6.ps1 -PrepareExcel -ZipPath '<nova-pasta-privada>/workbook-export.zip'
```

**O que você obtém:** `workbook-export-origens.xlsx` ao lado do ZIP, com `Origem_Execucao` (linhas do `summary.csv`), `Origem_Evidencias` (nove fontes do Plano) e `Origem_Resumo` (total por fonte).

**Conferir:** `Validation passed (-ValidateOnly). No workbook was created.`; depois `ZIP unchanged, SHA-256 …`.

### 3. Resumo das evidências com o Copilot no Excel

**O que faz:** o Copilot cria `Resumo_Coleta`, `Evidencias_Fonte`, `Lacunas` e `Questoes` sem alterar `Origem_*`: resume só as evidências da pasta, por fonte, com estados e severidades nativos como exportados e a origem de cada afirmação. Não atribui prioridade, risco nem nota. Envia os dados a um serviço de IA: só com autorização, conta organizacional e local aprovados. Abra `workbook-export-origens.xlsx` no Excel e cole:

<details>
<summary>Prompt para colar no Copilot no Excel</summary>

````text
Atue como assistente de análise de evidências de postura do Azure. Use somente esta pasta de trabalho, gerada pelo exportador somente leitura do workbook "Azure — Postura de segurança e exposição" (uma coleta). O objetivo é organizar as evidências para revisão humana, não fazer avaliação de segurança, calcular risco ou certificar conformidade. O resultado é um rascunho e pode variar entre execuções.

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

</details>

**O que você obtém:** um **rascunho** para revisão humana. Prioridade e remediação são decisões dos responsáveis (criticidade do negócio, exposição, contexto, controles compensatórios), dados que o projeto não tem.

**Conferir:** as contagens de `Resumo_Coleta` são fórmulas que apontam para `Origem_*`; confira-as antes de usar. A resposta pode variar entre execuções. Se o Copilot não concluir, abra um chat novo e peça uma seção por vez (A a E).

### Parâmetros e opções

| Parâmetro | Uso |
|---|---|
| `-Language` | `pt-br` ou `en-us`, o mesmo idioma do workbook. |
| `-SubscriptionId` | 1–50 assinaturas do locatário atual, sob `-ManagementGroupId` (que nunca amplia a lista). |
| `-WorkspaceResourceId`, `-Period` | Um ID completo por execução (sem ele, os Logs são ignorados); período padrão `7d`. |
| `-OutputDirectory` | Pasta local nova; UNC, OneDrive e clouddrive são recusados (Cloud Shell: `-AcknowledgeCloudShellStorage`). |
| sem `-Execute` | Planejamento offline (`plan.json`, `inventory.csv`). |
| `-Full` | Sem limites do exportador nem `\| take 1000`; não combina com `-MaxRows`/`-SampleRows`. |
| `-Zip`, `-IncludeOnDemand` | Um único ZIP; inclui painéis sob demanda. |
| `-SelectionVariants 0–5`, `-Override` | Painéis que dependem de seleção. |
| `-AllowManagementGroupScope` | Custo do grupo de gerenciamento. |
| `-Include`, `-Kind` | Filtram unidades; o resto fica `skipped-filtered`. |
| `-MaxRequests` | Padrão `1500` (`5000` com `-Full`); excedido gera `skipped-budget`. |
| `-Release`, `-TemplatePath` | Só templates revisados (SHA-256). |
| `-ExcelPath` | Nome do `.xlsx` (etapa 2); arquivos existentes nunca são sobrescritos. |

<details>
<summary>Limitação e volume</summary>

- O portal e o exportador compartilham cotas ([Resource Graph](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/concepts/guidance-for-throttled-requests), [Logs](https://learn.microsoft.com/pt-br/azure/azure-monitor/fundamentals/service-limits)).
- HTTP 429/503: até 3 novas tentativas após a espera pedida pelo serviço; 400/401/403/404 nunca. Teto de 120 s por espera e 900 s por execução. Persistindo, `error-throttled`, nunca zero.
- O `rerun-incompletos.txt` deixa de fora `not-applicable-*`, `blocked-scope-widening` e parciais causados só por tabela ausente no workspace (reexecutar não muda o resultado).
- Requisição do Resource Graph com mais de 1.000 assinaturas não é enviada (`blocked-scope-too-large`).
- Os Logs vão até 500.000 linhas; depois, `partial`.
- No CSV, valores iniciados por `=`, `+`, `-` ou `@` recebem um apóstrofo; `data/*.json` guardam o valor bruto.

</details>

## Recursos em preview

Recursos em preview podem mudar ou ser retirados. O workbook não é atualizado automaticamente: confira o status a cada revisão.

| Item | Onde é usado no workbook | Fonte | Verificado em |
|---|---|---|---|
| API Health Reports do Defender for Cloud (`2023-05-01-preview`) | Cargas de trabalho → Cobertura do Defender (relatórios de saúde) | [Health Reports - List](https://learn.microsoft.com/en-us/rest/api/defenderforcloud-composite/health-reports/list?view=rest-defenderforcloud-composite-preview) | 2026-12-20 |
| API Security Contacts (`2023-12-01-preview`) | Governança → Recomendações e benchmark (Defender), contatos de segurança | [Security Contacts - List](https://learn.microsoft.com/en-us/rest/api/defenderforcloud-composite/security-contacts/list?view=rest-defenderforcloud-composite-preview) | 2026-12-20 |
| API Diagnostic Settings (`2021-05-01-preview`) | Telemetria → Auditoria do Key Vault (cofre escolhido) | [Diagnostic Settings - List](https://learn.microsoft.com/en-us/rest/api/monitor/diagnostic-settings/list?view=rest-monitor-2021-05-01-preview) | 2026-12-20 |
| Microsoft cloud security benchmark v2 (iniciativa e família `AI`) | Governança → Azure Policy (iniciativas recomendadas) e Recomendações e benchmark (Defender), famílias | [MCSB v2 (preview)](https://learn.microsoft.com/en-us/security/benchmark/azure/overview) | 2026-12-20 |
| Relatar um impacto (Service Health) | Citado em Governança → Ciclo de vida (ação fora do workbook) | [Report an impact](https://learn.microsoft.com/en-us/azure/service-health/report-issue) | 2026-12-20 |
| Pasta de trabalho DevOps Security do Defender for Cloud | Citada em Visão geral → Referências (onde confirmar) | [Workbooks do Defender for Cloud](https://learn.microsoft.com/en-us/azure/defender-for-cloud/custom-dashboards-azure-workbooks) | 2026-12-20 |

No workbook, esses itens aparecem com “Preview (verificado em 2026-12-20)”. As famílias citadas nos textos são as da versão GA do benchmark ([MCSB v1](https://learn.microsoft.com/en-us/security/benchmark/azure/overview-mcsb-v1)).

## Documentação oficial

- [Workbooks](https://learn.microsoft.com/pt-br/azure/azure-monitor/visualize/workbooks-overview) · [limites](https://learn.microsoft.com/pt-br/azure/azure-monitor/visualize/workbooks-limits)
- [Resource Graph](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/overview) · [estratégia de consulta](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/choose-query-strategy)
- [Grupos de gerenciamento](https://learn.microsoft.com/pt-br/azure/governance/management-groups/overview)
- [CAF — Secure](https://learn.microsoft.com/pt-br/azure/cloud-adoption-framework/secure/overview) · [priorização de risco do Defender for Cloud](https://learn.microsoft.com/pt-br/azure/defender-for-cloud/risk-prioritization) · [Secure Score](https://learn.microsoft.com/pt-br/azure/defender-for-cloud/secure-score-security-controls) · [estados de conformidade do Azure Policy](https://learn.microsoft.com/pt-br/azure/governance/policy/concepts/compliance-states)

## Limites

- A grade do Plano mostra até 1.000 linhas por fonte; use `-Full` para todas. Ordenar não é priorizar.
- Os workbooks limitam resultados a 10.000; o Resource Graph, a 1.000 assinaturas por consulta.
- O recurso de workbook passa de 1 MB, acima da [boa prática](https://learn.microsoft.com/pt-br/azure/azure-resource-manager/templates/best-practices#template-limits), e templates com a mesma estrutura foram implantados com sucesso em teste.
- Alguns painéis ARM leem só a primeira página; o custo do grupo de gerenciamento não é consultado por padrão.
- O resumo do Copilot é um rascunho de IA: pode variar entre execuções e pode estar errado.

## Aviso, uso de IA e atribuições

**Projeto independente** de Fabio Rodrigues Vieira Costa, sem garantia ([aviso legal](../../DISCLAIMER.md#aviso-legal)). O Microsoft 365 Copilot e o GitHub Copilot ajudaram na elaboração; o mantenedor revisou. Os testes (autoteste nos dois idiomas, exportações autorizadas, Excel offline, Copilot no Excel e implantação dos templates) não validaram todos os painéis de ponta a ponta. As capturas em `media/` são reais; imagem gerada por IA é identificada como ilustração. O workbook traz o [aviso de script de exemplo da Microsoft](https://github.com/MicrosoftDocs/SupportArticles-docs/blob/main/support/includes/script-disclaimer.md) em **Visão geral → Referências**.

**Proteção de dados.** Exportações, arquivos Excel e capturas contêm nomes, IDs e identidades: mantenha-os privados, siga as regras da organização e use marcadores como `<id-do-locatario>`; nunca publique credenciais ou capturas não sanitizadas.
