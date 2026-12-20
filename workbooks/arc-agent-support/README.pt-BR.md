# Azure Arc: comparação de versões do Connected Machine Agent

> **Projeto pessoal e independente**: não é produto nem documentação oficial da Microsoft e não tem endosso institucional ([aviso legal](../../DISCLAIMER.md#aviso-legal) · [política de segurança](../../SECURITY.md#política-de-segurança)). O GitHub Copilot no VS Code auxiliou na elaboração, com revisão humana; o workbook executa consultas predefinidas, sem IA generativa. Confira os resultados nas fontes oficiais e teste fora de produção. A comparação de versões não determina suporte. Mantenha privados os dados, as exportações e os diagnósticos do ambiente.

**Versão atual: 5.3.5** · **Idiomas:** English / Português · **Modo:** consultas somente leitura. Implantar ou salvar cria ou atualiza um recurso de workbook; agentes e servidores não são alterados.

[English](README.md) · [Português](README.pt-BR.md) · [Changelog](CHANGELOG.md) · Arquivo do workbook: [`arc-agent-support-workbook.json`](../arc-agent-support-workbook.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-agent-support-azuredeploy.json)

## O que ele responde

Workbook do Azure Monitor para servidores habilitados pelo Azure Arc:

1. Como os agentes instalados se comparam à **referência operacional e ao mínimo configurado**?
2. Que evidências existem sobre **atualização automática do agente**, conexão e última tentativa?
3. Quais servidores e diagnósticos de extensões precisam de revisão, e que **evidências de SO** são reportadas?

Conceitos principais:

- **A comparação de versões é operacional.** A distância de versões secundárias não mede idade da versão, suporte da Microsoft nem segurança. O Azure Resource Graph (ARG) tem consistência eventual, então `Connected` não comprova que a versão está atualizada. O Inventário mostra `VersionSource` e `ConnectionStatus` separadamente.
- **Referência.** Lida do Azure, salvo quando `LatestOverride` está preenchido (veja [Regras](#regras-modo-de-edição)). Downloads usam versões exatas; substituições só de download não alteram a comparação.
- **Inventário do Configuration Manager.** O [conector](https://learn.microsoft.com/azure/azure-arc/servers/configuration-manager-connector-overview#view-machine-inventory) pode publicar dispositivos sem o agente. `InventorySource` separa os dispositivos vinculados do conector do site (`kind = ConfigManagerConnector`). Um dispositivo vinculado sem `agentVersion` e com status vazio ou `AwaitingConnection` é *Inventory only*: aparece, mas fica fora das métricas de agente, desconexão e atualização. Nas demais máquinas, status vazio é não reportado, não desconectado ([API Machines](https://learn.microsoft.com/rest/api/hybridcompute/machines/get?view=rest-hybridcompute-2026-09-01#statustypes), [exemplos do ARG](https://learn.microsoft.com/azure/azure-arc/servers/resource-graph-samples); verificado em 2026-12-19).
- **Cobertura de SO.** O Inventário mostra nome, SKU, versão e arquitetura de SO reportados e um resumo datado das duas tabelas oficiais: referência para conferência manual, **não classificador de suporte**. Segundo os [pré-requisitos](https://learn.microsoft.com/azure/azure-arc/servers/prerequisites), versões de SO ausentes das duas tabelas não são suportadas (ausência de correspondência local não comprova isso), e o último agente compatível recebe manutenção por 12 meses após sua versão final. AlmaLinux 8 e Oracle Linux 8 têm exceções por arquitetura (ARM64 com versão final 1.69, não um limite de x86-64); confira as restrições de uso em clientes e de recursos ARM64 (verificado em 2026-11-12). Não infira datas de término; em caso de ambiguidade, abra um chamado com o suporte da Microsoft.

## Caminho rápido

1. Selecione assinaturas, idioma e filtros.
2. **Visão geral**: revise os servidores que precisam de ação.
3. **Inventário** e **Upgrade automático**: examine as evidências.
4. Conforme necessário: **Referência e caminhos**, **Advisor**, **Policy**, **Extensões**.
5. Valide nas fontes oficiais antes de alterar qualquer coisa.

## Abas

| Aba | O que mostra |
|---|---|
| 1-2 Visão geral | Métricas de conexão, piso configurado, comparação de versão e atualização, mais a contagem de somente inventário. *At reference* e *Ahead of reference* só são combinados no bloco. Desativado com mínimo atendido é uma recomendação. Gráficos opcionais (*Mostrar gráficos de distribuição*) executam 6 consultas a mais. |
| 3 Advisor | Recomendações e mudanças posteriores de conexão; atualidade e resolução não comprovadas; contagens podem se sobrepor. |
| 4 Inventário | Até 1000 servidores, campos de SO reportados e tabelas de referência datadas; ciclo de vida do SO não verificado. |
| 5 Upgrade automático | Mínimo de versão atendido (não elegibilidade completa), configuração, bloqueios e última tentativa; pré-requisitos locais não verificados. |
| 6 Referência e caminhos | Referência, downloads exatos, bloqueios agregados e próximos passos compatíveis com o SO; sem recomendar distribuição ou downgrade. |
| 7 Policy | Avaliações de política correspondentes; ausência de resultados não comprova ausência de atribuições. |
| 8 Extensões | Publisher/tipo/região, versões exatas, contagens do catálogo e diagnósticos; selecionar uma linha preenche as grades de comparação. Sem veredito de suporte. |

*Mostrar guia* exibe a legenda, a metodologia e as fontes oficiais; *Exibir histórico* (modo de edição) mostra o histórico editorial. O filtro Comparação de versão mantém o nome interno `SupportFilter` por compatibilidade.

Os catálogos de extensões vêm da [API regional de metadados](https://learn.microsoft.com/rest/api/hybridcompute/extension-metadata-v-2/list) em nível de locatário (verificado em 2026-11-12), via [ARM GETARRAY](https://learn.microsoft.com/azure/azure-monitor/visualize/workbooks-data-sources#azure-resource-manager) (verificado em 2026-11-06). Valem para o publisher, tipo e região selecionados, não para uma matriz universal de SO. Sem versões retornadas, a previsão fica desconhecida; atualização automática habilitada não garante a distribuição.

### Regras (modo de edição)

| Parâmetro | Padrão | Significado |
|---|---|---|
| `SupportWindow` | 12 versões secundárias | Distância operacional, **não meses nem suporte**. As [notas de versão](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes) definem a política geral do último ano; a [política de descontinuação de SO](https://learn.microsoft.com/azure/azure-arc/servers/prerequisites#azure-connected-machine-agent-os-support-and-deprecation) trata do último agente compatível (verificado em 2026-11-12). |
| `AutoUpgradeTolerance` | 1 | Heurística, não garantia (a Microsoft distribui em lotes e repete as falhas). *On track* também exige conectividade e nenhuma falha na última tentativa. |
| `MinAutoUpgradeVersion` | 1.67 | Apenas a versão mínima. Outros [requisitos](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade), não validados aqui: RemoteSigned no Windows, cron em execução no Linux, nuvem pública do Azure; `automaticupgrade.blocklocally` local prevalece (verificado em 2026-11-12). |
| `SecurityFloorVersion` | 1.61 | Limite para todos os SOs, não um detector de vulnerabilidades. [CVE-2026-26117](https://www.cve.org/CVERecord?id=CVE-2026-26117) (<1.61) e [CVE-2025-49692](https://www.cve.org/CVERecord?id=CVE-2025-49692) (<1.49) descrevem só o Windows; [CVE-2025-26627](https://www.cve.org/CVERecord?id=CVE-2025-26627) é do Installer (<1.0.10). Atendê-lo não certifica segurança (verificado em 2026-11-12). |
| `LatestOverride` | vazio | Referência manual das notas de versão. Quando preenchido, **tem prioridade sobre todas as outras fontes** (não é um máximo), mesmo que o Azure reporte uma versão maior: atualize ou limpe a cada versão. |

Sem substituição manual, *Latest* é a maior referência reportada (opcionalmente com o máximo da frota). Sem alvo por SO, pode valer o alvo do outro SO, indicado em `LatestSource`; isso não comprova compatibilidade do pacote. As referências do Azure podem atrasar em relação às notas de versão; os downloads usam por padrão a versão confirmada pela API.

### Modelo de dados

Cada relacionamento é um `join` dentro de uma consulta; o ARG não tem chaves estrangeiras armazenadas (verificado em 2026-11-12).

```mermaid
erDiagram
    ASSINATURA ||--o{ MAQUINA : "subscriptionId"
    MAQUINA ||--o{ EXTENSAO : "prefixo do id antes de /extensions/"
    MAQUINA ||--o{ RECOMENDACAO_ADVISOR : "properties.resourceMetadata.resourceId = id"
    MAQUINA ||--o{ ESTADO_POLICY : "properties.resourceId = id"
    ESTADO_POLICY }o--|| DEFINICAO_POLICY : "properties.policyDefinitionId"
    MAQUINA }o--|| REFERENCIA_FROTA : "osType (parâmetro oculto FleetRef, sem join)"
```

Tabelas: `resources`, `resourcecontainers` (só o nome da assinatura), `advisorresources` e `policyresources`. O parâmetro oculto `FleetRef` (maior versão instalada, desejada e da última tentativa por SO, mais a lista do catálogo) é calculado uma vez por carga, em vez de um self-join por consulta. Limites do Learn (verificado em 2026-11-12): no máximo 3 `join`/`union` por consulta e só um join entre tabelas diferentes, salvo se todas forem Resources com ResourceContainers ([linguagem de consulta](https://learn.microsoft.com/azure/governance/resource-graph/concepts/query-language)).

## Requisitos

- Consultar: **Leitor** (Reader) nas assinaturas ou no grupo de gerenciamento selecionados.
- Implantar ou salvar: permissão para criar ou atualizar o recurso de workbook.
- Validação opcional: PowerShell 7+ e Az.Accounts.

## Importação

- Botão **Deploy to Azure** acima → assinatura e grupo de recursos → abra em *Azure Monitor → Workbooks*.
- **CLI do Azure**:

  ```azurecli
  az deployment group create -g <resource-group> --template-uri https://raw.githubusercontent.com/fabiotreze/AzureArcBRTips/main/templates/arc-agent-support-azuredeploy.json
  ```

- **Manual**: Workbooks → New → *Advanced Editor* (`</>`) → cole [`arc-agent-support-workbook.json`](../arc-agent-support-workbook.json) → Apply → Save.

**Atualizar:** adicione `--parameters workbookId=<existing-workbook-guid>`; sem isso, [`newGuid()`](https://learn.microsoft.com/azure/azure-resource-manager/templates/template-functions-string#newguid) cria outro workbook (verificado em 2026-11-06). Exporte antes o recurso atual (rollback) e troque `main` pelo SHA do commit revisado.

**Publicar:** siga o [fluxo de registro de revisões](CHANGELOG.md#azure-revision-tracking): registre a revisão publicada atualmente no Azure na nova linha editorial **antes** de salvar. Publicar só no GitHub não atualiza um workbook implantado.

## Validação realizada

| Data | Escopo | Resultado |
|---|---|---|
| 2026-11-12 | Offline | Passaram 51 testes com mocks, as invariantes do workbook e 16 verificações unitárias de contrato; passaram 73 casos semânticos anônimos no ARG |
| 2026-11-12 | 28 máquinas, EN e PT | 719 registros de consulta bem-sucedidos por idioma (70 do cache; 375 casos de versão-alvo de extensão); DryRun 22 e Burst 24 por idioma, HTTP 429 recuperados |
| 2026-11-12 | Contrato de metadados | 0 FAIL, 0 WARN, 0 UNVERIFIED, 27 DOCUMENTED, 388 OK/FREEFORM |
| 2026-11-12 | Desempenho do `FleetRef`, 13.860 máquinas | Self-join anterior: 1,0 a 1,4 s por consulta (`inventory` 2,6 s); constantes no lugar do join: 0,3 a 0,5 s (limite inferior); tempo com `FleetRef` **não medido**. Em 612 máquinas, 16 de 17 consultas idênticas (`inventory`: só a ordem do texto) |
| 2026-11-13 | Diagnósticos de extensão, 612 máquinas | "Diagnostic review" agrupado de 57 linhas para 7 (197 servidores); cada condição de não saudável do SQL forçada em uma cópia de teste |

Não verificado: renderização no portal, cliques em PT e EN e todas as combinações de filtros. Detalhes por mudança: [CHANGELOG](CHANGELOG.md).

**Conferência com o SDK (2026-11-12).** A referência do Azure SDK for Python (azure-mgmt-hybridcompute) lista os campos lidos aqui; seus valores de `status` não incluem Expired, que a página Overview do Learn menciona e um locatário grande mostrou. `settings` é livre, então as chaves SQL `settings.*` não são confirmadas ([guia PAYG](../arc-sql-payg-readiness/README.pt-BR.md#limites-conhecidos)). `DOCUMENTED` indica evidência oficial fora do esquema tipado, não que o campo esteja preenchido.

### Execute as verificações (opcional)

Scripts: [validador de consultas](../../scripts/Test-ArcWorkbookQueries.ps1), [casos semânticos](../../scripts/Test-ArcAgentSemantics.ps1), [verificador de contrato](../../scripts/Test-ArcWorkbookContract.ps1). Execute-os a partir da raiz do repositório no PowerShell 7, depois de `Connect-AzAccount -Tenant <tenant-id>`. Todos os passos são somente leitura; os scripts nunca iniciam login interativo.

1. **Lint offline.** Confere os parâmetros e conta as consultas por aba, sem chamar o Azure.

   ```powershell
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook.json -DryRun
   pwsh -NoProfile -File ./scripts/Test-ArcWorkbookQueries.Tests.ps1
   ```

   Você obtém: consultas por aba e o resultado dos testes com mocks. Confira: `$LASTEXITCODE` é `0`.

2. **Consultas no seu locatário.** Executa cada consulta visível uma vez por idioma.

   ```powershell
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook.json -Subscriptions <subscription-id> -Language EN
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook.json -Subscriptions <subscription-id> -Language PT
   ```

   Você obtém: `./workbook-test-results/results_<timestamp>.csv` (status, linhas, duração, HTTP 429, completude); mantenha-o privado e exclua-o após a revisão. Confira: "No failed queries or parameter failures." e código de saída `0`.

3. **Filtros e detalhamento.** Testa cada valor de filtro isoladamente e simula o clique nas 3 primeiras linhas de extensão.

   ```powershell
   ./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook.json -Subscriptions <subscription-id> -FilterCombos OneFactor -ExtensionDrill 3
   ```

   Você obtém: um novo CSV. Confira: código de saída `0`; linhas **Skipped (aguarda seleção)** aguardam a seleção de uma linha e não são falhas.

4. **Semântica e contrato.** Executa casos anônimos do KQL real e compara o workbook com as especificações REST públicas e o Learn.

   ```powershell
   ./scripts/Test-ArcAgentSemantics.ps1 -Subscription <subscription-id>
   ./scripts/Test-ArcWorkbookContract.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook.json
   ```

   Você obtém: "All N anonymous semantic cases passed." e uma linha `Contract check:` com as contagens por status. Confira: 0 FAIL e código de saída `0`.

<details>
<summary>Opções e casos de borda</summary>

| Opção | Script | Efeito |
|---|---|---|
| `-Language EN\|PT` | consultas | Idioma do workbook; padrão `PT`. Repita os testes nos dois |
| `-FilterCombos Subsets` | consultas | Todos os subconjuntos não vazios dos filtros mais a seleção explícita All (opções disponíveis naquela execução; não cobre texto livre) |
| `-CacheQueries` | consultas | Executa uma vez as consultas expandidas idênticas (`CacheHit=True`); não serve para testar latência ou limitação. `-Burst` nunca o usa |
| `-AllExtensionTargets` | consultas | Com `-ExtensionDrill`, testa cada versão-alvo oferecida |
| `-SetParam @{ ShowCharts = 'Yes' }` | consultas | Define parâmetros antes da resolução dos dependentes |
| `-Burst -ThrottleLimit 4` | consultas | Executa em paralelo as consultas de uma aba, como o portal (limite padrão 40). Novas tentativas após HTTP 429 respeitam `Retry-After` ou a renovação da cota; as cotas variam ([orientações sobre limitação](https://learn.microsoft.com/pt-br/azure/governance/resource-graph/concepts/guidance-for-throttled-requests)) |
| `-CacheDir <nova pasta>` | contrato | Renova os metadados públicos |
| `-Live -Subscriptions <subscription-id>` | contrato | Mede o preenchimento dos campos; reprova se a consulta falhar ou vier incompleta |

Código de saída `1`: falhas de consulta ou de parâmetro (também no resumo em vermelho), tokens não resolvidos ou resultados **INCOMPLETE**. Exatamente 10.000 linhas só são completas se os metadados da resposta confirmarem. Campos livres como `detectedProperties.architecture` não comprovam suporte ao SO. Nada disso substitui os cliques no portal.

</details>

## Documentação oficial

- [Gerenciar versões do agente do Connected Machine](https://learn.microsoft.com/azure/azure-arc/servers/manage-agent) · [Resolver recomendações do Advisor para servidores Arc](https://learn.microsoft.com/azure/azure-arc/servers/resolve-azure-advisor-recommendations)
- [Notas de versão do agente](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes)
- [Pré-requisitos de SO e as duas tabelas de ciclo de vida](https://learn.microsoft.com/azure/azure-arc/servers/prerequisites) · [Atualização automática do agente](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade)
- [Gerenciamento e documentação individual de extensões](https://learn.microsoft.com/azure/azure-arc/servers/manage-vm-extensions)

## Recursos em preview

| Item | Onde é usado | Fonte | Verificado em |
|---|---|---|---|
| api-version `2024-05-20-preview` do Microsoft.HybridCompute | Tabela *Fontes oficiais*: chamada REST que habilita o upgrade automático (nenhuma consulta usa) | [Upgrade automático do agente](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade) | 2026-12-20 |

As consultas usam api-versions sem o sufixo `-preview` (`ApiVersion` 2025-01-13, `ExtApiVersion` 2026-09-01). Recursos em preview podem mudar ou ser retirados; o workbook não se atualiza sozinho, então confira o status a cada revisão.

## Limites conhecidos

- **Diagnósticos de extensão.** O resumo e o detalhe por servidor usam as mesmas regras para `healthIssues`, `SystemErrors` e `InstancesStatus` (inclusive dentro de texto). Não interpretam todos os formatos:

  | Condição reportada | Categoria |
  |---|---|
  | Falha de provisionamento | Failure |
  | Extensão SQL em `Succeeded` sem o indicador de agente saudável, `uploadStatus : OK` ou `timestampUTC` recente (janela de datas UTC da [consulta de diagnóstico da Microsoft](https://learn.microsoft.com/sql/sql-server/azure-arc/troubleshoot-extension), verificado em 2026-12-19) | Health warning |
  | Falha de plugin dentro de mensagem SQL saudável nos demais critérios | Diagnostic review |
  | Apenas mensagem explícita de sucesso | Not assessed (não comprova saúde nem suporte) |

  Configurações como `AutomaticBackups: Suspended` não são classificadas; revise a conectividade da máquina separadamente. *Issue* mascara alguns identificadores para agrupar, mas não anonimiza; as mensagens brutas ficam na grade por servidor. *Last reported by extension (UTC)* é o timestamp mais recente gravado pela extensão (`timestampUTC` do agente SQL, `TimestampUTC` do Defender for SQL), não quando o problema começou.
- **Defender for SQL `Inactive`.** Um *Health warning* como `SQLFCI: Inactive - Failed to initiated all workers` com provisionamento `Succeeded` é um estado por instância, não falha de instalação. [Troubleshoot Defender for SQL on Machines](https://learn.microsoft.com/en-us/azure/defender-for-cloud/troubleshoot-sql-machines-guide): só instâncias ativas são protegidas; reinicie o SQL Server, verifique permissões e deixe a instância ativa. Esse texto exato não está documentado (causa não verificada; consulte o suporte da Microsoft); não foi encontrado impacto no agente.
- **Versões e catálogos.** As referências usam consultas exatas a `latest`; os downloads usam `major.minor` exato (deixe a substituição de download vazia para usar a referência atual; versão indisponível retorna erro da API). Catálogo de extensões vazio não comprova retirada.
- **Tempo e linhas.** `DaysInStatus` e `DaysInCurrentState` medem o tempo desde a última mudança de estado, não o tempo total desconectado de servidores expirados. As grades têm limite de 1.000 linhas onde configurado; não são uma exportação da frota.
- **Manutenção.** Após cada versão do agente, confira as [notas de versão](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes), atualize ou limpe `LatestOverride` e reverifique as tabelas datadas de SO. O workbook não mantém um catálogo completo de datas de versões.
