# Azure Arc SQL - Workbook de reconciliação de recursos

> **Projeto pessoal e independente**: não é produto nem documentação oficial da Microsoft e não tem endosso institucional ([aviso legal](../../DISCLAIMER.md#aviso-legal) · [política de segurança](../../SECURITY.md#política-de-segurança)). O GitHub Copilot no VS Code auxiliou na elaboração, com revisão humana; o workbook executa consultas predefinidas, sem IA generativa. Confira os resultados nas fontes oficiais e teste fora de produção. Os achados são candidatos a investigação: confirme os relacionamentos com leituras diretas nos provedores de recursos antes de concluir. Mantenha privados os dados, as exportações e os diagnósticos do ambiente.

**Versão atual: 1.2.12** · **Idiomas:** English / Português · **Modo:** consultas somente leitura. Implantar ou salvar cria ou atualiza um recurso de workbook; servidores SQL e licenças não são alterados.

[English](README.md) · [Português](README.pt-BR.md) · [Changelog](CHANGELOG.md) · [JSON do workbook](../arc-sql-resource-reconciliation-workbook.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-sql-resource-reconciliation-azuredeploy.json)

## O que ele responde

- Quais recursos SQL têm relações de contêiner/pai ausentes ou inesperadas no ARG?
- Quais instâncias estão em host fora de Connected ou sem a extensão SQL, e quais extensões reportam problemas de saúde ou de upload?
- Quais metadados de FCI, grupo de disponibilidade ou licença estão incompletos, não saudáveis ou inconsistentes?

Só exceções e evidências inconclusivas são exibidas. Contêineres conhecidos de Azure VM são excluídos; um pai ausente não atribuível a Arc ou Azure VM continua candidato. Licenças no escopo da assinatura não são ligadas a máquinas.

## Caminho rápido

1. Importe o JSON; selecione assinaturas e idioma.
2. Revise **Relacionamentos**, **Conectividade**, **FCI**, **Grupos de disponibilidade** e **Licenças**.
3. Antes de investigar um achado, siga o **Guia de validação**: confira IDs, acesso e versão da API e depois leia filho e pai diretamente ([resultados](#resultados-da-leitura-direta)).
4. Para ajudar a refinar as consultas, compartilhe só resultados sem dados sensíveis (sem credenciais, IDs de recursos, nomes de máquinas ou exportações).

## Abas

Modelo de recursos (tipos do ARG; setas do filho para o pai). O workbook reporta lacunas nessas relações, sem criá-las. Instância gerenciada de SQL, controlador de dados e recursos Kubernetes ficam fora do escopo.

```mermaid
flowchart TD
    M["Servidor Arc<br/>hybridcompute/machines<br/>Windows ou Linux"]
    X["Extensão SQL<br/>WindowsAgent.SqlServer ou LinuxAgent.SqlServer"]

    subgraph INST["Criados pela extensão: azurearcdata/sqlserverinstances"]
        I1["Instância autônoma<br/>padrão ou nomeada, várias por servidor"]
        I2["FCI<br/>consolidada + uma projeção por nó"]
        I3["Instância em AG"]
    end

    DB["Bancos<br/>sqlserverinstances/databases"]
    AG["Grupos de disponibilidade<br/>WSFC, distribuído, contained, clusterless"]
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
| Relacionamentos | Banco/AG para instância | Instância pai ausente, sem contêiner ou em máquina ausente (órfão transitivo) |
| Relacionamentos | Extensão para máquina | Máquina Arc pai ausente do ARG |
| Relacionamentos | Host dos bancos | Conexão do host não confirmada (status ausente e `AwaitingConnection` são achados distintos), ou extensão SQL ausente ou fora de Succeeded |
| Conectividade | Status da instância | Fora de Connected em máquina Arc existente (horário do inventário só como contexto) |
| Conectividade | Instância sem extensão | A máquina Arc existente não tem extensão SQL |
| Conectividade | Saúde da extensão | Conforme a [definição da Microsoft](https://learn.microsoft.com/en-us/sql/sql-server/azure-arc/troubleshoot-extension) (verificado em 2026-11-13): provisionamento fora de Succeeded, sem `SQL Server Extension Agent: Healthy`, sem `uploadStatus : OK`, ou `timestampUTC` ausente ou com mais de 3 dias (padrão dessa consulta). Status de plugin não é julgado |
| FCI | Projeções | Metadados incompletos, instância referenciada ausente (`sqlInstanceId`), projeção consolidada ausente ou resumo divergente (heurística) |
| FCI | Host declarado / nó | Host declarado sem projeção de nó, ou projeção de nó fora dos hosts declarados |
| Grupos de disponibilidade | Saúde do AG | Metadados não saudáveis, ausentes ou conflitantes |
| Licenças | Metadados de licença | Campos ausentes ou provisionamento fora de Succeeded |
| Guia de validação | — | ARG versus leitura direta no provedor; sem ações de alteração |

### Resultados da leitura direta

O workbook só mostra a classificação inicial. A leitura direta no provedor de recursos (RP) é uma etapa manual do Guia de validação; o workbook nunca conclui "candidato forte a órfão".

| Resultado direto no RP | Classificação |
|---|---|
| Filho existe no ARG, RP do filho 404 | Entrada ARG desatualizada |
| Pai ausente no ARG, RP do pai 200 | Atraso de consistência do ARG |
| RP do pai 404, RP do filho 200 | Candidato forte a órfão |
| RP do pai 404, RP do filho 404 | Entrada ARG desatualizada |
| RP 403, tempo limite ou falha transitória | Inconclusivo |

## Requisitos

- **Leitor** (Reader) nas assinaturas selecionadas, cobrindo os escopos do pai e do filho (falta de acesso parece recurso ausente).
- Implantar ou salvar: permissão no recurso de workbook.
- Verificações opcionais: PowerShell 7+; Az.Accounts para execuções reais.

## Importação

- Botão **Deploy to Azure** acima (usa a `main` publicada, não alterações locais) ou o [template ARM](../../templates/arc-sql-resource-reconciliation-azuredeploy.json).
- Portal: Azure Monitor → Workbooks → New → **Advanced Editor** → cole o [JSON do workbook](../arc-sql-resource-reconciliation-workbook.json) → Apply; teste antes de salvar.

**Atualizar:** informe o GUID existente em vez do padrão [`newGuid()`](https://learn.microsoft.com/azure/azure-resource-manager/templates/template-functions-string#newguid) (verificado em 2026-11-06); faça backup antes e fixe templates remotos em um commit revisado.

## Validação realizada

Em 2026-11-06, numa assinatura de laboratório: testes com mocks e invariantes passam; as 15 consultas rodam sem erro em PT e EN, normal e burst ("executado" = sem erro, não achados reais). A aba **Conectividade** de um testador (PT e EN) renderizou corretamente; só ela foi **verificada no portal**. Nada foi alterado no Azure.

- **Observado:** host desconectado ou expirado; host declarado de FCI sem projeção de nó; AG WSFC básico; instância cuja máquina Arc foi excluída (dependentes não observados).
- **Executado, sem caso positivo:** extensão SQL para Linux (nome conforme o [Learn](https://learn.microsoft.com/sql/sql-server/azure-arc/delete-from-azure-arc), verificado em 2026-11-13); instância fora de Connected (exemplo documentado `Registered`; lista completa de valores não verificada); extensão removida com a instância remanescente.
- **Não testado ou não julgado:** várias instâncias por máquina; AGs distribuídos, contained e clusterless (campos existem na [API de AG](https://learn.microsoft.com/rest/api/arcdata/sql-server-availability-groups/get)); proxy, Private Link, gateway do Arc (só a URL de proxy é exibida).
- **Fora do escopo:** Azure VMs com a extensão IaaS do SQL; log shipping; replicação.

Essa saída levou à remoção de uma verificação de inventário antigo (instâncias Connected em hosts saudáveis mostraram horário antigo; causa não verificada) e da verificação de plugin da extensão.

### Execute as verificações (opcional)

A partir da raiz do repositório, no PowerShell 7:

1. **Lint offline, nos dois idiomas** (sem chamar o Azure).

   ```powershell
   $wb = './workbooks/arc-sql-resource-reconciliation-workbook.json'
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -DryRun -Language PT
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -DryRun -Language EN
   ```

   Confira: `$LASTEXITCODE` é `0` após cada execução.

2. **Consultas no seu locatário** (com Az.Accounts; somente leitura).

   ```powershell
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Language PT
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath $wb -Subscriptions <subscription-id> -Language EN -Burst
   ```

   Resultado: `./workbook-test-results/results_<timestamp>.csv` (mantenha privado). Confira: "No failed queries or parameter failures." e código de saída `0`.

Depois, faça o aceite no portal, em PT e EN: só a aba ativa carrega consultas; cada uma das 15 consultas funciona (vazio não é erro); casos saudáveis conhecidos e licenças completas não aparecem, e lacunas conhecidas aparecem; os GETs de filho/pai ficam registrados como confirmados, desatualizados ou inconclusivos.

## Documentação oficial

Verificada em 2026-11-06 (estratégia ARG, API de instância SQL, linguagem ARG) e 2026-11-13 (FCI, API de licença SQL):

- [Estratégia de consulta do ARG e validação direta no provedor](https://learn.microsoft.com/azure/governance/resource-graph/choose-query-strategy)
- [Diferenças entre as APIs GET/LIST e o serviço de consultas do ARG](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/concepts/get-list-query-service-differences)
- [Inventário de FCI no SQL Arc e limitações](https://learn.microsoft.com/sql/sql-server/azure-arc/support-for-fci)
- [API do recurso de instância SQL](https://learn.microsoft.com/rest/api/arcdata/sql-server-instances/get)
- [API do recurso de licença SQL](https://learn.microsoft.com/rest/api/arcdata/sql-server-licenses/get)
- [Linguagem suportada no ARG](https://learn.microsoft.com/azure/governance/resource-graph/concepts/query-language)

## Limites conhecidos

- **O ARG tem consistência eventual.** Um 404 é inconclusivo até conferir ID, versão da API, acesso e escopo; dois GETs bem-sucedidos comprovam existência, não a relação. Uma mudança de grupo de recursos ou assinatura parece ausência.
- **FCI.** A classificação usa arrays de metadados observados; o formato esperado **não foi verificado**. Nomes de host são comparados sem sufixo de domínio, e diferenças não comprovam órfãos; o momento da coleta gera divergências transitórias. As projeções são correlacionadas por `failoverCluster.id`.
- **AGs.** As projeções são correlacionadas por `availabilityGroupId`; isso não comprova que todas as réplicas foram encontradas. Não há limite de idade do inventário nem quantidade esperada de réplicas.
- **Licenças.** Metadados ausentes são sinal de revisão. Licenças ESU só são sinalizadas quando `activationState` não é Active (valores documentados: Inactive, Active, Terminated); o estado de provisionamento não é usado porque não consta nos specs da API de licenças (verificado em 2026-11-10 com `scripts/Test-ArcWorkbookContract.ps1`). Direitos, intenção de ativação e cobrança não são inferidos: veja o [guia de prontidão PAYG](../arc-sql-payg-readiness/README.pt-BR.md).
- **Linhas.** As grades mostram até 1.000 linhas; resumos podem não oferecer tokens de continuação, então uma visão sem erro não é exportação exaustiva.
- Não há comandos de exclusão/alteração, botões de correção nem inventário saudável completo.
