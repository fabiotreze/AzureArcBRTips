# Changelog — Azure Arc SQL Resource Reconciliation

## 1.3.9 — 2026-12-28

- Flags FCI without a partner node or observed active projection, distinguishes conflicting AG health from all projections being unhealthy, and flags AG replicas on FCI. Licenses shows associated services with HA/DR and 14-day LicenseType transitions. Missing containers show inventory age. Connectivity aligns uploadStatus parsing and shows ArcStatus in the 24-hour PAYG grid.
- **Português:** Destaca FCI sem nó parceiro e sem projeção ativa observada, distingue divergência de saúde e ausência de projeção saudável em AG, e sinaliza AG com réplica em FCI. Licenças mostra serviços associados com HA/DR e alternâncias de LicenseType em 14 dias. Contêiner ausente mostra a idade do inventário. Conectividade alinha a leitura de uploadStatus e mostra ArcStatus na grade PAYG de 24 h.

- The FCI summary reads declared nodes only from consolidated projections. A populated license other than HADR counts as active. The AG-on-FCI grid collects replicas and FCIs by AG ID.
- **Português:** O resumo FCI lê nós declarados só na projeção consolidada. Licença preenchida diferente de HADR conta como ativa. A grade AG sobre FCI reúne as réplicas e FCIs por ID do AG.

## 1.3.8 — 2026-12-28

- Connectivity lists Arc PAYG hosts whose last usage upload is more than 24 hours old or missing. Extension health adds upload failure cause hints while keeping its three-day calendar window and severity.
- **Português:** Conectividade lista hosts Arc PAYG com envio de uso há mais de 24 h ou sem data. A saúde da extensão acrescenta indícios da causa da falha de envio e mantém a janela de 3 dias de calendário e a severidade.

## 1.3.7 — 2026-12-26

