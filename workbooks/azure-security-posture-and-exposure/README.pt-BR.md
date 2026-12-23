# Azure Security Posture and Exposure

> Conteúdo criado com assistência de IA; o conteúdo gerado por IA pode conter imprecisões. Revise os resultados antes de compartilhar ou usar. A análise dos resultados, o destino e a forma de uso são responsabilidade de quem os utiliza.
>
> Projeto independente, não afiliado nem endossado pela Microsoft. Veja o [aviso legal](../../DISCLAIMER.md#aviso-legal) e a [política de segurança](../../SECURITY.md#política-de-segurança).

**Versão atual: 1.0.14** · **PT-BR** · consultas somente leitura

[Changelog](CHANGELOG.md) · [JSON do workbook](../azure-security-posture-and-exposure-workbook-v1.0.14-compact-pt-br.json) · [Prompt do Copilot](COPILOT-PROMPT.pt-BR.md)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Fazure-security-posture-and-exposure-v1.0.14-pt-br-azuredeploy.json)

[Template ARM (PT-BR)](../../templates/azure-security-posture-and-exposure-v1.0.14-pt-br-azuredeploy.json) · [Anexo (sem mudanças desde a 1.0.8)](REFERENCIAS-v1.0.8.pt-BR.md)

Workbook do Azure Monitor com consultas predefinidas somente leitura sobre as assinaturas selecionadas e, opcionalmente, um workspace do Log Analytics. Mostra evidências de postura e exposição para confirmar em cada fonte; não calcula risco, não ordena achados e não certifica conformidade.

## O que o workbook responde

| Pergunta | Onde |
|---|---|
| Que sinais de postura e exposição estão visíveis? | Visão geral, Rede, Dados e segredos, Cargas de trabalho, IA |
| Conseguimos investigar? | Telemetria (cobertura, retenção, qualidade dos dados) |
| Quem é responsável? | Identidade, Governança |
| Que evidência cada fonte traz? | Plano: nove fontes, cada uma com o sinal nativo |

