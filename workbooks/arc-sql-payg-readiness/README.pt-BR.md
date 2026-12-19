# SQL Server habilitado pelo Azure Arc – Workbook de prontidão PAYG

Azure Workbook que mostra, em um só lugar, o quão prontas estão as suas **instâncias SQL Server habilitadas pelo Azure Arc** para o licenciamento **pay-as-you-go (PAYG)** e o que verificar antes e depois da transição.

> **Projeto pessoal e independente.** Este workbook não é produto nem documentação oficial da Microsoft e não tem endosso institucional. Veja o [aviso legal](../../DISCLAIMER.md#aviso-legal) e a [política de segurança](../../SECURITY.md#política-de-segurança).
>
> **Apoio de IA e revisão humana.** O GitHub Copilot no VS Code auxiliou na elaboração. O workbook executa consultas predefinidas sem IA generativa. Confira os resultados nas fontes oficiais e teste fora de produção. Mantenha privados os dados, as exportações e os diagnósticos do ambiente.
>
> **Escopo:** os números de núcleos são estimativas. Confirme os direitos pelo seu processo de licenciamento e os valores no Cost Management.

**Versão:** 2.5.3 · **Idiomas:** English / Português (troque no parâmetro *Language*) · **Modo:** consultas somente leitura (Azure Resource Graph). Implantar ou salvar cria ou atualiza um recurso de workbook, sem alterar os servidores inventariados ou seu licenciamento.

[English](README.md) · [Changelog](CHANGELOG.md) · Arquivo do workbook: [`arc-sql-payg-readiness-workbook.json`](../arc-sql-payg-readiness-workbook.json)

Para publicar, siga o [fluxo de registro de revisões](CHANGELOG.md#azure-revision-tracking). Registre a revisão atualmente publicada no Azure na nova linha editorial **antes** de salvar; o Azure gera a próxima revisão automaticamente. Publicar no GitHub, por si só, não atualiza um workbook implantado.

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-sql-payg-readiness-azuredeploy.json)

## O que ele responde
- Quais instâncias SQL Server com Arc já são PAYG, quais não são e quais tipos de licença estão em uso (LicenseOnly, Paid, PAYG).
- Quais hosts a versão fixa do exemplo `manage-payg-transition.ps1` da Microsoft poderia selecionar e quais precisam de revisão primeiro.
- Quais sinais verificar antes da transição: extensão SQL, ESU para SQL Server 2014/2016, **consentimento CSP para cobrança PAYG recorrente**, conectividade, alinhamento de planos pCore e tags de implantação automática.
- Aproximação de capacidade de núcleos por host (mínimo 4; Standard 24 até SQL Server 2022 e 32 para 2025 em VMs e formato desconhecido, todos os núcleos físicos em máquinas físicas; edições gratuitas 0), preservando valores desconhecidos, e sinais de VM x físico. Não representa requisito de licenciamento nem medidor de cobrança.

Os limites Standard descrevem a [capacidade computacional do mecanismo](https://learn.microsoft.com/sql/sql-server/compute-capacity-limits-by-edition-of-sql-server), não um teto universal de cobrança. Hosts mistos usam o limite das suas instâncias Standard, não a versão de uma instância Developer. Reconcilie o licenciamento de hosts físicos e VMs separadamente com o [Microsoft Learn](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing) e o Cost Management. Em máquinas físicas o teto não é aplicado: a Learn diz que um host físico sem VMs é cobrado por todos os núcleos físicos com base na maior edição instalada (verificado em 2026-11-13). Sockets não são avaliados. Verificado em 2026-11-06.

**Evidência de conexão:** um recurso de máquina pode existir no [inventário conectado do Configuration Manager](https://learn.microsoft.com/azure/azure-arc/servers/configuration-manager-connector-overview#view-machine-inventory) sem telemetria de agente no dispositivo. Status ausente ou `AwaitingConnection` exige validação e não comprova desconexão. As instâncias e extensões SQL continuam sendo a base da análise. Os dias em um estado do Arc não definem o intervalo de cobrança. Confira uso e valores separadamente com o [FAQ de cobrança da Microsoft](https://learn.microsoft.com/sql/sql-server/azure-arc/faq#pay-as-you-go-billing).

## Caminho guiado (8 passos)
1. **Escopo**: selecione as assinaturas.
2. **Linha de base** (Resumo): compare hosts com instância SQL e hosts com máquina Arc no ARG. Revise conexões Arc não confirmadas, a distribuição de licenças e os hosts de alta prioridade.
3. **Corrigir a base** (Inventário, Validações): hosts sem máquina Arc, agentes desconectados, extensão ausente.
4. **Triagem** (Revisão PAYG): 🔴 e depois 🟠; decida quais hosts excluir.
5. **Núcleos** (Arquitetura): VM x físico, estimativa de núcleos, pCore.
6. **Pré-requisitos** (Validações): ESU, consentimento CSP, tags, SQLServerLicense, pCore.
7. **Simulação**: script oficial com `-ReportOnly`, comparado com *Script selecionaria (ARG)*.
8. **Piloto e confirmação**: `-WaitForCompletion` em um conjunto pequeno, Cost Management, tag de auto-deploy.

A aba *Como usar* explica cada passo (onde olhar, o que fazer, quando está pronto) e tem botões que levam a cada aba e links para o script e as páginas do Microsoft Learn.

## Scripts de snapshot antes/depois (opcional, fora do workbook)

O workbook consulta mudanças recentes do plano de controle em `resourcechanges`. O [Microsoft Learn](https://learn.microsoft.com/azure/governance/resource-graph/changes/resource-graph-changes) documenta 14 dias de histórico consultável (verificado em 2026-12-19). Registros ou valores podem estar ausentes ou truncados. Não receber resultados não comprova ausência de mudanças nem estabelece o uso faturado.

Use o [exportador](../../scripts/Export-ArcSqlPaygSnapshot.ps1) opcional quando precisar comparar o estado antes/depois de PAYG direto ou de uma licença de núcleos físicos. Ele usa PowerShell 7 e Az.Accounts com contexto existente, lê o ARG e grava CSV locais. O [comparador](../../scripts/Compare-ArcSqlPaygSnapshot.ps1) funciona offline. Execute da raiz do repositório, com o mesmo escopo explícito de assinatura nas duas capturas:

```powershell
$subscriptionId = '<subscription-id>'
$before = .\scripts\Export-ArcSqlPaygSnapshot.ps1 -Label Before -Subscriptions $subscriptionId
# Após uma mudança autorizada separadamente, aguarde o estado esperado aparecer no ARG.
$after = .\scripts\Export-ArcSqlPaygSnapshot.ps1 -Label After -Subscriptions $subscriptionId
.\scripts\Compare-ArcSqlPaygSnapshot.ps1 -Before $before -After $after
```

- Uma linha por host. `Scenario`: `DirectPAYG` (LicenseType PAYG), `PhysicalCoreLicense` (UsePhysicalCoreLicense aplicado), `NotPAYG`, `Unknown` (sem máquina Arc ou sem extensão).
- `Check` é `OK` ou `ATTENTION`. A coluna `Findings` também informa códigos como `CONSENT_NOT_REPORTED`, que sozinhos não alteram `Check`.
- O Compare lista transições de cenário, campos alterados por host e, com `-PlannedHostsCsv` (coluna `MachineName` ou `HostId`), se cada host planejado está `CONVERTED`, `CONVERTED_WITH_ATTENTION`, `NOT_CONVERTED` ou `NOT_FOUND_AFTER`.
- O exportador segue os tokens de continuação disponíveis e não grava snapshot parcial. Os resultados do ARG podem estar defasados, e as quatro leituras não formam uma visão atômica do ambiente. Use a mesma versão do exportador nas duas capturas para evitar interpretar mudanças na estimativa como mudanças no host.
- Os CSV podem conter nomes de hosts e IDs de assinaturas. Mantenha-os fora do Git e descarte-os após a comparação, salvo exigência de retenção aprovada. Veja os [testes offline](../../scripts/Test-ArcSqlPaygSnapshot.Tests.ps1).

## Abas
| Aba | Uso |
|---|---|
| Como usar | Objetivo, caminho guiado de 8 passos com links diretos, limites |
| Resumo | Hosts com instância SQL, hosts com máquina Arc no ARG, instâncias sem máquina visível, conexões Arc não confirmadas, distribuição de licenças, versões e situação de suporte |
| Revisão PAYG / exportações | Prioridade por host, o que o script converteria, próxima ação, pendências |
| Inventário completo / exportação | Evidências por host, com busca e opção de exportação. A configuração de 10.000 linhas não garante resultados completos |
| Arquitetura / dimensionamento | Sinal VM x físico, estimativa de núcleos, opções pCore e virtualização ilimitada |
| SQL em VMs Azure | `Microsoft.SqlVirtualMachine` (VMs do Azure, não Arc): PAYG / AHUB / DR por edição e lista de revisão de edições pagas. Valores ausentes e as comparações defensivas com `NotSet` e `Unknown` aparecem como Not reported. Esses dois valores não constam nos [enums da API 2023-10-01](https://learn.microsoft.com/azure/templates/microsoft.sqlvirtualmachine/2023-10-01/sqlvirtualmachines) |
| Validações | ESU, consentimento CSP, conectividade, pCore, tags de implantação, extensão ausente, histórico de mudanças PAYG (ARG `resourcechanges`) |
| Referências | Documentação oficial utilizada |

## Requisitos
- Azure Reader (ou superior) nas assinaturas selecionadas.
- Acesso ao Azure Resource Graph. O workbook não exige outro provedor de recursos nem agente.
- Servidores e instâncias SQL já integrados ao Azure Arc com a extensão do SQL Server.

## Importação
1. Portal do Azure → **Monitor** (ou **Azure Arc**) → **Workbooks** → **Novo**.
2. Abra o **Editor avançado** (`</>`), escolha **Modelo da galeria**, cole o conteúdo de [`arc-sql-payg-readiness-workbook.json`](../arc-sql-payg-readiness-workbook.json) e selecione **Aplicar**.
3. Selecione **Salvar**, escolha a assinatura, o grupo de recursos e a região.

Para **atualizar via ARM**, reutilize o GUID do recurso existente:

```azurecli
az deployment group create --resource-group <resource-group> --template-file templates/arc-sql-payg-readiness-azuredeploy.json --parameters workbookId=<existing-workbook-guid>
```

Se omitido, o padrão `newGuid()` cria outro workbook; veja o [comportamento ARM](https://learn.microsoft.com/azure/azure-resource-manager/templates/template-functions-string#newguid) (verificado em 2026-11-06). Faça backup do recurso atual antes de atualizar. Para reproduzir implantações com templates remotos, substitua `main` pelo SHA do commit revisado. Preserve o template anterior e o mesmo GUID para rollback.

## Validação realizada
- A aba Validações contém até 10 consultas. Limite as requisições simultâneas, em especial ao testar várias abas. O validador repete a requisição que recebeu HTTP 429 com base nos cabeçalhos de repetição ou de cota, quando disponíveis. Consulte as [orientações sobre throttling do ARG](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/concepts/guidance-for-throttled-requests).
- Scripts de teste: [`scripts/Test-ArcWorkbookQueries.ps1`](../../scripts/Test-ArcWorkbookQueries.ps1).
- O validador aplica `-SetParam` antes da resolução dos parâmetros dependentes e termina com **1** para falhas de consulta, tokens não resolvidos ou falhas de parâmetro; caso contrário, **0**. As falhas de parâmetro aparecem no CSV e no resumo final em vermelho. Testes de regressão offline com mocks: `pwsh -NoProfile -File .\scripts\Test-ArcWorkbookQueries.Tests.ps1` (a partir da raiz do repositório).
- Parâmetros que aguardam apenas valores exportados pela seleção de linha de consultas aparecem como **Skipped (aguarda seleção)**, sem reprovar a execução normal; os nomes exportados são descobertos pelos metadados das consultas. A validação de drill-down continua rigorosa, e tokens não resolvidos que não venham da seleção continuam reprovando a execução.
- Um laboratório pequeno não comprova o comportamento em escala. Valide no seu ambiente antes de usar os resultados em decisões.

O validador usa metadados REST de paginação do ARG; resultados **INCOMPLETE** reprovam a validação, inclusive em Burst. Consultas de inventário/revisão por host preservam `id` para tokens de continuação. Configurar a grade para 10.000 linhas não garante que a fonte retornou todos os registros. Veja [paginação ARG](https://learn.microsoft.com/azure/governance/resource-graph/concepts/work-with-data) e [limites de workbooks](https://learn.microsoft.com/azure/azure-monitor/visualize/workbooks-limits) (verificado em 2026-11-06).

Execute `-DryRun`, modo normal e `-Burst` nos dois idiomas, com escopo explícito em `-Subscriptions <subscription-id>`. Teste também todas as abas e botões do caminho guiado no portal; testes de API não verificam renderização nem navegação.

## Documentação oficial
- [Gerenciar licença e cobrança do SQL Server](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing)
- [Transição para pay-as-you-go](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition)
- [Implantação automática da extensão do SQL Server](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-autodeploy)
- [Gerenciar o tipo de licença em escala](https://learn.microsoft.com/sql/sql-server/manage-license-type-at-scale)
- [Extended Security Updates](https://learn.microsoft.com/sql/sql-server/azure-arc/extended-security-updates)
- [`manage-payg-transition.ps1` (sql-server-samples)](https://github.com/microsoft/sql-server-samples/blob/e1163bff690ef8b3109d83dd139ffdf1a40219da/samples/manage/manage-payg-transition/manage-payg-transition.ps1)

## Limites conhecidos
- A coluna "O script converteria?" estima a seleção do exemplo fixado no commit `e1163bf`. Ela não executa o script nem prevê o resultado da transição. O exemplo atual da Microsoft documenta um [fluxo separado para consentimento de cobrança recorrente](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition#recurring-billing-consent). Revise o procedimento aplicável e obtenha aprovação antes de alterar o ambiente.
- O workbook não enxerga direitos (Software Assurance), cobrança nem contratos CSP.
- As dicas de ESU na grade não trazem datas. Segundo as páginas de ciclo de vida do Microsoft Learn (verificado em 10/11/2026), o suporte estendido terminou para o [SQL Server 2014](https://learn.microsoft.com/lifecycle/products/sql-server-2014) em 09/07/2024 e para o [SQL Server 2016](https://learn.microsoft.com/lifecycle/products/sql-server-2016) em 14/07/2026; os limites dos anos de ESU não foram verificados aqui.
- A Microsoft documenta as configurações livres da extensão SQL `LicenseType`, `UsePhysicalCoreLicense.IsApplied` e `enableExtendedSecurityUpdates` nos [exemplos de configuração](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-configuration#query-the-sql-server-configuration). A [orientação sobre consentimento e o exemplo vinculado](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition#recurring-billing-consent) cobrem `ConsentToRecurringPAYG.Consented` (verificado em 2026-12-19). O validador compartilhado apresenta essas configurações como `DOCUMENTED`, inclusive quando comparadas com chaves do histórico. Elas não são campos tipados do ARM e podem não aparecer no ARG. `Unknown` e `NotSet` são reportados como `DEFENSIVE`, não como valores do enum.
- Para pCore, o workbook compara os planos dos [recursos SQLServerLicense](https://learn.microsoft.com/azure/templates/microsoft.azurearcdata/2026-01-01/sqlserverlicenses) em `Activated` visíveis na mesma assinatura. Valide o escopo e a cobertura separadamente. Um plano coincidente não comprova que a licença cubra o host.
- O Azure Resource Graph retorna no máximo 1.000 registros por requisição. Ainda não foi verificado se a grade do Workbooks pagina até as 10.000 linhas configuradas. Confirme a completude em ambientes grandes antes de usar a exportação.
