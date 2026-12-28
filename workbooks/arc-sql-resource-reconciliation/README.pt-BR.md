# Azure Arc SQL Resource Reconciliation

> Conteúdo criado com assistência de IA; o conteúdo gerado por IA pode conter imprecisões. Revise os resultados antes de compartilhar ou usar. A análise dos resultados, o destino e a forma de uso são responsabilidade de quem os utiliza.
>
> Projeto independente, não afiliado nem endossado pela Microsoft. [Aviso legal](../../DISCLAIMER.md#aviso-legal) · [Política de segurança](../../SECURITY.md#política-de-segurança). Os achados são candidatos a investigação: confirme os relacionamentos com leituras diretas nos provedores de recursos antes de concluir. Mantenha privados os dados, as exportações e os diagnósticos do ambiente.

**Versão atual: 1.3.9** · **Idioma:** português (Brasil) · **Modo:** consultas somente leitura. Implantar ou salvar cria ou atualiza um recurso de workbook; servidores SQL e licenças não são alterados.

[Changelog](CHANGELOG.md) · [Referências](REFERENCES.pt-BR.md) · [JSON do workbook](../arc-sql-resource-reconciliation-workbook-pt-br.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-sql-resource-reconciliation-pt-br-azuredeploy.json)

## O que responde

- Quais recursos SQL têm relações de contêiner/pai ausentes ou inesperadas no Azure Resource Graph (ARG)?
- Quais instâncias têm host fora de Connected ou sem extensão SQL? Quais extensões reportam falhas?
- Quais metadados de FCI, grupo de disponibilidade ou licença estão incompletos, não saudáveis ou inconsistentes?

O workbook exclui contêineres conhecidos de Azure VM e não liga recursos de licença SQL ou ESU a máquinas.

## Caminho rápido

1. Implante ou importe o workbook; selecione as assinaturas na primeira linha.
2. Revise **Relacionamentos**, **Conectividade**, **FCI**, **Grupos de disponibilidade** e **Licenças**. Ligue **Orientações** (On) para detalhes, fontes e as 5 últimas versões.
3. Antes de agir sobre um achado, siga a aba **Guia de validação**: confira IDs, acesso e versão da API e leia filho e pai diretamente ([interpretação](#interpretação)).

## Abas

Modelo de recursos (tipos do ARG; setas do filho para o pai). Instância gerenciada de SQL, controlador de dados e recursos Kubernetes ficam fora do escopo.

```mermaid
flowchart TD
    M["Servidor Arc<br/>hybridcompute/machines"]
    X["Extensão SQL<br/>WindowsAgent.SqlServer ou LinuxAgent.SqlServer"]

    subgraph INST["Criados pela extensão: azurearcdata/sqlserverinstances"]
        I1["Instância autônoma"]
        I2["FCI<br/>consolidada + uma projeção por nó"]
        I3["Instância em AG"]
    end

    DB["Bancos<br/>sqlserverinstances/databases"]
    AG["Grupos de disponibilidade"]
    LIC["Licença SQL ou ESU<br/>metadados de escopo"]

    X -->|"instalada em"| M
    I1 -->|"containerResourceId"| M
    I2 -->|"containerResourceId"| M
    I3 -->|"containerResourceId"| M
    DB --> I1
    DB --> I2
    AG --> I3
    LIC -.->|"sem vínculo direto"| I1
```

| Aba | Achado | Sinaliza |
|---|---|---|
| Relacionamentos | Instância para contêiner | Contêiner ausente ou desconhecido e `DaysSinceInventory` |
| Relacionamentos | Banco/AG para instância | Instância pai ausente, sem contêiner ou em máquina ausente (candidato a órfão transitivo) |
| Relacionamentos | Extensão para máquina | Máquina Arc pai ausente do ARG |
| Relacionamentos | Host dos bancos | Conexão do host não confirmada (status ausente e `AwaitingConnection` são achados distintos), ou extensão SQL ausente ou fora de Succeeded |
| Conectividade | Status da instância | Instância ou sua máquina Arc fora de Connected (horário do inventário só como contexto) |
| Conectividade | Instância sem extensão | A máquina Arc existente não tem extensão SQL |
| Conectividade | Saúde da extensão e PAYG | [Saúde da extensão](https://learn.microsoft.com/sql/sql-server/azure-arc/troubleshoot-extension): 3 dias de calendário para `timestampUTC`, [indícios de causa](https://learn.microsoft.com/sql/sql-server/azure-arc/troubleshoot-telemetry-endpoint) e sem avaliar plugins. [PAYG](https://learn.microsoft.com/sql/sql-server/azure-arc/manage-license-billing#pay-as-you-go-networking-requirements): envio por host há mais de 24 h ou sem data, com `ArcStatus`. |
| FCI | Projeções | Metadados incompletos ou divergentes, projeção ausente, nó único ou ausência de projeção ativa observada |
| FCI | Host declarado / nó | Host declarado sem projeção de nó, ou projeção de nó fora dos hosts declarados |
| Grupos de disponibilidade | Saúde do AG | Review para `HEALTHY` e `NOT_HEALTHY` no mesmo AG. Warning quando todas as projeções são `NOT_HEALTHY`. |
| Grupos de disponibilidade | AG com réplica em FCI | Uma linha por ID do AG com réplicas e FCIs. Restrição nos pré-requisitos do Azure Arc. |
| Licenças | Metadados de licença | Campos SQL incompletos ou ESU sem `Active`; exclui `Terminated`, `Completed` e `Deleted` |
| Licenças | Serviços associados e HA/DR | Database Engine com HADR e serviço associado no mesmo host |
| Licenças | Alternância de LicenseType (14 dias) | Review com 4 ou mais mudanças entre HADR e licença preenchida diferente de HADR. Info com 1 a 3. Não comprova cobrança. |
| Guia de validação | — | ARG versus leitura direta no provedor; sem ações de alteração |

## Requisitos e permissões

- **Leitor** (Reader) nas assinaturas selecionadas, nos escopos de pai e filho (falta de acesso parece recurso ausente).
- Implantar ou salvar: permissão para criar o workbook no grupo de recursos de destino.
- Verificações opcionais: PowerShell 7+; Az.Accounts para execuções reais.

## Implantação e importação

- O botão **Deploy to Azure** acima usa o [template ARM em português](../../templates/arc-sql-resource-reconciliation-pt-br-azuredeploy.json). Edição independente: sem outra implantação ou troca de idioma.
- Portal: Azure Monitor → Workbooks → New → **Advanced Editor** → cole o [JSON do workbook](../arc-sql-resource-reconciliation-workbook-pt-br.json) → Apply; teste antes de salvar.

**Atualizar:** informe o GUID existente desta edição em vez do padrão [`newGuid()`](https://learn.microsoft.com/azure/azure-resource-manager/templates/template-functions-string#newguid) (verificado em 2026-11-06); faça backup antes e fixe templates remotos em um commit revisado.

## Interpretação

Nas grades de achados, `findingStatus` acompanha o ícone.

| Ícone | Valor | Significado |
|---|---|---|
| Aviso | Exceção técnica | Relação ou estado diferente do que a fonte deveria informar |
| Desconhecido | Sem dado | A fonte não informou o campo |
| Crítico | Falha informada pela fonte | `provisioningState` é Failed |
| Informativo | Informativo | Registro mantido como contexto |
| Informativo | Revisar | Evidência para revisão |

`rpValidation` = Pendente: a leitura direta ainda precisa ser feita. A leitura direta no provedor de recursos (RP) é manual; o workbook nunca conclui "candidato forte a órfão".

| Resultado direto no RP | Classificação |
|---|---|
| Filho existe no ARG, RP do filho 404 | Entrada ARG desatualizada |
| Pai ausente no ARG, RP do pai 200 | Atraso de consistência do ARG |
| RP do pai 404, RP do filho 200 | Candidato forte a órfão |
| RP do pai 404, RP do filho 404 | Entrada ARG desatualizada |
| RP 403, tempo limite ou falha transitória | Inconclusivo |

## Etapas opcionais

A partir da raiz do repositório, no PowerShell 7 (a última linha é somente leitura e exige login com Az.Accounts):

```powershell
$wb = './workbooks/arc-sql-resource-reconciliation-workbook-pt-br.json'
./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -DryRun -Language PT
./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Language PT -Burst
```

Confira o código `0` e "No failed queries or parameter failures."; mantenha o CSV privado. No portal, teste navegação, rótulos, escopo e ícones desta edição.

## Recursos em preview

| Item | Onde é usado | Fonte | Estado |
|---|---|---|---|
| Extensão do Azure para SQL Server no Linux | Evidências de extensão em Conectividade e Relacionamentos | [Notas de versão](https://learn.microsoft.com/sql/sql-server/azure-arc/release-notes#preview) | Preview (verificado em 2026-12-28) |

## Validação realizada

A versão 1.3.9 foi verificada offline nas duas edições, sem execução no Azure nem teste no portal. Consulte o [histórico de validação](REFERENCES.pt-BR.md#validação-anterior).

O [teste sintético offline](../../scripts/Test-ArcSqlWorkbookSemantics.ps1) usa `-KqlModulePath` e não acessa o Azure.


## Documentação oficial

Verificada em 2026-11-06 ou 2026-11-13, salvo indicação:

- [Estratégia de consulta do ARG e validação direta no provedor](https://learn.microsoft.com/azure/governance/resource-graph/choose-query-strategy)
- [Diferenças entre GET/LIST e o serviço de consultas do ARG](https://learn.microsoft.com/azure/governance/resource-graph/concepts/get-list-query-service-differences)
- [Inventário de FCI no SQL Arc e limitações](https://learn.microsoft.com/sql/sql-server/azure-arc/support-for-fci)
- [API do recurso de instância SQL](https://learn.microsoft.com/rest/api/arcdata/sql-server-instances/get)
- [API do recurso de licença SQL](https://learn.microsoft.com/rest/api/arcdata/sql-server-licenses/get)
- [Linguagem suportada no ARG](https://learn.microsoft.com/azure/governance/resource-graph/concepts/query-language)
- [Botão Deploy to Azure](https://learn.microsoft.com/azure/azure-resource-manager/templates/deploy-to-azure-button) (verificado em 2026-12-20: o portal preenche os valores padrão do template, por isso há um template por idioma)

## Limites

- **ARG com consistência eventual.** Um 404 é inconclusivo até conferir ID, versão da API, acesso e escopo; mudar de grupo de recursos ou assinatura parece ausência.
- **FCI.** A comparação usa a mesma assinatura e grupo de recursos, sem sufixo de domínio. `alwaysOnRole` tem precedência; arrays e horário de coleta podem gerar divergência transitória.
- **Nome do host do FCI vs. nome do recurso Arc.** A junção usa o nome do *recurso* Arc, não o hostname do SO — [sem atualização automática](https://learn.microsoft.com/azure/azure-arc/servers/azcmagent-connect) após `--resource-name` personalizado.
- **AGs.** `availabilityGroupId` é correlacionado dentro da assinatura, sem confirmar todas as réplicas.
- **Licenças.** Metadados ausentes são sinal de revisão; o estado de provisionamento não é usado porque não consta nos specs da API de licenças (verificado em 2026-11-10). Direitos e cobrança não são inferidos: veja o [guia de prontidão PAYG](../arc-sql-payg-readiness/README.pt-BR.md).
- **Linhas.** As grades solicitam até 10.000 linhas; o ARG retorna até [1.000 por requisição](https://learn.microsoft.com/azure/governance/resource-graph/concepts/work-with-data). Paginação no portal não verificada. Vazio significa sem exceções visíveis, não ambiente saudável.
- **Rótulos.** Achados novos usam o idioma da edição. Alguns valores anteriores de `validationResult` continuam em inglês.
- Sem comandos de exclusão/alteração, botões de correção ou inventário saudável completo.

## Aviso, uso de IA e atribuições

O aviso de IA está no topo deste guia. O workbook executa consultas predefinidas e não usa IA generativa durante a execução. Veja o [aviso legal](../../DISCLAIMER.md#aviso-legal) e a [política de segurança](../../SECURITY.md#política-de-segurança). Nomes de produtos e marcas pertencem aos titulares; as páginas do Microsoft Learn são citadas por link, não copiadas.
