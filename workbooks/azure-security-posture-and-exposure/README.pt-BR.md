# Azure Security Posture and Exposure

> Conteúdo criado com assistência de IA; o conteúdo gerado por IA pode conter imprecisões. Revise os resultados antes de compartilhar ou usar. A análise dos resultados, o destino e a forma de uso são responsabilidade de quem os utiliza.
>
> Projeto independente, não afiliado nem endossado pela Microsoft. Veja o [aviso legal](../../DISCLAIMER.md#aviso-legal) e a [política de segurança](../../SECURITY.md#política-de-segurança).

**Versão atual: 1.0.15** · **PT-BR** · consultas somente leitura

[Changelog](CHANGELOG.md) · [JSON do workbook](../azure-security-posture-and-exposure-workbook-v1.0.15-compact-pt-br.json) · [Prompt do Copilot](COPILOT-PROMPT.pt-BR.md)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Fazure-security-posture-and-exposure-v1.0.15-pt-br-azuredeploy.json)

[Template ARM (PT-BR)](../../templates/azure-security-posture-and-exposure-v1.0.15-pt-br-azuredeploy.json) · [Anexo (sem mudanças desde a 1.0.8)](REFERENCIAS-v1.0.8.pt-BR.md)

Workbook do Azure Monitor com consultas predefinidas somente leitura sobre as assinaturas selecionadas e, opcionalmente, um workspace do Log Analytics. Mostra evidências de postura e exposição para confirmar em cada fonte; não calcula risco, não ordena achados e não certifica conformidade.

## O que o workbook responde

| Pergunta | Onde |
|---|---|
| Que sinais de postura e exposição estão visíveis? | Visão geral, Rede, Dados e segredos, Cargas de trabalho, IA |
| Conseguimos investigar? | Telemetria (cobertura, retenção, qualidade dos dados) |
| Quem é responsável? | Identidade, Governança |
| Que evidência cada fonte traz? | Plano: nove fontes, cada uma com o sinal nativo |

