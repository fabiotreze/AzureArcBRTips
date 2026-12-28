# Azure Arc SQL Server PAYG Readiness

> Conteúdo criado com assistência de IA; o conteúdo gerado por IA pode conter imprecisões. Revise os resultados antes de compartilhar ou usar. A análise dos resultados, o destino e a forma de uso são responsabilidade de quem os utiliza.
>
> Projeto independente, não afiliado nem endossado pela Microsoft. [Aviso legal](../../DISCLAIMER.md#aviso-legal) · [Política de segurança](../../SECURITY.md#política-de-segurança)

**Versão atual: 2.11.5** · **Idioma:** português (Brasil) · **Modo:** consultas somente leitura (Azure Resource Graph). Implantar ou salvar cria ou atualiza um recurso de workbook; servidores e licenciamento não são alterados.

[Changelog](CHANGELOG.md) · [Referências](REFERENCES.pt-BR.md) · Arquivo do workbook: [`arc-sql-payg-readiness-workbook-pt-br.json`](../arc-sql-payg-readiness-workbook-pt-br.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-sql-payg-readiness-pt-br-azuredeploy.json)

## O que ele responde

O quanto as **instâncias do SQL Server habilitadas pelo Azure Arc** estão prontas para o **pagamento conforme o uso (PAYG)**:

- Tipos de licença em uso (LicenseOnly, Paid, PAYG) e hosts sem máquina Arc, sem conexão Arc ou sem extensão SQL.
- Quais hosts o exemplo fixado `manage-payg-transition.ps1` da Microsoft poderia selecionar — aproximação própria, sem executar nem depender do script (veja Limites).
- Pré-requisitos: extensão SQL, ESU (SQL Server 2014/2016), **consentimento CSP para cobrança PAYG recorrente**, conectividade, plano pCore, tags de implantação automática.
- Uma estimativa de núcleos por host (não é requisito de licenciamento nem medidor de cobrança).

## Caminho rápido

1. Selecione as assinaturas e abra **Como usar**; use a barra superior para seguir os passos descritos no guia. Ligue **Orientações** (On) para ver o texto completo.
2. **Revisão PAYG:** leia *ArcStatus*, *ExtensionState*, *ConversionRisk* e *ReviewReasons* de cada host.
3. **Simulação:** script oficial com `-ReportOnly`, comparado com *Script selecionaria (ARG)*.
4. **Piloto e confirmação:** `-WaitForCompletion` em um conjunto pequeno, Cost Management, tag de implantação automática.

## Abas

| Aba | Uso |
|---|---|
| Como usar | Caminho de 8 passos e botões |
| Resumo | Hosts SQL x máquinas Arc, conexão, extensão, licenças, versões e suporte. Mostra as contagens informativas de hosts com versão da extensão não reportada ou data de lançamento não confirmada. |
| Revisão PAYG | Fatos por host, seleção do script, risco da conversão, próxima ação; pendências de reconciliação |
| Inventário | Evidências por host, busca, exportação |
| Arquitetura e núcleos | VM x físico, núcleos, pCore, virtualização ilimitada |
| SQL em VMs do Azure | `Microsoft.SqlVirtualMachine` (não Arc): PAYG, AHUB e DR por edição |
| Validações | ESU, consentimento CSP, conectividade, SO e suporte do agente, pCore, tags, extensão, histórico de mudanças PAYG |
| Referências | Roteiro de execução, fontes, cinco últimas versões |

## Requisitos e permissões

- **Leitor** (Reader) ou superior nas assinaturas selecionadas, para o Azure Resource Graph; sem outro provedor nem agente.
- Instâncias do SQL Server no Azure Arc com a extensão do SQL Server.
- Scripts opcionais: PowerShell 7 e Az.Accounts.

## Implantação e importação

- **Deploy to Azure** usa o [template ARM em português](../../templates/arc-sql-payg-readiness-pt-br-azuredeploy.json) de `main`. Disponibilidade não implica validação no portal. Esta edição é independente, sem troca de idioma.
- Portal: **Monitor** (ou **Azure Arc**) → **Workbooks** → **Novo** → **Editor avançado** (`</>`) → **Modelo da galeria** → cole [`arc-sql-payg-readiness-workbook-pt-br.json`](../arc-sql-payg-readiness-workbook-pt-br.json) → **Aplicar** → **Salvar**.

**Atualizar via ARM:** reutilize o GUID desta edição; sem ele, [`newGuid()`](https://learn.microsoft.com/azure/azure-resource-manager/templates/template-functions-string#newguid) cria outro workbook. Faça backup antes; fixe templates remotos em um commit revisado. Um push no GitHub não atualiza um workbook implantado.

```azurecli
az deployment group create --resource-group <resource-group> --template-file templates/arc-sql-payg-readiness-pt-br-azuredeploy.json --parameters workbookId=<existing-workbook-guid>
```

## Interpretação

- **Sem prioridade nem pontuação próprias.** As linhas são ordenadas por *CoreEstimateNotBilling* (maior primeiro) e depois por *MachineName*.
- **Ícones** (o texto sempre aparece ao lado): *success* = estado esperado (`Connected`, `Succeeded`, sem sinal de risco, requisito documentado atendido); *warning* = diferente do esperado ou requisito documentado não atendido; *critical* = falha informada pela própria fonte (`Failed`); *info* = fato registrado; *unknown* = sem dado ou não visível.
- **ReviewReasons** registra sinais como problemas de conexão, extensão ou licença. As *Pendências de reconciliação* também incluem hosts fora de PAYG que o script não selecionaria.
- **Grade de ativos conectados:** exclui Server+CAL e exige extensão `Succeeded`. Revisão PAYG, Pendências e Inventário sinalizam [Server+CAL](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing#server-cal) em hosts `Paid` ou `PAYG`.
- **Envio no Inventário:** `LastUsageUpload` é o último envio de uso observado por host (UTC), em qualquer licença. `UsageUploadResult` e `UsageUploadDay` vêm da [mensagem da extensão](https://learn.microsoft.com/sql/sql-server/azure-arc/troubleshoot-extension#query-unhealthy-extensions-using-azure-resource-graph). O [alerta PAYG de 24 h](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing#pay-as-you-go-networking-requirements) continua em Suporte da plataforma.
- **Instâncias:** as contagens separam Database Engine de [serviços associados](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing#manage-sql-server-associated-services). O Inventário sinaliza divergências nas projeções FCI e mantém a estimativa anterior.
- **Estimativa de núcleos** (não é cobrança):

| Host | Estimativa |
|---|---|
| Qualquer | Mínimo 4; valores desconhecidos preservados |
| Standard (VM, físico ou formato desconhecido) | Até 24 até o SQL Server 2022, 32 no 2025 ([capacidade computacional do mecanismo](https://learn.microsoft.com/sql/sql-server/compute-capacity-limits-by-edition-of-sql-server); [cobrança no Learn](https://learn.microsoft.com/pt-br/sql/sql-server/azure-arc/manage-license-billing) cita 24 núcleos virtuais ou físicos; verificado em 2026-12-23) |
| Físico, demais edições | Todos os núcleos físicos (Learn: host sem VMs é cobrado por todos eles na maior edição; verificado em 2026-11-13) |
| Só edições gratuitas | 0 |

- Status ausente ou `AwaitingConnection` exige validação e não é achado de desconexão. Dias em um estado do Arc não são o intervalo de cobrança ([FAQ de cobrança](https://learn.microsoft.com/sql/sql-server/azure-arc/faq#pay-as-you-go-billing)).

## Etapas opcionais

**Snapshots antes/depois.** `resourcechanges` guarda 14 dias e pode omitir registros ([Learn](https://learn.microsoft.com/azure/governance/resource-graph/changes/resource-graph-changes), verificado em 2026-12-19). Para registrar mudanças PAYG ou pCore, use o [exportador](../../scripts/Export-ArcSqlPaygSnapshot.ps1) somente leitura e o [comparador](../../scripts/Compare-ArcSqlPaygSnapshot.ps1) offline na raiz do repositório (PowerShell 7, Az.Accounts):

```powershell
$subscriptionId = '<subscription-id>'
$before = ./scripts/Export-ArcSqlPaygSnapshot.ps1 -Label Before -Subscriptions $subscriptionId
# depois que a mudança, autorizada separadamente, aparecer no ARG:
$after = ./scripts/Export-ArcSqlPaygSnapshot.ps1 -Label After -Subscriptions $subscriptionId
./scripts/Compare-ArcSqlPaygSnapshot.ps1 -Before $before -After $after
```

Mantenha privados o CSV e seu `.csv.scope.json`. Escopos solicitados diferentes bloqueiam a comparação; metadados ausentes geram aviso. Escopos iguais não verificam visibilidade. `Added`/`Removed` indicam presença em apenas uma captura. CSVs vazios mantêm o cabeçalho.

Compare `LicenseType` e revise hosts *ATTENTION*. `-PlannedHostsCsv <arquivo>` exige `HostId` ou `MachineName` por host. Verifica configuração observada, não cobrança nem transições. Use `HostId` para `AMBIGUOUS_AFTER`; revise pCore sem plano PAYG ativo coincidente.

**Verificações de consulta.** Comece pelo lint offline (HTTP 429 tem nova tentativa):

```powershell
$wb = './workbooks/arc-sql-payg-readiness-workbook-pt-br.json'
./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -DryRun -Language PT
./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Language PT
./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Burst -Language PT
```

Confira "No failed queries or parameter failures." e saída `0`. Mantenha `./workbook-test-results/` privado.

## Recursos em preview

| Item | Onde é usado | Fonte | Estado |
|---|---|---|---|
| Extensão do Azure para SQL Server no Linux | Inventário e Validações incluem evidências da extensão Linux | [Notas de versão](https://learn.microsoft.com/sql/sql-server/azure-arc/release-notes#preview) | Preview (verificado em 2026-12-28) |

## Validação realizada

- Na 2.6.3 (2026-12-21), o usuário implantou as duas edições com **Deploy to Azure**. A amostra em laboratório abriu o Inventário a partir de Como usar, com escopo All, e retornou hosts SQL do Arc.
- Verificações offline anteriores cobriram templates, filtros, navegação, consultas e ícones. Em simulação, *Pendências de reconciliação* retornou as mesmas linhas da 2.5.3.
- O [validador](../../scripts/Test-ArcWorkbookQueries.ps1) compartilhado executa as consultas somente leitura; resultados **INCOMPLETE** reprovam. Um laboratório pequeno não comprova o comportamento em escala.
- As duas edições passaram na validação offline. Falta conferir o envio em laboratório, executar as consultas ao vivo e testar a implantação no portal.

## Documentação oficial

- [Gerenciar licença e cobrança do SQL Server](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing)
- [Transição para pagamento conforme o uso](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition)
- [Implantação automática da extensão do SQL Server](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-autodeploy)
- [Gerenciar o tipo de licença em escala](https://learn.microsoft.com/sql/sql-server/manage-license-type-at-scale)
- [Atualizações de Segurança Estendidas](https://learn.microsoft.com/sql/sql-server/azure-arc/extended-security-updates)
- [`manage-payg-transition.ps1` (sql-server-samples)](https://github.com/microsoft/sql-server-samples/blob/e1163bff690ef8b3109d83dd139ffdf1a40219da/samples/manage/manage-payg-transition/manage-payg-transition.ps1)
- [Renderizadores e nomes de ícones dos workbooks](https://learn.microsoft.com/azure/azure-monitor/visualize/workbooks-renderers)

## Limites

- **Este workbook não executa, não chama e não depende do `manage-payg-transition.ps1`.** *Script selecionaria (ARG)* aproxima o [filtro inicial do script para Arc](https://github.com/microsoft/sql-server-samples/blob/e1163bff690ef8b3109d83dd139ffdf1a40219da/samples/manage/manage-payg-transition/manage-payg-transition.ps1#L1794-L1824). As listas podem divergir (script cruza por nome; workbook, por ID). Compare com o CSV de `-ReportOnly`; nenhuma lista confirma elegibilidade, autorização ou cobrança. Revise separadamente o [consentimento de cobrança recorrente](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-pay-as-you-go-transition#recurring-billing-consent).
- Direitos (Software Assurance), cobrança e contratos CSP não são visíveis.
- Dicas de ESU não calculam elegibilidade. O suporte estendido terminou em julho de 2024 para [SQL Server 2014](https://learn.microsoft.com/lifecycle/products/sql-server-2014) e julho de 2026 para [SQL Server 2016](https://learn.microsoft.com/lifecycle/products/sql-server-2016) (verificado em 2026-12-25). Confira as datas de cobrança separadamente.
- `LicenseType`, `UsePhysicalCoreLicense.IsApplied`, `enableExtendedSecurityUpdates` e `ConsentToRecurringPAYG.Consented` são configurações livres ([configuração](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-configuration#query-the-sql-server-configuration)), não propriedades tipadas do ARM; o ARG pode omiti-las.
- O pCore compara [planos SQLServerLicense](https://learn.microsoft.com/azure/templates/microsoft.azurearcdata/2026-01-01/sqlserverlicenses) em `Activated` no tenant, assinatura ou grupo de recursos correspondente. Coincidência é candidata, não cobertura.
- As tabelas de lançamento são estáticas. Versões não mapeadas e meses no limite exigem conferência na fonte, sem veredito de suporte.
- O ARG retorna no máximo 1.000 registros por requisição; a paginação até as 10.000 linhas configuradas na grade não foi verificada ([limites de workbooks](https://learn.microsoft.com/azure/azure-monitor/visualize/workbooks-limits)). Confirme a completude antes de usar uma exportação.

## Aviso, uso de IA e atribuições

O aviso de IA está no topo deste guia e no rodapé do workbook; os detalhes das ferramentas estão no [aviso legal](../../DISCLAIMER.md#aviso-legal). O workbook executa consultas predefinidas e não usa IA generativa durante a execução. Nomes e marcas de terceiros pertencem aos seus titulares. Código: [LICENSE](../../LICENSE); documentação: [LICENSE-DOCS](../../LICENSE-DOCS).
