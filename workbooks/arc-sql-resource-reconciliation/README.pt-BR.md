# Azure Arc SQL Resource Reconciliation

> Conteúdo criado com assistência de IA; o conteúdo gerado por IA pode conter imprecisões. Revise os resultados antes de compartilhar ou usar. A análise dos resultados, o destino e a forma de uso são responsabilidade de quem os utiliza.
>
> Projeto independente, não afiliado nem endossado pela Microsoft. [Aviso legal](../../DISCLAIMER.md#aviso-legal) · [Política de segurança](../../SECURITY.md#política-de-segurança). Os achados são candidatos a investigação: confirme os relacionamentos com leituras diretas nos provedores de recursos antes de concluir. Mantenha privados os dados, as exportações e os diagnósticos do ambiente.

**Versão atual: 1.3.5** · **Idioma:** português (Brasil) · **Modo:** consultas somente leitura. Implantar ou salvar cria ou atualiza um recurso de workbook; servidores SQL e licenças não são alterados.

[Changelog](CHANGELOG.md) · [Referências](REFERENCES.pt-BR.md) · [JSON do workbook](../arc-sql-resource-reconciliation-workbook-pt-br.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-sql-resource-reconciliation-pt-br-azuredeploy.json)

## O que responde

- Quais recursos SQL têm relações de contêiner/pai ausentes ou inesperadas no Azure Resource Graph (ARG)?
- Quais instâncias estão em host fora de Connected ou sem a extensão SQL, e quais extensões reportam problemas de saúde ou de upload?
- Quais metadados de FCI, grupo de disponibilidade ou licença estão incompletos, não saudáveis ou inconsistentes?

Só exceções e evidências inconclusivas aparecem; contêineres conhecidos de Azure VM ficam de fora e licenças não são ligadas a máquinas.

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
    LIC["Licença SQL ou ESU<br/>escopo da assinatura"]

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
| Relacionamentos | Instância para contêiner | Contêiner ausente, desconhecido ou fora do ARG |
| Relacionamentos | Banco/AG para instância | Instância pai ausente, sem contêiner ou em máquina ausente (candidato a órfão transitivo) |
| Relacionamentos | Extensão para máquina | Máquina Arc pai ausente do ARG |
| Relacionamentos | Host dos bancos | Conexão do host não confirmada (status ausente e `AwaitingConnection` são achados distintos), ou extensão SQL ausente ou fora de Succeeded |
| Conectividade | Status da instância | Instância ou sua máquina Arc fora de Connected (horário do inventário só como contexto) |
| Conectividade | Instância sem extensão | A máquina Arc existente não tem extensão SQL |
| Conectividade | Saúde da extensão | Provisionamento, mensagem de saúde, status de upload ou último upload fora da [definição da Microsoft](https://learn.microsoft.com/sql/sql-server/azure-arc/troubleshoot-extension) (verificado em 2026-11-13); status de plugin não é julgado |
| FCI | Projeções | Metadados incompletos, instância referenciada ausente (`sqlInstanceId`), projeção consolidada ausente ou resumo divergente (heurística) |
| FCI | Host declarado / nó | Host declarado sem projeção de nó, ou projeção de nó fora dos hosts declarados |
| Grupos de disponibilidade | Saúde do AG | Metadados não saudáveis, ausentes ou conflitantes |
| Licenças | Metadados de licença | Campos de licença SQL incompletos, ou licença ESU cujo `activationState` não é Active |
| Guia de validação | — | ARG versus leitura direta no provedor; sem ações de alteração |

## Requisitos e permissões

- **Leitor** (Reader) nas assinaturas selecionadas, cobrindo os escopos do pai e do filho (falta de acesso parece recurso ausente).
- Implantar ou salvar: permissão para criar o workbook no grupo de recursos de destino.
- Verificações opcionais: PowerShell 7+; Az.Accounts para execuções reais.

## Implantação e importação

- O botão **Deploy to Azure** acima usa o [template ARM em português](../../templates/arc-sql-resource-reconciliation-pt-br-azuredeploy.json). Esta edição funciona de forma independente; não requer outra implantação nem permite trocar de idioma.
- Portal: Azure Monitor → Workbooks → New → **Advanced Editor** → cole o [JSON do workbook](../arc-sql-resource-reconciliation-workbook-pt-br.json) → Apply; teste antes de salvar.

**Atualizar:** informe o GUID existente desta edição em vez do padrão [`newGuid()`](https://learn.microsoft.com/azure/azure-resource-manager/templates/template-functions-string#newguid) (verificado em 2026-11-06); faça backup antes e fixe templates remotos em um commit revisado.

## Interpretação

Toda grade começa com `findingStatus`; o texto fica sempre ao lado do ícone:

| Ícone | Valor | Significado |
|---|---|---|
| Aviso | Exceção técnica | Relação ou estado diferente do que a fonte deveria informar |
| Desconhecido | Sem dado | A fonte não informou o campo |
| Crítico | Falha informada pela fonte | `provisioningState` é Failed |
| Informativo | Informativo | Registro mantido como contexto |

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

Confira: código de saída `0` e "No failed queries or parameter failures."; mantenha privado o CSV em `./workbook-test-results/`. Depois, valide esta edição isoladamente no portal: cada botão abre sua seção, o rótulo da seção atual acompanha a seleção, só essa seção carrega consultas e lacunas conhecidas mantêm os ícones originais.

## Recursos em preview

Nenhum item em preview (verificado em 2026-12-20). As consultas leem só o ARG (sem `api-version`); as páginas do Learn de FCI, AG e licenciamento não os marcam como preview.

## Validação realizada

Em 2026-11-06, numa assinatura de laboratório, as 15 consultas rodaram sem erro em PT e EN, normal e burst (sem erro, não achados reais); só a aba **Conectividade** foi **verificada no portal**. Nada foi alterado no Azure. A versão 1.3.0 passou nas verificações offline em 2026-12-20; a renderização no portal não foi verificada.

Histórico, antes da publicação: o candidato local foi comparado offline com a base quanto à incorporação no template, aos filtros, à navegação, às consultas e aos ícones.

1.3.3 publicada (2026-12-21): as duas edições foram implantadas pelo usuário com os próprios botões públicos **Deploy to Azure**; uma captura de tela confirmou que os recursos de workbook estavam presentes. A navegação foi verificada por amostragem, separadamente, em laboratório (Relacionamentos → Conectividade, escopo mantido em All); não exaustiva.

- **Observado:** host desconectado ou expirado; host declarado de FCI sem projeção de nó; AG WSFC básico; instância cuja máquina Arc foi excluída.
- **Executado, sem caso positivo:** extensão SQL para Linux; instância fora de Connected (exemplo documentado `Registered`); extensão removida com a instância remanescente.
- **Não testado:** várias instâncias por máquina; AGs distribuídos, contained e clusterless; proxy, Private Link, gateway do Arc.
- **Fora do escopo:** Azure VMs com a extensão IaaS do SQL; log shipping; replicação.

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
- **FCI.** A classificação usa arrays de metadados observados (formato **não verificado**); nomes de host são comparados sem sufixo de domínio; o momento da coleta gera divergências transitórias.
- **AGs.** As projeções são correlacionadas por `availabilityGroupId`; isso não mostra que todas as réplicas foram encontradas.
- **Licenças.** Metadados ausentes são sinal de revisão; o estado de provisionamento não é usado porque não consta nos specs da API de licenças (verificado em 2026-11-10). Direitos e cobrança não são inferidos: veja o [guia de prontidão PAYG](../arc-sql-payg-readiness/README.pt-BR.md).
- **Linhas.** As grades mostram até 1.000 linhas; visão sem achados não é exportação exaustiva.
- **Rótulos.** Os rótulos dos parâmetros estão em português; `validationResult` fica em inglês.
- Sem comandos de exclusão/alteração, botões de correção ou inventário saudável completo.

## Aviso, uso de IA e atribuições

O aviso de IA está no topo deste guia. O workbook executa consultas predefinidas e não usa IA generativa durante a execução. Veja o [aviso legal](../../DISCLAIMER.md#aviso-legal) e a [política de segurança](../../SECURITY.md#política-de-segurança). Nomes de produtos e marcas pertencem aos titulares; as páginas do Microsoft Learn são citadas por link, não copiadas.