- **Dois escopos:** inventário e postura (Azure Resource Graph) usam as assinaturas selecionadas; os Logs usam o workspace selecionado e a janela temporal específica de cada consulta, inclusive a linha de base quando uma consulta compara o período recente com o histórico.
- **Modelo de referência:** [zonas de destino do CAF](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/landing-zone/design-areas) (quem opera), [Zero Trust](https://learn.microsoft.com/security/zero-trust/implement-overview) (o que proteger) e o [Microsoft cloud security benchmark](https://learn.microsoft.com/security/benchmark/azure/overview-mcsb-v1) (qual controle; MCSB v1; a v2 está em preview (verificado em 2026-12-20); nunca pontuação de conformidade).
- **Não substitui** Defender XDR, Sentinel, o centro de administração do Entra nem ferramentas de resposta a incidentes.

## Caminho rápido

1. Implante com o botão acima ou importe o JSON ([Implantação e importação](#implantação-e-importação)).
2. Escolha o escopo: Grupo de gerenciamento → Assinaturas → Período → Workspace (opcional).
3. Leia a Visão geral (Cenário A/B/C, Indicadores) e siga uma aba. Ligue **Orientações** para ver as notas e fontes dos painéis.
4. Clique na célula **▸** de uma linha (o link do nome abre o recurso no portal) para abrir o detalhe abaixo; o detalhe mostra o que está selecionado. Clique de novo na mesma linha para limpar.
5. Confirme na fonte antes de mudar algo: IAM; NSG › regras de segurança efetivas; Defender for Cloud, Policy ou Advisor.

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

Falta de permissão aparece como vazio, negado ou parcial, não como "sem achados". As consultas consomem cotas compartilhadas com o portal; logs Basic/Auxiliary, retenção de longo prazo e métricas pela API REST são cobrados ([custo e uso](https://learn.microsoft.com/pt-br/azure/azure-monitor/fundamentals/cost-usage)).

## Implantação e importação

- **Deploy to Azure** (botão acima): cria um recurso de workbook salvo no grupo de recursos escolhido somente com o template PT-BR (`contentVersion` 1.0.15.0); não depende de outra edição.
- **Importar sem salvar:** **Monitor** → **Workbooks** → **Novo** → **Editor Avançado** (`</>`), mantenha **Gallery Template**, cole o [JSON do workbook](../azure-security-posture-and-exposure-workbook-v1.0.15-compact-pt-br.json) → **Aplicar**. Fechar sem salvar mantém o uso somente leitura.

<a name="como-interpretar-os-resultados"></a>

## Interpretação

- **Inspecionar uma consulta:** use a opção nativa do painel para Logs ou Resource Graph quando o portal a exibir. Se a ação não aparecer, confira a consulta no editor do workbook sem salvar e use o mesmo escopo e janela na origem. A Timeline do Defender XDR é uma visão separada: correlacione por dispositivo e horário UTC; a contagem do workbook não corresponde evento a evento.
- **Ausência de dados não prova ausência de exposição.** Diferencie vazio, negado, bloqueado e parcial. Tabela ausente no workspace não é zero; confira configuração, ingestão e acesso antes de atribuir uma causa.
- **Cobertura de Logs:** sem workspace, os painéis dependentes não são consultados. Uma tabela obrigatória do Entra ou Azure DevOps que não possa ser lida gera erro de consulta, não zero eventos. Os painéis de entradas e detalhe por IP com várias fontes podem retornar resultados parciais; confira os avisos da consulta. O destino de diagnóstico do Key Vault é a configuração lida via ARM, não evidência de que os Logs foram consultados.
- **Cargas de trabalho › Serviços e shell:** *Período* limita os eventos recentes; a *Linha de base* termina onde começa esse período. A cobertura conta intervalos de 24 horas com pelo menos um evento de processo, não comprova coleta contínua. Um par não observado não é classificado como novo se a linha de base for insuficiente. A contagem de PowerShell codificado é agrupada por `DeviceId`; compare **Execuções** com `Execucoes` no Logs para o mesmo workspace e intervalo.
- **Ícones** (sempre com o texto ao lado): verde = igual ao ideal, laranja = diferente, azul = informação, vermelho = erro ou falha informado pela fonte, cinza = sem dados ou não visível. Severidade nativa: Critical/High vermelho, Medium laranja, Low azul. Barras de inventário, custo e volume são azuis.
- **Acesso herdado (Identidade › Privilégios):** as grades do Resource Graph listam atribuições na assinatura e abaixo. Clique na célula ▸ de uma assinatura para ler, pela API do Azure, todas as atribuições nela e acima dela: direta, grupo de gerenciamento (herdada) ou Raiz (/) (herdada; não é o grupo raiz do locatário). A grade de herdadas nomeia todas as funções pelas definições de função visíveis na assinatura (nativas e personalizadas). *Criado por* é o ator, não o principal. São atribuições configuradas, não acesso efetivo (associação a grupos, atribuições de negação e condições não são avaliadas).
- **PIM e visão por identidade (Identidade › Governança):** selecione uma assinatura (▸) para ver as atribuições elegíveis e ativas nela e acima. `Assigned` pode expirar; `Activated` é uma ativação pelo PIM ([exemplo da API Azure Authorization](https://learn.microsoft.com/rest/api/authorization/role-assignment-schedule-instances/list-for-scope)). Confira datas e escopo. Selecione um principal (▸) para conferir suas atribuições, inclusive herdadas e via grupo. Funções de cobrança (EA/MCA) e de reserva fora das assinaturas não aparecem.
- **Cada fonte tem o próprio sinal** (severidade do Defender, impacto do Advisor, estado do Policy); não some. Configuração não é alcance efetivo.
- **Cenário A/B/C** descreve que dados do Defender existem (A = Defender CSPM e Defender for Servers; B = algum plano pago; C = só Foundational CSPM); não é nota.
- **Retrato:** o Resource Graph guarda cerca de 14 dias de mudanças; sem `AzureActivity`, os painéis do workspace mostram **Não verificado**.
- **Ideal** = referência inicial para revisão; confirme na documentação do Microsoft Learn antes de decidir. Cada cabeçalho "(ideal: …)" tem a fonte em Visão geral → Referências.

![Visão geral, Indicadores principais (laboratório, versão anterior).](media/asp-indicadores-pt-br.png)

![Plano, fonte Defender, com o sinal nativo destacado (laboratório, IDs desfocados).](media/asp-plano-defender-pt-br.png)

## Etapas opcionais (arquivos locais)

**Portal → ZIP → Excel.** O portal exibe painéis individuais. O ZIP registra a coleta efetiva; o Excel é um recorte: evidências de Plano, nove grades complementares, execução, resumo e escopo. Os Logs do workspace não herdam o filtro das assinaturas. O exportador confere o SHA-256 do workbook; use fim de linha LF.

```powershell
Connect-AzAccount -Tenant '<id-do-locatario>'
./scripts/Export-AzureWorkbookData-v1.0.15.ps1 -SelfTest -Language pt-br
./scripts/Export-AzureWorkbookData-v1.0.15.ps1 -Execute -Full -Zip -IncludeOnDemand -Language pt-br `
  -TenantId '<id-do-locatario>' -ManagementGroupId '<id-do-grupo-de-gerenciamento>' `
  -SubscriptionId '<id-da-assinatura-1>','<id-da-assinatura-2>' `
  -WorkspaceResourceId '<id-do-recurso-do-workspace>' -Period 7d `
  -OutputDirectory '<pasta-nova-privada>'
./scripts/Export-AzureWorkbookData-v1.0.15.ps1 -PrepareExcel -ValidateOnly -ZipPath '<pasta-nova-privada>/workbook-export.zip'
./scripts/Export-AzureWorkbookData-v1.0.15.ps1 -PrepareExcel -ZipPath '<pasta-nova-privada>/workbook-export.zip'
```

- **Esperado:** `SelfTest: 181 passed, 0 failed.` O `-PrepareExcel` grava `workbook-export-origens.xlsx` ao lado do ZIP. Confira `Origem_Execucao` para dados parciais ou amostrados e `Origem_Escopo` para as opções da coleta. Use `rerun-incompletos.txt` somente quando gerado; ele lista as unidades elegíveis. Para herdadas, PIM e identidade, informe a seleção em `-Override` ou use `-SelectionVariants 1–5` para uma amostra; variantes não representam todo o escopo selecionável.
- **Opções:** `-SelectionVariants 0–5`, `-Include`/`-Kind`, `-MaxRequests`, `-Release`/`-TemplatePath`, `-ExcelPath`; veja `Get-Help ./scripts/Export-AzureWorkbookData-v1.0.15.ps1 -Full`.
- **Versões anteriores:** a `main` mantém apenas o Workbook, os templates ARM e o exportador da versão atual. Para usar um JSON antigo já revisado com o exportador atual, recupere o arquivo original no histórico do Git e informe-o em `-TemplatePath`.
- **Copilot no Excel** (opcional, uso separado de IA, só com conta aprovada): cole o [prompt](COPILOT-PROMPT.pt-BR.md); ele monta um rascunho de plano de verificação por frente (ação, link do Microsoft Learn, onde confirmar, colunas de responsável e status) com um caminho de trabalho em dez etapas pela severidade nativa (alertas, caminhos de ataque, Defender High → Low, rede, acesso privilegiado, configuração, Policy, Advisor, governança, lacunas) e resume as evidências, inclusive alertas, caminhos de ataque e as amostras de identidade, sem nota de risco própria (a prioridade fica com os responsáveis), para revisão humana.

## Recursos em preview

Recursos em preview podem mudar ou ser retirados; o workbook os marca com “Preview (verificado em 2026-12-20)”. Benchmark: MCSB v1; a v2 está em preview (verificado em 2026-12-20).

| Item | Onde é usado no workbook | Fonte |
|---|---|---|
| API Health Reports do Defender for Cloud (`2023-05-01-preview`) | Cargas de trabalho → Cobertura do Defender (relatórios de saúde) | [Health Reports - List](https://learn.microsoft.com/rest/api/defenderforcloud-composite/health-reports/list?view=rest-defenderforcloud-composite-preview)|
| API Security Contacts (`2023-12-01-preview`) | Governança → Recomendações e benchmark (Defender), contatos de segurança | [Security Contacts - List](https://learn.microsoft.com/rest/api/defenderforcloud-composite/security-contacts/list?view=rest-defenderforcloud-composite-preview)|
| API Diagnostic Settings (`2021-05-01-preview`) | Telemetria → Auditoria do Key Vault (cofre escolhido) | [Diagnostic Settings - List](https://learn.microsoft.com/rest/api/monitor/diagnostic-settings/list?view=rest-monitor-2021-05-01-preview)|
| Microsoft cloud security benchmark v2 (iniciativa e família `AI`) | Governança → Azure Policy e Recomendações e benchmark (Defender) | [MCSB v2 (preview)](https://learn.microsoft.com/security/benchmark/azure/overview)|
| Relatar um impacto (Service Health) | Citado em Governança → Ciclo de vida | [Relatar um impacto](https://learn.microsoft.com/azure/service-health/report-issue)|
| Pasta de trabalho DevOps Security do Defender for Cloud | Citado em Visão geral → Referências | [Workbooks do Defender for Cloud](https://learn.microsoft.com/azure/defender-for-cloud/custom-dashboards-azure-workbooks)|

## Validação realizada

**1.0.14 (2026-12-22).** As evidências abaixo ficam separadas.

- **Exportador (script automatizado sem passo manual, pt-br e en-us, um laboratório e dois ambientes autorizados):** `-SelfTest` 175/175; 60, 56 e 52 verificações aprovadas, nenhuma falha, incluindo um único vocabulário de equipe (Identity, Security) nas linhas exportadas do Plano e nos dois workbooks.
- **Copilot no Excel (laboratório):** o prompt da 1.0.14 foi aceito; Resumo_Coleta com o caminho de trabalho em dez etapas, Plano_Verificacao com a coluna Etapa, "consultado, sem linhas" para alertas e caminhos de ataque vazios, uma única frente Security.
- **1.0.13 (publicada em 2026-12-22):** CI aprovado; herdadas com nome em todas as linhas (57, 30, 115), caminhos de ataque com ponto de entrada e alvo (8 de 8), inventário e access policies do Key Vault iguais ao Resource Graph; nenhum Managed HSM nos três ambientes.
- **1.0.12 (publicada em 2026-12-22):** CI aprovado; Excel com 12 planilhas igual ao manifesto numa exportação real (278 alertas, 9 caminhos de ataque).
- **1.0.11 (publicada em 2026-12-22):** CI aprovado; grades de herdadas, PIM e visão por identidade iguais à API do Azure em um laboratório e em um segundo ambiente (13 = 13 com 2 herdadas de grupo de gerenciamento); paginação além de 115 atribuições não exercitada.

## Documentação oficial

- [Workbooks](https://learn.microsoft.com/pt-br/azure/azure-monitor/visualize/workbooks-overview) · [limites](https://learn.microsoft.com/pt-br/azure/azure-monitor/visualize/workbooks-limits) · [indicadores visuais e ícones](https://learn.microsoft.com/pt-br/azure/azure-monitor/visualize/workbooks-traffic-lights)
- [Resource Graph](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/overview) · [Grupos de gerenciamento](https://learn.microsoft.com/pt-br/azure/governance/management-groups/overview)
- [CAF — Secure](https://learn.microsoft.com/pt-br/azure/cloud-adoption-framework/secure/overview) · [priorização de risco do Defender for Cloud](https://learn.microsoft.com/pt-br/azure/defender-for-cloud/risk-prioritization) · [estados de conformidade do Azure Policy](https://learn.microsoft.com/pt-br/azure/governance/policy/concepts/compliance-states)

## Limites

- Quando aplicável, `-Full` remove o `take 1000` final e segue as continuações disponíveis na API. Outros limites da consulta ou do serviço permanecem; resultados parciais são incompletos. Contagens iguais não comprovam cobertura completa. Ordenar não é priorizar.
- O Resource Graph aceita 1.000 assinaturas por consulta; alguns painéis ARM leem só a primeira página.
- O template fica abaixo de 2.000.000 bytes e os templates 1.0.11 foram implantados; o limite exato do serviço não é documentado, então templates futuros maiores podem ser rejeitados.

## Aviso, uso de IA e atribuições

Mantido por Fabio Rodrigues Vieira Costa, sem garantia ([aviso legal](../../DISCLAIMER.md#aviso-legal), [licença MIT](../../LICENSE)); o aviso de IA está no topo deste guia. O workbook executa consultas predefinidas sem IA generativa. As capturas em `media/` são reais (laboratório). Exportações e capturas contêm nomes e IDs: mantenha-as privadas e nunca publique credenciais.
