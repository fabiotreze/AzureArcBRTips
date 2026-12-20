# SQL Server habilitado pelo Azure Arc – Workbook de prontidão PAYG

> **Projeto pessoal e independente**: não é produto nem documentação oficial da Microsoft e não tem endosso institucional ([aviso legal](../../DISCLAIMER.md#aviso-legal) · [política de segurança](../../SECURITY.md#política-de-segurança)). O GitHub Copilot no VS Code auxiliou na elaboração, com revisão humana; o workbook executa consultas predefinidas, sem IA generativa. Confira os resultados nas fontes oficiais e teste fora de produção. Os números de núcleos são estimativas: confirme os direitos no seu processo de licenciamento e os valores no Cost Management. Mantenha privados os dados, as exportações e os diagnósticos do ambiente.

**Versão atual: 2.5.3** · **Idiomas:** English / Português · **Modo:** consultas somente leitura (Azure Resource Graph). Implantar ou salvar cria ou atualiza um recurso de workbook; servidores e licenciamento não são alterados.

[English](README.md) · [Português](README.pt-BR.md) · [Changelog](CHANGELOG.md) · Arquivo do workbook: [`arc-sql-payg-readiness-workbook.json`](../arc-sql-payg-readiness-workbook.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-sql-payg-readiness-azuredeploy.json)

## O que ele responde

O quanto as **instâncias do SQL Server habilitadas pelo Azure Arc** estão prontas para o **pagamento conforme o uso (PAYG)**:

- Tipos de licença em uso (LicenseOnly, Paid, PAYG).
- Quais hosts o exemplo fixado `manage-payg-transition.ps1` da Microsoft poderia selecionar e quais precisam de revisão antes.
- Pré-requisitos: extensão SQL, ESU (SQL Server 2014/2016), **consentimento CSP para cobrança PAYG recorrente**, conectividade, plano pCore, tags de implantação automática.
- Uma estimativa de núcleos por host (não é requisito de licenciamento nem medidor de cobrança):

| Host | Estimativa |
|---|---|
| Qualquer | Mínimo 4; valores desconhecidos preservados |
| VM ou formato desconhecido, Standard | Até 24 até o SQL Server 2022, 32 no 2025 ([capacidade computacional do mecanismo](https://learn.microsoft.com/sql/sql-server/compute-capacity-limits-by-edition-of-sql-server), não teto de cobrança) |
| Físico | Todos os núcleos físicos (Learn: host sem VMs é cobrado por todos eles na maior edição; verificado em 2026-11-13) |
| Só edições gratuitas | 0 |

Hosts mistos usam o limite das instâncias Standard; sockets não são avaliados. Reconcilie com o [Microsoft Learn](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing) e o Cost Management (verificado em 2026-11-06).

Status ausente ou `AwaitingConnection` exige validação e não é achado de desconexão (o [inventário do Configuration Manager](https://learn.microsoft.com/azure/azure-arc/servers/configuration-manager-connector-overview#view-machine-inventory) não tem telemetria de agente). Dias em um estado do Arc não são o intervalo de cobrança ([FAQ de cobrança](https://learn.microsoft.com/sql/sql-server/azure-arc/faq#pay-as-you-go-billing)).

## Caminho rápido

1. Selecione as assinaturas e siga os 8 passos de **Como usar** (os botões abrem cada aba).
2. **Simulação**: script oficial com `-ReportOnly`, comparado com *Script selecionaria (ARG)*.
3. **Piloto e confirmação**: `-WaitForCompletion` em um conjunto pequeno, Cost Management, tag de implantação automática.

### Snapshot antes/depois (opcional)

`resourcechanges` guarda 14 dias de histórico ([Learn](https://learn.microsoft.com/azure/governance/resource-graph/changes/resource-graph-changes), verificado em 2026-12-19) e pode omitir registros. Para registrar uma mudança para PAYG direto ou licença de núcleos físicos, execute o [exportador](../../scripts/Export-ArcSqlPaygSnapshot.ps1) somente leitura e o [comparador](../../scripts/Compare-ArcSqlPaygSnapshot.ps1) offline a partir da raiz do repositório, em uma sessão do PowerShell 7 com Az.Accounts.

1. **Antes**: uma linha por host.

   ```powershell
   $subscriptionId = '<subscription-id>'
   $before = ./scripts/Export-ArcSqlPaygSnapshot.ps1 -Label Before -Subscriptions $subscriptionId
   ```

   Resultado: `./arc-payg-snapshots/snapshot_Before_<timestamp>.csv`. Confira: sem o aviso "Some subscriptions returned no Arc data".

2. **Depois**: quando a mudança, autorizada separadamente, aparecer no ARG.

   ```powershell
   $after = ./scripts/Export-ArcSqlPaygSnapshot.ps1 -Label After -Subscriptions $subscriptionId
   ```

   Resultado: `snapshot_After_<timestamp>.csv`. Confira: o mesmo do passo 1.

3. **Comparar** (offline).

   ```powershell
   ./scripts/Compare-ArcSqlPaygSnapshot.ps1 -Before $before -After $after
   ```

   Resultado: transições de cenário na tela e `compare_<timestamp>.csv`. Confira: hosts convertidos mostram `NotPAYG -> DirectPAYG` ou `NotPAYG -> PhysicalCoreLicense`; revise cada host *ATTENTION*.

<details>
<summary>Colunas, opções e casos de borda</summary>

| Item | Significado |
|---|---|
| `Scenario` | `DirectPAYG` (LicenseType PAYG), `PhysicalCoreLicense` (UsePhysicalCoreLicense aplicado), `NotPAYG`, `Unknown` (sem máquina Arc ou extensão) |
| `Check` | `OK` ou `ATTENTION`; códigos informativos em `Findings`, como `CONSENT_NOT_REPORTED`, não o alteram |
| `-PlannedHostsCsv <arquivo>` | Comparador: os hosts planejados (coluna `MachineName` ou `HostId`) recebem `CONVERTED`, `CONVERTED_WITH_ATTENTION`, `NOT_CONVERTED` ou `NOT_FOUND_AFTER` |

Nenhum snapshot parcial é gravado; o ARG pode estar defasado e as quatro leituras não são atômicas. Use a mesma versão do exportador nas duas capturas. Os CSV têm nomes de hosts e IDs de assinaturas: mantenha-os fora do Git e exclua-os após o uso ([testes offline](../../scripts/Test-ArcSqlPaygSnapshot.Tests.ps1)).

</details>

## Abas

| Aba | Uso |
|---|---|
| Como usar | Caminho de 8 passos, limites |
| Resumo | Hosts SQL x máquinas Arc, conexões, distribuição de licenças, versões, suporte |
| Revisão PAYG / exportações | Prioridade, seleção do script, próxima ação |
| Inventário completo / exportação | Evidências por host, busca, exportação |
| Arquitetura / dimensionamento | VM x físico, núcleos, pCore, virtualização ilimitada |
| SQL em VMs Azure | `Microsoft.SqlVirtualMachine` (não Arc): PAYG / AHUB / DR por edição; ausente, `NotSet` e `Unknown` aparecem como Not reported (os dois últimos não são [enums da API](https://learn.microsoft.com/azure/templates/microsoft.sqlvirtualmachine/2023-10-01/sqlvirtualmachines)) |
| Validações externas | ESU, consentimento CSP, conectividade, pCore, tags, extensão, histórico de mudanças PAYG (até 10 consultas) |
| Referências / execução | Fontes |

## Requisitos

- **Leitor** (Reader) ou superior nas assinaturas selecionadas, para o Azure Resource Graph; sem outro provedor nem agente.
- Instâncias do SQL Server no Azure Arc com a extensão do SQL Server.
- Scripts opcionais: PowerShell 7 e Az.Accounts.

## Importação

- Botão **Deploy to Azure** acima, ou
- Portal: **Monitor** (ou **Azure Arc**) → **Workbooks** → **Novo** → **Editor avançado** (`</>`) → **Modelo da galeria** → cole [`arc-sql-payg-readiness-workbook.json`](../arc-sql-payg-readiness-workbook.json) → **Aplicar** → **Salvar**.

**Atualizar via ARM:** reutilize o GUID; sem ele, [`newGuid()`](https://learn.microsoft.com/azure/azure-resource-manager/templates/template-functions-string#newguid) cria outro workbook (verificado em 2026-11-06). Faça backup antes; fixe templates remotos em um commit revisado.

```azurecli
az deployment group create --resource-group <resource-group> --template-file templates/arc-sql-payg-readiness-azuredeploy.json --parameters workbookId=<existing-workbook-guid>
```

**Publicar:** registre a revisão publicada no Azure na nova linha editorial **antes** de salvar ([registro de revisões](CHANGELOG.md#azure-revision-tracking)). Um push no GitHub não atualiza o Azure.

## Validação realizada

O [validador](../../scripts/Test-ArcWorkbookQueries.ps1) compartilhado executa as consultas somente leitura; resultados **INCOMPLETE** reprovam (também no Burst), e as consultas por host preservam `id` para a paginação. Um laboratório pequeno não comprova o comportamento em escala.

### Execute as verificações (opcional)

A partir da raiz do repositório, no PowerShell 7 com Az.Accounts:

1. **Lint offline** (sem chamar o Azure).

   ```powershell
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath ./workbooks/arc-sql-payg-readiness-workbook.json -DryRun
   ```

   Confira: `$LASTEXITCODE` é `0`.

2. **Consultas em EN, PT e em paralelo** (`-Burst`; HTTP 429 tem nova tentativa, veja as [orientações sobre limitação](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/concepts/guidance-for-throttled-requests)).

   ```powershell
   $wb = './workbooks/arc-sql-payg-readiness-workbook.json'
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Language EN
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Language PT
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Burst
   ```

   Resultado: um `./workbook-test-results/results_<timestamp>.csv` por execução (mantenha privado). Confira: "No failed queries or parameter failures." e código de saída `0`; **Skipped (aguarda seleção)** só aguarda a seleção de uma linha.

Depois, clique em todas as abas e botões do caminho guiado no portal: testes de API não verificam renderização nem navegação.

## Documentação oficial

- [Gerenciar licença e cobrança do SQL Server](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing)
- [Transição para pagamento conforme o uso](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition)
- [Implantação automática da extensão do SQL Server](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-autodeploy)
- [Gerenciar o tipo de licença em escala](https://learn.microsoft.com/sql/sql-server/manage-license-type-at-scale)
- [Atualizações de Segurança Estendidas](https://learn.microsoft.com/sql/sql-server/azure-arc/extended-security-updates)
- [`manage-payg-transition.ps1` (sql-server-samples)](https://github.com/microsoft/sql-server-samples/blob/e1163bff690ef8b3109d83dd139ffdf1a40219da/samples/manage/manage-payg-transition/manage-payg-transition.ps1)

## Limites conhecidos

- *Script selecionaria (ARG)* aproxima o exemplo fixado no commit `e1163bf`; não o executa nem prevê o resultado. Revise o [fluxo separado de consentimento de cobrança recorrente](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition#recurring-billing-consent) e obtenha aprovação antes de qualquer mudança.
- Direitos (Software Assurance), cobrança e contratos CSP não são visíveis.
- As dicas de ESU não têm datas. Segundo o Learn (verificado em 2026-11-10), o suporte estendido terminou para o [SQL Server 2014](https://learn.microsoft.com/lifecycle/products/sql-server-2014) em 2024-07-09 e para o [SQL Server 2016](https://learn.microsoft.com/lifecycle/products/sql-server-2016) em 2026-07-14; os limites dos anos de ESU não foram verificados.
- `LicenseType`, `UsePhysicalCoreLicense.IsApplied`, `enableExtendedSecurityUpdates` ([exemplos de configuração](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-configuration#query-the-sql-server-configuration)) e `ConsentToRecurringPAYG.Consented` ([orientação sobre consentimento](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition#recurring-billing-consent), verificado em 2026-12-19) são livres (validador: `DOCUMENTED`), não propriedades tipadas do ARM; o ARG pode omiti-las. `Unknown`/`NotSet` são `DEFENSIVE`, não enums.
- O pCore compara os planos dos [recursos SQLServerLicense](https://learn.microsoft.com/azure/templates/microsoft.azurearcdata/2026-01-01/sqlserverlicenses) em `Activated` na mesma assinatura; coincidência não comprova cobertura.
- O ARG retorna no máximo 1.000 registros por requisição; a paginação até as 10.000 linhas configuradas na grade não foi verificada ([paginação do ARG](https://learn.microsoft.com/azure/governance/resource-graph/concepts/work-with-data), [limites de workbooks](https://learn.microsoft.com/azure/azure-monitor/visualize/workbooks-limits); verificado em 2026-11-06). Confirme a completude antes de usar uma exportação.