- **Docs only, no query change.** New "Known limits" note and `REFERENCES.md` row: the FCI host/node join compares the cluster-reported host name against the Arc machine's Azure *resource* name, not its live OS hostname. [The two are independent and the resource name doesn't update automatically](https://learn.microsoft.com/azure/azure-arc/servers/azcmagent-connect) after onboarding with a custom `--resource-name` or after renaming the OS without reconnecting the agent — a healthy, connected node can still show as "not matched" solely because of this naming gap.
- **Português:** **Somente documentação, sem mudança de consulta.** Nova nota de "Limites conhecidos" e linha em `REFERENCES.md`: a junção de host/nó do FCI compara o nome de host informado pelo cluster com o nome do *recurso* do Azure da máquina Arc, não com o hostname real do SO. [Os dois são independentes e o nome do recurso não se atualiza sozinho](https://learn.microsoft.com/azure/azure-arc/servers/azcmagent-connect) após onboarding com `--resource-name` personalizado ou após renomear o SO sem reconectar o agente — um nó saudável e conectado ainda pode aparecer como "sem correspondência" só por causa dessa diferença de nome.

## 1.3.6 — 2026-12-25

- A reported SQL extension provisioning failure remains a source failure when the status message is absent.
- **Português:** a falha informada de provisionamento da extensão SQL continua sendo falha da fonte quando não há mensagem.

- Final offline review: FCI host/node joins use the subscription and resource group on both sides, exclude Azure VM projections on both sides, and classify explicit `alwaysOnRole` consistently across the summary and reference panels. Removed unreachable informational/health-difference branches. License exceptions exclude ESU `Terminated`, `Completed` and `Deleted`; the guides distinguish ARG page size from the grid limit and identify Linux extension evidence as preview.
- **Português:** revisão offline final: junções FCI de hosts/nós usam assinatura e grupo de recursos em ambos os lados, excluem projeções de VMs Azure nos dois lados e classificam `alwaysOnRole` de forma consistente no resumo e nos painéis de referência. Removidos ramos informativos/de divergência de saúde inalcançáveis. Exceções de licença excluem ESU `Terminated`, `Completed` e `Deleted`; os guias distinguem o tamanho da página ARG do limite da grade e indicam o preview da extensão Linux.

- **Fixes (calculation logic, full-repo audit):**
  1. *FCI host not matched*: the join key is now built from the short host name (`split(hostName,'.')[0]`) before comparing, matching the normalization already used correctly in the Node and Consolidated items; previously an FQDN-vs-short-name mismatch could make a healthy, correctly connected node show up as "not matched."
  2. *FCI summary*, *FCI host, no node* and *FCI node not declared*: Consolidated-versus-Node classification now prefers the documented `alwaysOnRole` property (`FailoverClusterInstance`/`FailoverClusterNode`, [Learn](https://learn.microsoft.com/rest/api/arcdata/sql-server-instances/get): "alwaysOnRole — The role of the SQL Server, based on availability" with enum values `None`, `FailoverClusterInstance`, `FailoverClusterNode`, `AvailabilityGroupReplica`) when it resolves the role, falling back to the previous array-presence heuristic only when `alwaysOnRole` is empty or `None`.
  3. *License exceptions*: now distinguishes "ESU activation state not reported" (empty) from "ESU license confirmed not active," instead of treating both cases the same way.
- **References:** new row for the `alwaysOnRole` enumeration.
- Queries verified live against an Azure subscription with Arc SQL hosts: 15/15 OK in both editions.
- **Bug fix (same-day follow-up):** the always-visible in-workbook header still read "v1.3.4" after this same release bumped to 1.3.6 — a regression of the same kind already fixed once before (see 1.2.5 below). Now shows "v1.3.6" in both editions; found by an independent root-docs audit comparing the header against the in-workbook "Version history" table and this CHANGELOG.
- **Bug fixes (final certification review):** *FCI host not matched* normalized only the declared host name side of its join (`split(hostName,'.')[0]`), still comparing it against the raw, un-split Arc machine resource name; two identical FQDNs that used to match under the pre-1.3.6 logic could now be wrongly reported as "not matched". The machine side of the join is now normalized the same way. Separately, *FCI host, no node* and *FCI node not declared* decide Node-vs-Consolidated with `alwaysOnRole =~ 'FailoverClusterNode' OR (fallback heuristic)`, but the fallback heuristic (IP addresses present, no host names or SQL instance IDs) could still fire even when `alwaysOnRole` explicitly resolved to `'FailoverClusterInstance'` — the opposite role — because it was never gated on `alwaysOnRole` being empty. The fallback now only applies when `alwaysOnRole` is empty or `'None'`, matching the precedence the CHANGELOG already describes for *FCI summary*.
- **Português:** **Correções (lógica de cálculo, auditoria completa do repositório):**
  1. *FCI host not matched*: a chave de junção agora usa o nome curto do host (`split(hostName,'.')[0]`) antes de comparar, igual à normalização já usada corretamente nos itens de Node e Consolidated; antes, uma diferença entre FQDN e nome curto podia fazer um node saudável e corretamente conectado aparecer como "não encontrado".
  2. *FCI summary*, *FCI host, no node* e *FCI node not declared*: a classificação Consolidated/Node agora prioriza a propriedade documentada `alwaysOnRole` (`FailoverClusterInstance`/`FailoverClusterNode`, [Learn](https://learn.microsoft.com/rest/api/arcdata/sql-server-instances/get): "alwaysOnRole — The role of the SQL Server, based on availability" com os valores `None`, `FailoverClusterInstance`, `FailoverClusterNode`, `AvailabilityGroupReplica`) quando ela resolve o papel, caindo na heurística anterior de presença no array só quando `alwaysOnRole` está vazio ou `None`.
  3. *License exceptions*: agora diferencia "estado de ativação do ESU não informado" (vazio) de "licença de ESU confirmada como inativa", em vez de tratar os dois casos da mesma forma.
- **Referências:** nova linha para a enumeração `alwaysOnRole`.
- Consultas verificadas ao vivo em uma assinatura Azure com hosts SQL Arc: 15/15 OK nas duas edições.
- **Correção de bug (continuação no mesmo dia):** o cabeçalho sempre visível do workbook ainda mostrava "v1.3.4" depois que este mesmo lançamento avançou para 1.3.6 — uma regressão do mesmo tipo já corrigida antes (ver 1.2.5 abaixo). Agora mostra "v1.3.6" nas duas edições; achado por uma auditoria independente de documentação raiz que comparou o cabeçalho com a tabela "Histórico de versões" do próprio workbook e este CHANGELOG.
- **Correções de bug (revisão final de certificação):** *FCI host not matched* normalizava só o lado do hostname declarado no join (`split(hostName,'.')[0]`), comparando ainda contra o nome bruto, sem split, do recurso de máquina Arc; dois FQDNs idênticos que batiam na lógica anterior à 1.3.6 agora podiam ser incorretamente reportados como "não encontrados". O lado da máquina do join agora é normalizado da mesma forma. Separadamente, *FCI host, no node* e *FCI node not declared* decidem Node versus Consolidated com `alwaysOnRole =~ 'FailoverClusterNode' OU (heurística de fallback)`, mas a heurística de fallback (IPs presentes, sem hostnames nem IDs de instância SQL) ainda podia disparar mesmo quando `alwaysOnRole` resolvia explicitamente para `'FailoverClusterInstance'` — o papel oposto — porque nunca dependia de `alwaysOnRole` estar vazio. O fallback agora só se aplica quando `alwaysOnRole` está vazio ou é `'None'`, igual à precedência que o CHANGELOG já descreve para *FCI summary*.

## 1.3.5 — 2026-12-24

- **References:** new standalone annex (`REFERENCES.md` / `REFERENCES.pt-BR.md`), one row per rule the workbook checks, with the Microsoft Learn source and a verbatim supporting excerpt; entries without a single clean supporting sentence say so explicitly instead of paraphrasing. No query change. Checked 2026-12-24.
- **CI:** `Test-WorkbookStandard.Tests.ps1` now requires every CHANGELOG entry (current and historical) to carry Portuguese text, with a documented, closed allowlist (`WorkbookStandard.Allowlist.json`) for entries that predate the bilingual convention; no new entry may be added to that list.
- **Português:** **Referências:** novo anexo independente (`REFERENCES.md` / `REFERENCES.pt-BR.md`), uma linha por regra verificada pelo workbook, com a fonte do Microsoft Learn e um trecho de apoio literal; entradas sem uma frase única de apoio dizem isso explicitamente, em vez de parafrasear. Sem mudança de consulta. Verificado em 2026-12-24.
- **CI:** `Test-WorkbookStandard.Tests.ps1` agora exige que toda entrada do CHANGELOG (atual e histórica) tenha texto em português, com uma lista de exceção documentada e fechada (`WorkbookStandard.Allowlist.json`) para entradas anteriores ao padrão bilíngue; nenhuma entrada nova pode entrar nessa lista.

## 1.3.4 — 2026-12-23

- **Connectivity (`InstanceFreshness`)** now also lists SQL instances whose Arc machine is not Connected (Disconnected, Expired, AwaitingConnection), as in the machine status check of [Troubleshoot Azure extension for SQL Server](https://learn.microsoft.com/en-us/sql/sql-server/azure-arc/troubleshoot-extension). Before, only the instance status was filtered, so an instance reported as Connected on an Expired machine was missed. The 3-day limit of the extension health check is unchanged because it is the default of the Microsoft query. Portal not verified.
- **Português:** **Conectividade (`InstanceFreshness`)** passa a listar também instâncias SQL cuja máquina Arc não está Connected (Disconnected, Expired, AwaitingConnection), como na checagem de status da máquina de [Troubleshoot Azure extension for SQL Server](https://learn.microsoft.com/en-us/sql/sql-server/azure-arc/troubleshoot-extension). Antes, só o status da instância era filtrado, e uma instância Connected em máquina Expired não aparecia. O limite de 3 dias da saúde da extensão não mudou, por ser o padrão da query da Microsoft. Portal não verificado.

## 1.3.3 — 2026-12-21

- **Layout:** the *History* switch was removed from the global filter row; the last 5 versions now appear with **Guidance** On (default Off), leaving two global controls so the row fits with long subscription names. Hidden text, footer and parameters of the other language were removed from each edition; queries, `SelectedTab` navigation and icons are unchanged. Published on 2026-12-21: both editions were deployed from their own public Deploy to Azure buttons and the workbook resources were present; navigation was spot-checked separately in a lab (not exhaustive).
- **Português:** **Layout:** a chave *Histórico* saiu da linha de filtros globais; as 5 últimas versões aparecem com **Orientações** On (padrão Off), deixando dois controles globais para a linha caber com nomes longos de assinatura. Textos, rodapé e parâmetros ocultos do outro idioma foram removidos de cada edição; consultas, navegação por `SelectedTab` e ícones não mudaram. Publicada em 2026-12-21: as duas edições foram implantadas com os próprios botões públicos Deploy to Azure e os recursos de workbook estavam presentes; a navegação foi verificada por amostragem, separadamente, em laboratório (não exaustiva).

## 1.3.2 — 2026-12-20

- **Local navigation candidate (not published):** one native tab bar writes directly to hidden `SelectedTab`, the same state that controls the content. Filters, Guidance, queries and icons are unchanged. Portal retest pending for both editions.
- **Português:** **Candidato local de navegação (não publicado):** uma única barra de abas nativa grava diretamente no `SelectedTab` oculto, o mesmo estado que controla o conteúdo. Filtros, Orientações, consultas e ícones não mudaram. Reteste no portal pendente nas duas edições.

## 1.3.1 — 2026-12-20

- **Local retest candidate (not published):** independent deployment in one language with no language switch or cross-edition link, one group of global controls, and one horizontal toolbar with a current-section label in the content. No query or status icon changed. The portal retest is pending.
- **Português:** **Candidato local para reteste (não publicado):** implantação independente em um idioma, sem troca nem link entre edições, com um grupo de controles globais e uma barra horizontal com indicação da seção atual no conteúdo. Nenhuma consulta ou ícone de status foi alterado. Reteste no portal pendente.

## 1.3.0 — 2026-12-20

- **Status icons:** every grid starts with a factual `findingStatus` column: *Technical exception* (warning icon), *No data* (unknown), *Failure reported by source* (critical, only for `provisioningState` Failed) and *Informational* (info), with the text next to the icon. In 12 of the 15 grids the previous icon rule pointed to a `severity` column that the query did not return, so findings had no icon. In the FCI summary, AG summary and license grids, `severity` remains the internal filter and sort key and is hidden. Same filters: no row is added or removed.
- **Language:** grid titles follow *Language* with faithful translations (six Portuguese titles did not translate the English one); one button bar per language (toolbar), each writing its own parameter (`SelectedTabEN` / `SelectedTabPT`); `SelectedTab` follows the bar of the selected language (criteria parameter); no tabs-style bar; no "EN / PT" titles, tabs or messages. The bilingual no-data message was removed (the portal shows its own). The *Subscriptions* and *Language* selectors, shared by both languages, keep a bilingual label.
- **Guidance and parameters:** *Guidance* switch (Off by default) hides the long texts, so each tab shows one or two lines; *Version history* switch (Off) shows the last 5 versions and a link to this file. Every visible parameter has a label and a description.
- **Header and footer:** one-line header (name, version, read-only queries, scope, Reader) and a two-line footer that is always visible (independence notice, minimum permission Reader, disclaimer, guide, history and the AI notice).
- **Names and deployment:** the 15 queries have descriptive names (for example `fci-summary`, `ag-summary`) instead of GUIDs. Display name "Azure Arc SQL Resource Reconciliation". The Portuguese guide deploys the new `templates/arc-sql-resource-reconciliation-pt-br-azuredeploy.json`, which opens in Portuguese; the English template keeps its path.
- **Guides:** 12-section order, AI notice at the top, "No preview items (checked on 2026-12-20)"; the Licenses row no longer mentions provisioning state (not used since 1.2.6). Offline tests pass; portal not verified.
- **Português:** **Ícones de situação:** toda grade começa com a coluna factual `findingStatus`: *Exceção técnica* (ícone de aviso), *Sem dado* (desconhecido), *Falha informada pela fonte* (crítico, só para `provisioningState` Failed) e *Informativo* (info), com o texto ao lado do ícone. Em 12 das 15 grades a regra de ícone anterior apontava para uma coluna `severity` que a consulta não retornava, e os achados ficavam sem ícone. Nos resumos de FCI e de AG e na grade de licenças, `severity` continua como chave interna de filtro e ordenação e fica oculta. Mesmos filtros: nenhuma linha entra ou sai.
- **Idioma:** os títulos das grades seguem *Language* com tradução fiel (seis títulos em português não traduziam o inglês); uma barra de botões por idioma (toolbar), cada uma gravando o próprio parâmetro (`SelectedTabEN` / `SelectedTabPT`); `SelectedTab` segue a barra do idioma escolhido (parâmetro de critério); sem barra no estilo abas; sem títulos, abas ou mensagens "EN / PT". A mensagem bilíngue de grade vazia foi removida (o portal mostra a dele). Os seletores *Assinaturas* e *Idioma*, comuns aos dois idiomas, mantêm rótulo bilíngue.
- **Orientações e parâmetros:** chave *Orientações* (padrão Off) oculta os textos longos, e cada aba mostra uma ou duas linhas; chave *Histórico de versões* (Off) mostra as 5 últimas versões e o link para este arquivo. Todo parâmetro visível tem rótulo e descrição.
- **Cabeçalho e rodapé:** cabeçalho de uma linha (nome, versão, consultas somente leitura, escopo, Leitor) e rodapé de duas linhas sempre visível (independência, permissão mínima Leitor, aviso legal, guia, histórico e aviso de IA).
- **Nomes e implantação:** as 15 consultas têm nomes descritivos (por exemplo `fci-summary`, `ag-summary`) no lugar de GUIDs. Nome de exibição "Azure Arc SQL Resource Reconciliation". O guia em português implanta o novo `templates/arc-sql-resource-reconciliation-pt-br-azuredeploy.json`, que abre em português; o template em inglês mantém o caminho.
- **Guias:** ordem de 12 seções, aviso de IA no topo, "Nenhum item em preview (verificado em 2026-12-20)"; a linha de Licenças não cita mais o estado de provisionamento (fora de uso desde a 1.2.6). Testes offline passam; portal não verificado.

## 1.2.12 — 2026-12-19

- Standardizes the bilingual notice about AI assistance, human review and data protection. No query or analysis rule change.
- **Português:** padroniza o aviso bilíngue sobre apoio de IA, revisão humana e proteção de dados. Sem mudanças nas consultas ou nas regras de análise.

## 1.2.11 — 2026-12-19

- Database host findings distinguish a missing agent status and `AwaitingConnection` from an explicit disconnection. Existing SQL relationship and extension checks remain in place.
- **Português:** os achados de host do banco distinguem status ausente e `AwaitingConnection` de desconexão explícita. As verificações de relacionamentos e extensões SQL foram mantidas.

## 1.2.10 — 2026-11-13

- **Text:** documentation sources re-verified on 2026-11-13 (disconnect SQL Server from Azure Arc, FCI view, SQL license API); the FCI tab now notes the documented instance naming (network name) as a possible reason for not-matched declared hosts. No query or logic change; the ARG strategy source keeps its 2026-11-06 date.
- **Português:** fontes de documentação reverificadas em 2026-11-13 (desconectar o SQL Server do Azure Arc, visão FCI, API de licenças SQL); a aba FCI agora registra a nomenclatura documentada da instância (nome de rede) como possível motivo de hosts declarados sem correspondência. Sem mudança de query ou lógica; a fonte de estratégia ARG mantém a data de 2026-11-06.

## 1.2.9 — 2026-11-13

- **Text:** Portuguese accents restored in labels, descriptions and editorial history (for example *Versão exata*, *Referência*). No query or logic change.
- **Português:** acentuação do português restaurada em rótulos, descrições e histórico editorial (por exemplo *Versão exata*, *Referência*). Sem mudança de query ou lógica.

## 1.2.8 — 2026-11-13

- **SQL extension health (`SQLExtensionHealth`)** now follows the Microsoft definition in [Troubleshoot Azure extension for SQL Server](https://learn.microsoft.com/en-us/sql/sql-server/azure-arc/troubleshoot-extension) (verified on 2026-11-13): status message without `SQL Server Extension Agent: Healthy`, `uploadStatus : OK` missing, last `timestampUTC` outside the last 3 days (the default of the Microsoft query) or absent, or provisioning not Succeeded. The machine status check of that article stays in the Connectivity tab. A `Healthy` message that carries a plugin failure is still not judged. Portal not verified.
- **Português:** a **saúde da extensão SQL (`SQLExtensionHealth`)** passa a seguir a definição da Microsoft em [Troubleshoot Azure extension for SQL Server](https://learn.microsoft.com/en-us/sql/sql-server/azure-arc/troubleshoot-extension) (verificado em 2026-11-13): mensagem de status sem `SQL Server Extension Agent: Healthy`, `uploadStatus : OK` ausente, `timestampUTC` fora dos últimos 3 dias (padrão da query da Microsoft) ou ausente, ou provisionamento diferente de Succeeded. A checagem de status da máquina desse artigo permanece na aba Conectividade. Mensagem `Healthy` com falha de plugin continua não julgada. Portal não verificado.

## 1.2.7 — 2026-11-10

- The `finding` text and the `rpValidation` value (`Pending`) in the exception queries now follow the *Language* parameter; they were always English (category codes are unchanged). Portal rendering not verified.
- **Português:** os textos de `finding` e o valor de `rpValidation` (`Pendente`) das consultas de exceção agora seguem o parâmetro *Language*; antes eram sempre em inglês (códigos de categoria inalterados). Renderização no portal não verificada.

## 1.2.6 — 2026-11-10

- License exceptions query: removed `properties.provisioningState` and `properties.state`, which are not in the Microsoft.AzureArcData `SqlServerLicense` / `SqlServerEsuLicense` API specs (checked with `scripts/Test-ArcWorkbookContract.ps1`). ESU licenses are now flagged when `activationState` is not Active (documented values: Inactive, Active, Terminated). The `status` and `provisioningState` columns were removed. Portal rendering not verified.
- **Português:** Consulta de exceções de licença: removidas `properties.provisioningState` e `properties.state`, que não constam nos specs de `SqlServerLicense` / `SqlServerEsuLicense` (verificado com `scripts/Test-ArcWorkbookContract.ps1`). Licenças ESU passam a ser sinalizadas quando `activationState` não é Active (valores documentados: Inactive, Active, Terminated). Colunas `status` e `provisioningState` removidas. Renderização no portal não verificada.

## 1.2.5 — 2026-11-10

- No query changed. The Language parameter now opens in English, like the other workbooks (Português stays available). The in-workbook banner showed 1.2.3; it now shows the real version. Portal rendering not verified.
- **Português:** Nenhuma query alterada. O parâmetro Language agora abre em English, como os outros workbooks (Português continua disponível). O banner dentro do workbook mostrava 1.2.3; agora mostra a versão real. Renderização no portal não verificada.

## 1.2.4 — 2026-11-10

- No query changed. All grids now offer Export to Excel and show a status icon in the severity column. Portal rendering not verified.
- **Português:** Nenhuma query alterada. Todas as grades oferecem exportação para Excel e ícone de status na coluna severity. Renderização no portal não verificada.

## 1.2.3 — 2026-11-06

- Connectivity: extension health no longer flags plugin or component statuses ("status":"Error...") inside a message that is otherwise Healthy with upload OK; in a real run this flagged hosts that were healthy overall. Provisioning, non-Healthy status and upload failures are still reported.
- **Português:** Conectividade: a saúde da extensão não sinaliza mais status de plugin/componente em mensagem Healthy com upload OK (ruído em hosts saudáveis). Provisionamento, status não Healthy e falha de upload continuam reportados.

## 1.2.2 — 2026-11-06

- Connectivity: removed the stale-inventory check and its threshold parameter. In a real run, instances with status Connected on hosts with a healthy extension showed old inventory timestamps (cause not verified), so the check produced false positives. The instance status check remains; the inventory timestamp is shown for context only.
- **Português:** Conectividade: removida a verificação de inventário antigo e seu parâmetro de limite (falsos positivos em instâncias Connected com extensão saudável; causa não verificada). A verificação de status da instância permanece; o horário do inventário é só contexto.

## 1.2.1 — 2026-11-06

- FCI: new queries for a host declared by the consolidated projection without a node projection (observed in the lab) and a node projection whose container is not among the declared hosts (host names compared without domain suffix; heuristic).
- Connectivity: new query for instances that remain while their existing Arc machine has no SQL extension.
- EN/PT guides: new diagram limited to Arc machine plus SQL extension, classification table and direct-provider validation outcomes, updated scenario coverage.
- All fifteen queries executed in a lab subscription without error; portal rendering and positive cases for the extension and node-container queries remain not verified.
- **Português:** FCI: host declarado sem projeção de nó e projeção de nó não declarada; Conectividade: instância sem extensão no host; novo diagrama, tabela de classificação e resultados de validação nos guias. Quinze queries executadas em laboratório; renderização no portal e casos positivos de extensão ausente e nó/contêiner não verificados.

## 1.2.0 — 2026-11-06

- Orphan detection: databases and availability groups are now flagged when their parent instance exists but its Arc machine is absent from ARG (transitive orphans), or the instance has no container. Instance-to-container rows show inventory age.
- Match both `WindowsAgent.SqlServer` and `LinuxAgent.SqlServer` extensions.
- New **Connectivity** tab with a stale-inventory threshold parameter (default 30 days): instance status other than Connected, stale or missing inventory, and SQL extension provisioning/health/upload/plugin errors (message-format heuristic).
- Database-host query exposes whether an agent proxy URL is configured (boolean only). Connection mode is not judged as an exception.
- Add scenario coverage table (with verified/not verified status) to the EN/PT guides.
- All twelve queries executed without error in a lab subscription (PT and EN); this checks syntax and scope, not behavior on other topologies. Portal rendering remains not verified.
- **Português:** órfãos transitivos (bancos/AGs de instâncias sem máquina Arc), extensão Linux, nova aba Conectividade com limite de inventário antigo, tabela de cobertura de cenários. Doze queries executadas sem erro em assinatura de laboratório; renderização no portal não verificada.

## 1.1.0 — 2026-11-06

- Add a Relationships query for databases whose parent SQL instance runs on an Arc machine that is not Connected or lacks a Succeeded SQL extension; one row per SQL instance with database count and up to five sample names.
- Add a resource-model diagram and a finding-to-query table to the EN/PT guides.
- Query execution and portal rendering in the target environment remain not verified.
- **Português:** nova query em Relacionamentos para bancos cuja instância SQL está em máquina Arc fora de Connected ou sem extensão SQL Succeeded (uma linha por instância); diagrama do modelo de recursos e tabela achado-consulta nos guias EN/PT. Execução e renderização no ambiente-alvo não verificadas.

## 1.0.0 — 2026-11-06

- Initial repository integration with project guides EN/PT, generated ARM template and bilingual root catalog entry.
- Nine exception queries across four query tabs plus a validation guide; no full healthy inventory.
- Exclude known Azure VM containers while retaining unresolved parent candidates; match SQL extensions by publisher/type rather than resource name.
- Filter healthy FCI/AG summaries; preserve missing status metadata; correlate AG projections by ID rather than display name, keeping missing IDs separate.
- License resources only appear for incomplete SQL license fields or explicit non-Succeeded provisioning; no entitlement or billing conclusions.
- JSON and offline parameter/navigation checks performed locally. Target-environment query execution, positive/negative cases and portal navigation remain not verified.
- **Português:** integração inicial com guias EN/PT, template e catálogo; nove queries de exceção; escopo Arc; correlação AG por ID; metadados desconhecidos preservados; licenças sem conclusões de cobrança/direitos. Validação local; execução, casos positivos/negativos e navegação no ambiente-alvo não verificados.
