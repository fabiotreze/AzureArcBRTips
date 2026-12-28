# Azure Security Posture and Exposure

> Conteúdo criado com assistência de IA; o conteúdo gerado por IA pode conter imprecisões. Revise os resultados antes de compartilhar ou usar. A análise dos resultados, o destino e a forma de uso são responsabilidade de quem os utiliza.
>
> Projeto independente, não afiliado nem endossado pela Microsoft. Veja o [aviso legal](../../DISCLAIMER.md#aviso-legal) e a [política de segurança](../../SECURITY.md#política-de-segurança).

**Versão atual: 1.0.21** · **PT-BR** · consultas somente leitura

[Changelog](CHANGELOG.md) · [JSON do workbook](../azure-security-posture-and-exposure-workbook-v1.0.21-compact-pt-br.json) · [Prompt do Copilot](COPILOT-PROMPT.pt-BR.md)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Fazure-security-posture-and-exposure-v1.0.21-pt-br-azuredeploy.json)

[Template ARM (PT-BR)](../../templates/azure-security-posture-and-exposure-v1.0.21-pt-br-azuredeploy.json) · [Anexo (sem mudanças desde a 1.0.8)](REFERENCIAS-v1.0.8.pt-BR.md)

Workbook do Azure Monitor para revisar postura e exposição. Não atribui risco ou prioridade nem certifica conformidade.

## O que o workbook responde

| Pergunta | Onde |
|---|---|
| Que sinais de postura e exposição estão visíveis? | Visão geral, Rede, Dados e segredos, Cargas de trabalho, IA |
| Conseguimos investigar? | Telemetria (cobertura, retenção, qualidade dos dados) |
| Quem é responsável? | Identidade, Governança |
| Que evidência cada fonte traz? | Plano: nove fontes, cada uma com o sinal nativo |