- **Dois escopos:** inventário e postura (Azure Resource Graph) usam as assinaturas selecionadas; os Logs usam só o workspace e o Período.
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
| Exportador / Excel | `pwsh`, `Az.Accounts`, funções no escopo de assinatura; Windows com Excel desktop; o Copilot exige licença e conta aprovada | [Perguntas sobre o Copilot](https://support.microsoft.com/pt-br/excel/copilot/frequently-asked-questions-about-copilot-in-excel) |

Falta de permissão aparece como vazio, negado ou parcial, não como "sem achados". As consultas consomem cotas compartilhadas com o portal; logs Basic/Auxiliary, retenção de longo prazo e métricas pela API REST são cobrados ([custo e uso](https://learn.microsoft.com/pt-br/azure/azure-monitor/fundamentals/cost-usage)).

## Implantação e importação

- **Deploy to Azure** (botão acima): cria um recurso de workbook salvo no grupo de recursos escolhido somente com o template PT-BR (`contentVersion` 1.0.14.0); não depende de outra edição.
- **Importar sem salvar:** **Monitor** → **Workbooks** → **Novo** → **Editor Avançado** (`</>`), mantenha **Gallery Template**, cole o [JSON do workbook](../azure-security-posture-and-exposure-workbook-v1.0.14-compact-pt-br.json) → **Aplicar**. Fechar sem salvar mantém o uso somente leitura.

<a name="como-interpretar-os-resultados"></a>

## Interpretação

- **Ausência de dados não prova ausência de exposição.** Vazio, negado, bloqueado ou parcial é lacuna de cobertura; tabela ausente no workspace indica conector ou solução não habilitado, não zero.
- **Ícones** (sempre com o texto ao lado): verde = igual ao ideal, laranja = diferente, azul = informação, vermelho = erro ou falha informado pela fonte, cinza = sem dados ou não visível. Severidade nativa: Critical/High vermelho, Medium laranja, Low azul. Barras de inventário, custo e volume são azuis.
- **Acesso herdado (Identidade › Privilégios):** as grades do Resource Graph listam atribuições na assinatura e abaixo. Clique na célula ▸ de uma assinatura para ler, pela API do Azure, todas as atribuições nela e acima dela: direta, grupo de gerenciamento (herdada) ou Raiz (/) (herdada; não é o grupo raiz do locatário). A grade de herdadas nomeia todas as funções pelas definições de função visíveis na assinatura (nativas e personalizadas). *Criado por* é o ator, não o principal. São atribuições configuradas, não acesso efetivo (associação a grupos, atribuições de negação e condições não são avaliadas).
- **PIM e visão por identidade (Identidade › Governança):** clique em uma assinatura (▸) para ver as atribuições PIM elegíveis e ativas nela e acima (Assigned = permanente; Activated = por PIM, com data de fim), e em um principal (▸) para ver todas as atribuições que valem para ele, inclusive herdadas e via grupo, com o nome da função. Funções de cobrança (EA/MCA) e de reserva atribuídas fora das assinaturas não são atribuições de RBAC do Azure nas assinaturas e não aparecem.
- **Cada fonte tem o próprio sinal** (severidade do Defender, impacto do Advisor, estado do Policy); não some. Configuração não é alcance efetivo.
- **Cenário A/B/C** descreve que dados do Defender existem (A = Defender CSPM e Defender for Servers; B = algum plano pago; C = só Foundational CSPM); não é nota.
- **Retrato:** o Resource Graph guarda cerca de 14 dias de mudanças; sem `AzureActivity`, os painéis do workspace mostram **Não verificado**.
- **Ideal** = referência inicial para revisão; confirme na documentação do Microsoft Learn antes de decidir. Cada cabeçalho "(ideal: …)" tem a fonte em Visão geral → Referências.

![Visão geral, Indicadores principais (laboratório, versão anterior).](media/asp-indicadores-pt-br.png)

![Plano, fonte Defender, com o sinal nativo destacado (laboratório, IDs desfocados).](media/asp-plano-defender-pt-br.png)

## Etapas opcionais (arquivos locais)

**Exportar → preparar o Excel → resumo no Copilot.** Uma coleta por execução (o `manifest.json` registra escopo, horário UTC e estados). Use um clone com fim de linha LF: o exportador confere o SHA-256 do JSON do workbook.

```powershell
Connect-AzAccount -Tenant '<id-do-locatario>'
./scripts/Export-AzureWorkbookData-v1.0.14.ps1 -SelfTest -Language pt-br
./scripts/Export-AzureWorkbookData-v1.0.14.ps1 -Execute -Full -Zip -IncludeOnDemand -Language pt-br `
  -TenantId '<id-do-locatario>' -ManagementGroupId '<id-do-grupo-de-gerenciamento>' `
  -SubscriptionId '<id-da-assinatura-1>','<id-da-assinatura-2>' `
  -WorkspaceResourceId '<id-do-recurso-do-workspace>' -Period 7d `
  -OutputDirectory '<pasta-nova-privada>'
./scripts/Export-AzureWorkbookData-v1.0.14.ps1 -PrepareExcel -ValidateOnly -ZipPath '<pasta-nova-privada>/workbook-export.zip'
./scripts/Export-AzureWorkbookData-v1.0.14.ps1 -PrepareExcel -ZipPath '<pasta-nova-privada>/workbook-export.zip'
```

- **Esperado:** `SelfTest: 175 passed, 0 failed.`; `Final ZIP (private): …`; para unidades `error-*` ou `partial`, execute o `rerun-incompletos.txt`; o `-PrepareExcel` grava `workbook-export-origens.xlsx` ao lado do ZIP: as origens Origem_Execucao, Origem_Evidencias e Origem_Resumo, mais `Origem_Escopo`, `Origem_Alertas`, `Origem_AttackPaths`, `Origem_Herdadas`, `Origem_PIM_Elegiveis`, `Origem_PIM_Ativas`, `Origem_Identidade`, `Origem_Autoatribuicoes`, `Origem_PlanoDados`, `Origem_KVAccessPolicies` (escopo da coleta com nome = ID da assinatura, alertas, caminhos de ataque com ponto de entrada e alvo, grades de identidade com Variante e Selecao, access policies do Key Vault). As grades que dependem de seleção (atribuições herdadas, PIM, visão por identidade) são exportadas com `-SelectionVariants 1–5` (primeiras linhas da origem) ou `-Override '{"Sel_pnf":"<id-do-principal>"}'`; as leituras ficam nas assinaturas aprovadas.
- **Opções:** `-SelectionVariants 0–5`, `-Include`/`-Kind`, `-MaxRequests`, `-Release`/`-TemplatePath`, `-ExcelPath`; veja `Get-Help ./scripts/Export-AzureWorkbookData-v1.0.14.ps1 -Full`.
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

- As grades mostram até 1.000 linhas; o exportador com `-Full` lê todas (paginação das grades de API não exercitada além de 115 atribuições). Ordenar não é priorizar.
- O Resource Graph aceita 1.000 assinaturas por consulta; alguns painéis ARM leem só a primeira página.
- O template fica abaixo de 2.000.000 bytes e os templates 1.0.11 foram implantados; o limite exato do serviço não é documentado, então templates futuros maiores podem ser rejeitados.

## Aviso, uso de IA e atribuições

Mantido por Fabio Rodrigues Vieira Costa, sem garantia ([aviso legal](../../DISCLAIMER.md#aviso-legal), [licença MIT](../../LICENSE)); o aviso de IA está no topo deste guia. O workbook executa consultas predefinidas sem IA generativa. As capturas em `media/` são reais (laboratório). Exportações e capturas contêm nomes e IDs: mantenha-as privadas e nunca publique credenciais.