- **Escopo:** Resource Graph usa as assinaturas selecionadas; Logs usam o workspace e a janela de cada consulta.
- [Zonas de destino do CAF](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/landing-zone/design-areas) e [Zero Trust](https://learn.microsoft.com/security/zero-trust/implement-overview) são referências. O Defender mostra evidências do [MCSB](https://learn.microsoft.com/security/benchmark/azure/overview-mcsb-v1) por padrão, sem veredito de conformidade.

## Caminho rápido

1. Implante ou importe. Selecione Grupo de gerenciamento → Assinaturas → Período → Workspace opcional.
2. Comece em Visão geral. Ligue **Orientações** para ler notas e fontes.
3. Clique em **▸** para detalhar; clique novamente para limpar. Confirme na fonte antes de alterar.

## Abas

**Visão geral** · **Governança** · **Telemetria** · **Identidade** · **Rede** · **Dados e segredos** · **Cargas de trabalho** · **IA** · **DevSecOps** · **SecOps** (infraestrutura, SOC e persistência, contenção) · **Plano** (evidências das nove fontes). Cada aba tem um seletor de seções. Visão geral → Referências traz o modelo de referência e a tabela Ideal × fonte no Microsoft Learn.

## Requisitos e permissões

| Uso | Mínimo necessário | Fonte |
|---|---|---|
| Inventário e postura | **Reader** nas assinaturas | [Resource Graph](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/overview#permissions-in-azure-resource-graph) |
| Defender for Cloud | **Reader** ou **Security Reader** | [Funções](https://learn.microsoft.com/pt-br/azure/defender-for-cloud/permissions) |
| Logs | **Log Analytics Reader**; tabelas protegidas exigem concessão explícita | [Acesso](https://learn.microsoft.com/pt-br/azure/azure-monitor/logs/manage-access) |
| Custo | **Cost Management Reader**; em EA, *AO view charges* habilitado | [Cost Management](https://learn.microsoft.com/pt-br/azure/cost-management-billing/costs/assign-access-acm-data) |
| Abrir workbook salvo | **Workbook Reader** | [Workbooks](https://learn.microsoft.com/pt-br/azure/azure-monitor/visualize/workbooks-overview#access-control) |
| Salvar / implantar | **Workbook Contributor** ou **Monitoring Contributor** no grupo de recursos (a implantação também exige `Microsoft.Resources/deployments`) | [Botão](https://learn.microsoft.com/pt-br/azure/azure-resource-manager/templates/deploy-to-azure-button#prerequisites) |
| Exportador / Excel | **PowerShell 7.2+**, `Az.Accounts`, funções no escopo de assinatura; Windows com Excel desktop; o Copilot exige licença e conta aprovada | [PowerShell](https://learn.microsoft.com/pt-br/powershell/scripting/install/installing-powershell-on-windows), [Perguntas sobre o Copilot](https://support.microsoft.com/pt-br/excel/copilot/frequently-asked-questions-about-copilot-in-excel) |
| Telemetria de processos do Defender | Dados legíveis de `DeviceInfo` e `DeviceProcessEvents` no workspace selecionado sobre `Período + Linha de base` | [Caça avançada do Microsoft Defender XDR](https://learn.microsoft.com/pt-br/defender-xdr/advanced-hunting-overview) |

As consultas compartilham cotas com o portal. [Pode haver cobrança](https://learn.microsoft.com/pt-br/azure/azure-monitor/fundamentals/cost-usage) para logs não Analytics, retenção de longo prazo e métricas.

## Implantação e importação

- **Deploy to Azure** salva apenas a edição PT-BR.
- **Importar sem salvar:** **Monitor** → **Workbooks** → **Novo** → **Editor Avançado** (`</>`), mantenha **Gallery Template**, cole o [JSON do workbook](../azure-security-posture-and-exposure-workbook-v1.0.21-compact-pt-br.json) → **Aplicar**. Fechar sem salvar mantém o uso somente leitura.

<a name="como-interpretar-os-resultados"></a>

## Interpretação

- **Inspecionar:** abra a consulta nativa ou o editor, sem salvar. Use o mesmo escopo e janela. A Timeline do Defender não corresponde evento a evento.
- **Cobertura:** sem workspace, tabela ilegível, vazio e parcial são distintos. Confira acesso, coleta e avisos. Destino do Key Vault configurado não comprova ingestão.
- **Retenção:** 90 dias é referência de revisão; o denominador inclui só workspaces com retenção informada. Confira a tabela.
- **Serviços e shell:** a base de 30 dias termina no início do período. A cobertura conta intervalos de 24 horas com eventos de processo, não coleta contínua. Confira execuções codificadas por `DeviceId`.
- **Ícones:** verde = esperado, laranja = diferente, azul = fato, vermelho = falha da fonte, cinza = desconhecido. Severidade nativa: vermelho (Critical/High), laranja (Medium), azul (Low).
- **Identidade:** ARG lista atribuições na assinatura e abaixo. Selecione uma assinatura para ver acesso direto e herdado via ARM, inclusive Raiz (`/`). *Criado por* é o ator. Selecione um principal para ver suas atribuições. Grupos, negações e condições devem ser verificados na fonte.
- **PIM:** elegíveis e ativas são separadas. `Assigned` pode expirar; `Activated` é ativação PIM ([API ARM](https://learn.microsoft.com/rest/api/authorization/role-assignment-schedule-instances/list-for-scope)).
- **Sinais:** não some medidas diferentes. Painéis com [`dcount()`](https://learn.microsoft.com/kusto/query/dcount-aggregation-function) exibem estimativas. Cenário A/B/C descreve a visibilidade de planos do Defender.
- **Mudanças:** o ARG retém [14 dias](https://learn.microsoft.com/azure/governance/resource-graph/changes/resource-graph-changes#data-retention), independentemente do período de custos de IA.
- **Ideal** = referência inicial para revisão; confirme na documentação do Microsoft Learn antes de decidir. Cada cabeçalho "(ideal: …)" tem a fonte em Visão geral → Referências.

![Visão geral, Indicadores principais (laboratório, versão anterior).](media/asp-indicadores-pt-br.png)

![Plano, fonte Defender, com o sinal nativo destacado (laboratório, IDs desfocados).](media/asp-plano-defender-pt-br.png)

## Etapas opcionais (arquivos locais)

**Portal → ZIP → Excel.** Excel inclui evidências do Plano, nove grades complementares e metadados da coleta. Logs não herdam o filtro de assinaturas. O exportador verifica o SHA-256 do workbook em LF.

```powershell
Connect-AzAccount -Tenant '<id-do-locatario>'
./scripts/Export-AzureWorkbookData-v1.0.21.ps1 -SelfTest -Language pt-br
./scripts/Export-AzureWorkbookData-v1.0.21.ps1 -Execute -Full -Zip -IncludeOnDemand -Language pt-br `
  -TenantId '<id-do-locatario>' -ManagementGroupId '<id-do-grupo-de-gerenciamento>' `
  -SubscriptionId '<id-da-assinatura-1>','<id-da-assinatura-2>' `
  -WorkspaceResourceId '<id-do-recurso-do-workspace>' -Period 7d `
  -OutputDirectory '<pasta-nova-privada>'
./scripts/Export-AzureWorkbookData-v1.0.21.ps1 -PrepareExcel -ValidateOnly -ZipPath '<pasta-nova-privada>/workbook-export.zip'
./scripts/Export-AzureWorkbookData-v1.0.21.ps1 -PrepareExcel -ZipPath '<pasta-nova-privada>/workbook-export.zip'
```

- **Esperado:** `SelfTest: 183 passed, 0 failed.` Confira `Origem_Execucao` e `Origem_Escopo`. `-Override` seleciona valores; `-SelectionVariants` faz amostragem. `-TemplatePath` aceita JSON histórico revisado. Consulte `Get-Help`.
- **Copilot no Excel:** com conta aprovada, o [prompt](COPILOT-PROMPT.pt-BR.md) ajuda a rascunhar um plano para revisão humana, sem atribuir risco ou prioridade.

## Recursos em preview

Fontes de preview verificadas em 2026-12-25; disponibilidade pode mudar.

| Item | Onde é usado no workbook | Fonte |
|---|---|---|
| API Health Reports do Defender for Cloud (`2023-05-01-preview`) | Cargas de trabalho → Cobertura do Defender (relatórios de saúde) | [Health Reports - List](https://learn.microsoft.com/rest/api/defenderforcloud-composite/health-reports/list?view=rest-defenderforcloud-composite-preview)|
| API Security Contacts (`2023-12-01-preview`) | Governança → Recomendações e benchmark (Defender), contatos de segurança | [Security Contacts - List](https://learn.microsoft.com/rest/api/defenderforcloud-composite/security-contacts/list?view=rest-defenderforcloud-composite-preview)|
| API Diagnostic Settings (`2021-05-01-preview`) | Telemetria → Auditoria do Key Vault (cofre escolhido) | [Diagnostic Settings - List](https://learn.microsoft.com/rest/api/monitor/diagnostic-settings/list?view=rest-monitor-2021-05-01-preview)|
| Microsoft cloud security benchmark v2 (iniciativa e família `AI`) | Governança → Azure Policy e Recomendações e benchmark (Defender) | [MCSB v2 (preview)](https://learn.microsoft.com/security/benchmark/azure/overview)|
| Azure Impact Reporting | Referência em Governança → Ciclo de vida | [Impact Reporting (preview)](https://learn.microsoft.com/azure/azure-impact-reporting/) |
| Propriedades estendidas do ARG | Estado de energia da VM em inventário e revisão | [Propriedades estendidas (preview)](https://learn.microsoft.com/azure/governance/resource-graph/concepts/query-language#extended-properties) |
| Pasta de trabalho DevOps Security do Defender for Cloud | Citado em Visão geral → Referências | [Workbooks do Defender for Cloud](https://learn.microsoft.com/azure/defender-for-cloud/custom-dashboards-azure-workbooks)|

## Validação realizada

- Esta revisão: testes offline do pacote, comparação bilíngue das consultas e autotestes do exportador nos dois idiomas. A renderização no portal, o Excel desktop e o resultado do Copilot não foram revalidados.
- Histórico (2026-12-22): exportador e prompt da 1.0.14 testados em laboratório. Exportações autorizadas e comparações com ARM estão no [histórico](CHANGELOG.md); são amostras.

## Documentação oficial

- [Workbooks](https://learn.microsoft.com/pt-br/azure/azure-monitor/visualize/workbooks-overview) · [limites](https://learn.microsoft.com/pt-br/azure/azure-monitor/visualize/workbooks-limits) · [indicadores visuais e ícones](https://learn.microsoft.com/pt-br/azure/azure-monitor/visualize/workbooks-traffic-lights)
- [Resource Graph](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/overview) · [Grupos de gerenciamento](https://learn.microsoft.com/pt-br/azure/governance/management-groups/overview)
- [CAF — Secure](https://learn.microsoft.com/pt-br/azure/cloud-adoption-framework/secure/overview) · [priorização de risco do Defender for Cloud](https://learn.microsoft.com/pt-br/azure/defender-for-cloud/risk-prioritization) · [estados de conformidade do Azure Policy](https://learn.microsoft.com/pt-br/azure/governance/policy/concepts/compliance-states)

## Limites

- `-Full` pode retirar o `take 1000` final e seguir continuações, não outros limites.
- O ARG aceita 1.000 assinaturas por consulta; alguns painéis ARM leem só a primeira página.
- Templates abaixo de 2.000.000 bytes. O [limite do workbook salvo](https://learn.microsoft.com/azure/azure-monitor/visualize/workbooks-limits#saved-size-limit) é distinto.

## Aviso, uso de IA e atribuições

Mantido por Fabio Rodrigues Vieira Costa, sem garantia ([aviso legal](../../DISCLAIMER.md#aviso-legal), [licença MIT](../../LICENSE)); o aviso de IA está no topo deste guia. O workbook executa consultas predefinidas sem IA generativa. As capturas em `media/` são reais (laboratório). Exportações e capturas contêm nomes e IDs: mantenha-as privadas e nunca publique credenciais.
