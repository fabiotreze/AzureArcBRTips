# Changelog — Azure Arc SQL Server PAYG Readiness

## 2.8.1 — 2026-12-23

- **Texts:** the Architecture method text now says that Standard on a physical host is capped at 24 cores (32 on SQL Server 2025), as the query does; the 32-core limit cites the Learn compute-capacity page (the Arc billing page cites only 24); the *How to use* line about VM ID changes now follows Learn (renaming, moving the private link scope or re-onboarding after 45 days offline can change the ID; same ID: only the disconnected period is billed; new ID: new ESU subscription with full bill-back; source link added) and the unsupported advice to disconnect before infrastructure changes was removed. Queries unchanged.
- **Português:** **Textos:** o método da Arquitetura agora diz que Standard em host físico é limitado a 24 núcleos (32 no SQL Server 2025), como na consulta; o limite de 32 núcleos cita a página de capacidade computacional do Learn (a página de cobrança do Arc cita só 24); a linha de *Como usar* sobre troca de VM ID agora segue o Learn (renomear, mover o escopo de link privado ou novo onboarding após 45 dias offline pode alterar o ID; link da fonte incluído; mesmo ID: cobra só o período desconectado; ID novo: nova assinatura ESU com cobrança retroativa completa) e foi removida a orientação sem fonte de desconectar antes de mudanças de infraestrutura. Consultas inalteradas.

## 2.8.0 — 2026-12-23

- **Summary:** new core metrics for Connected-only hosts, Enterprise, Standard and 2-core packs (estimates, not billing); added a Learn-based connectivity and billing checks section (30-day check-in, VM ID change, unlimited virtualization order, associated services; verified 2026-12-23). **VM detection** now follows the manufacturer and model lists of the Learn query (adds Hetzner, DigitalOcean, UpCloud, oVirt, Alibaba, KubeVirt, Parallels, Bochs, Mission Critical Cloud; drops the broader text match that also flagged "standard pc", "hvm", "innotek", "red hat" alone). Queries stay within 12,000 characters. **Fixes:** "Enterprise Evaluation" is no longer ranked as billable Enterprise; Xen (mixed case) is detected as a VM; the script-match check is case-insensitive for `LicenseType`. **Texts:** the Standard 24/32-core limit is now described consistently as an estimate approximation (not a billing cap), also for physical hosts. **Audit fixes:** *2-core packs* now rounds up per host (`ceiling`) instead of truncating the total; *SQL 2014/2016 and ESU* lists only 2014 and 2016 (as the tile and the Learn ESU page), and shows "No SQL extension on the host" or "Instance without Arc machine" instead of the misleading "Out of support without ESU"; Step 7 explains that *Script would select (ARG)* counts by extension and can exceed the billable hosts (Express, Developer and HA/DR-only hosts). Checked live on one subscription: totals reconcile with the official billing query. *SQL 2014/2016 without ESU* no longer counts Developer, Evaluation and Express instances (free editions). Checked in the portal on a large tenant (235 subscriptions): all tabs load without errors. Local candidate: portal click test pending. **ESU gap table:** Developer, Evaluation and Express hosts are no longer listed (same rule as the summary card and the version matrix). **ESU gap:** hosts with an Expired Arc agent get an explicit warning (certificate expiry ends the ESU subscription; re-onboarding needs a new ESU with bill-back). **Connectivity and pCore:** Validations flags PAYG hosts offline for more than 30 days (approximate; the subscription expires per Learn) and ESU-enabled hosts with an expired agent (same resource ID: disconnected period billed; new ID: new ESU with full bill-back); the other-cloud signal now includes Alibaba; the pCore alignment table flags physical servers with a pCore license applied (no unlimited virtualization).
- **Português:** **Resumo:** novas métricas de núcleos para hosts Connected, Enterprise, Standard e pacotes de 2 núcleos (estimativas, não cobrança); seção de verificações de conectividade e cobrança baseada no Learn (check-in de 30 dias, troca de VM ID, ordem da virtualização ilimitada, serviços associados; verificado em 2026-12-23). **Detecção de VM** agora segue as listas de fabricante e modelo da consulta do Learn (inclui Hetzner, DigitalOcean, UpCloud, oVirt, Alibaba, KubeVirt, Parallels, Bochs, Mission Critical Cloud; remove a busca textual mais ampla que também marcava "standard pc", "hvm", "innotek", "red hat" isolados). Consultas dentro de 12.000 caracteres. **Correções:** "Enterprise Evaluation" não é mais classificada como Enterprise cobrável; Xen (maiúsculas/minúsculas) é detectado como VM; a comparação do script ignora maiúsculas em `LicenseType`. **Textos:** o limite Standard de 24/32 núcleos agora é descrito de forma consistente como aproximação da estimativa (não teto de cobrança), inclusive em hosts físicos. **Correções da auditoria:** *Pacotes de 2 núcleos* agora arredonda para cima por host (`ceiling`) em vez de truncar o total; *SQL 2014/2016 e ESU* lista só 2014 e 2016 (como o bloco e a página de ESU do Learn) e mostra "Sem extensão SQL no host" ou "Instância sem máquina Arc" em vez do enganoso "Fora de suporte sem ESU"; o Passo 7 explica que *Script selecionaria (ARG)* conta pela extensão e pode superar os hosts cobráveis (Express, Developer e somente HA/DR). Conferido ao vivo em uma assinatura: os totais fecham com a consulta oficial de cobrança. *SQL 2014/2016 sem ESU* deixa de contar instâncias Developer, Evaluation e Express (edições gratuitas). Conferido no portal em um tenant grande (235 assinaturas): todas as abas carregam sem erros. Candidata local: teste de clique no portal pendente. **Tabela ESU gap:** hosts com Developer, Evaluation e Express não são mais listados (mesma regra do card do resumo e da matriz de versões). **ESU gap:** hosts com agente Arc Expired recebem alerta explícito (a expiração do certificado encerra a assinatura ESU; reinstalar exige novo ESU com bill-back). **Conectividade e pCore:** Validações sinaliza hosts PAYG offline há mais de 30 dias (aproximação; a assinatura expira segundo o Learn) e hosts com ESU habilitado e agente expirado (mesmo ID: cobra o período desconectado; ID novo: novo ESU com cobrança retroativa completa); o sinal de outro provedor agora inclui Alibaba; a tabela de alinhamento pCore sinaliza servidores físicos com licença pCore aplicada (sem virtualização ilimitada).

## 2.7.0 — 2026-12-23

- **Estimate:** Standard on a physical host is now capped at 24 cores, as on a VM (Learn: manage-license-billing, verified 2026-12-23; the Learn billing page states 24, the workbook keeps 32 for SQL Server 2025 from the compute-capacity page). The two core metrics in Summary now say which hosts they cover. Queries stay within the 12,000-character limit. Local candidate: portal click test pending.
- **Português:** **Estimativa:** Standard em host físico agora é limitado a 24 núcleos, como em VM (Learn: manage-license-billing, verificado em 2026-12-23; a página de cobrança do Learn cita 24, o workbook mantém 32 para SQL Server 2025 pela página de capacidade computacional). As duas métricas de núcleos do Resumo agora dizem quais hosts cobrem. Consultas dentro do limite de 12.000 caracteres. Candidata local: teste de clique no portal pendente.

## 2.6.3 — 2026-12-21

- **Cleanup:** hidden text, footer and Guidance parameter of the other language were removed from each edition. Visible content, filters, `SelectedTab` navigation, queries and icons are unchanged. Published on 2026-12-21: both editions were deployed from their own public Deploy to Azure buttons and the workbook resources were present; navigation was spot-checked separately in a lab (not exhaustive).
- **Português:** **Limpeza:** textos, rodapé e parâmetro Orientações ocultos do outro idioma foram removidos de cada edição. Conteúdo visível, filtros, navegação por `SelectedTab`, consultas e ícones não mudaram. Publicada em 2026-12-21: as duas edições foram implantadas com os próprios botões públicos Deploy to Azure e os recursos de workbook estavam presentes; a navegação foi verificada por amostragem, separadamente, em laboratório (não exaustiva).

## 2.6.2 — 2026-12-20

- **Local navigation candidate (not published):** one native tab bar writes directly to hidden `SelectedTab`, the same state that controls the content. Filters, Guidance, queries and icons are unchanged. Portal retest pending for both editions.

## 2.6.1 — 2026-12-20

- **Local retest candidate (not published):** independent deployment in one language with no language switch or cross-edition link, one group of global controls, and one horizontal toolbar with a current-section label in the content. Removed the duplicate PAYG route links; the eight written steps remain under Guidance. No query or status icon changed. The portal retest is pending.
- **Português:** **Candidato local para reteste (não publicado):** implantação independente em um idioma, sem troca nem link entre edições, com um grupo de controles globais e uma barra horizontal com indicação da seção atual no conteúdo. Removidos os links duplicados da rota PAYG; os oito passos em texto continuam em Orientações. Nenhuma consulta ou ícone de status foi alterado. Reteste no portal pendente.

## 2.6.0 — 2026-12-20

- **Own priority removed:** `PriorityNum`, the *Priority* column and the red/orange/green circle markers were removed from *PAYG review per host*, *Reconciliation backlog*, *Inventory*, *Architecture and core signals*, the *Summary* tiles and *LicenseType × review scope*; the unused `PriorityNum` in *Connected Enterprise/Standard active hosts* was removed too. The workbook computes no priority or score.
- **Facts with workbook icons:** *ArcStatus* (`Connected` success; `Disconnected`/`Expired` warning; other or not reported unknown), *ExtensionState* (`Succeeded` success; `Failed` critical; other states warning; no extension unknown) and *ConversionRisk* (risk listed warning; *No risk signal* success; *Not selected by script* info), with the text next to the icon. New *ReviewReasons* column lists the facts that the former rule used. *PAYG review per host*, *Reconciliation backlog* and *Architecture* are ordered by *CoreEstimateNotBilling* (highest first), then *MachineName*.
- **Reconciliation backlog:** the filter `PriorityNum <= 2` became the boolean *HasReviewReason* (*ReviewReasons* not empty), which selects the same rows (offline emulation over every combination of the conditions). Intermediate columns that no visible column used were dropped from the review and backlog queries.
- **Summary and matrix:** the *High priority hosts* tile became *SQL extension missing or not Succeeded*; tile palette blue. *LicenseType × review scope*: *HighPriority* became *NoArcMachineHosts*, *ArcNotConnectedHosts* and *ExtensionNotSucceededHosts*.
- **Validations:** *SQL 2014/2016 and ESU*, *Recurring PAYG consent and CSP* and *Hosts with pCore applied* show icons instead of emoji prefixes (documented requirement not met warning; unknown subscription type or no visible license unknown; matching plan or consent recorded success; other facts info).
- **One language per screen:** titles and no-data messages follow *Language* (criteria parameters); one button bar per language (toolbar), each writing its own parameter (`SelectedTabEN` / `SelectedTabPT`); `SelectedTab` follows the bar of the selected language (criteria parameter); no tabs-style bar, as in the other Arc workbooks; the guided-path buttons write the parameter of their language. Long texts appear only with *Guidance* = On (default Off). One-line header and two-line footer with the independence and AI notices. In-workbook history shows the last five versions and links here; the placeholder revision column was removed.
- **Name and deployment:** Azure Arc SQL Server PAYG Readiness. One template per language: `arc-sql-payg-readiness-azuredeploy.json` (same path, opens in English) and the new `arc-sql-payg-readiness-pt-br-azuredeploy.json` (opens in Portuguese; only the *Language* default differs). Guides follow the 12-section order. Core estimate rules and estimator queries are unchanged. Portal rendering not verified.
- **Português:** **Prioridade própria removida:** `PriorityNum`, a coluna *Priority* e os marcadores de círculo vermelho/laranja/verde saíram de *Revisão PAYG por host*, *Pendências de reconciliação*, *Inventário*, *Sinais de arquitetura e núcleos*, dos blocos do *Resumo* e de *LicenseType × escopo de revisão*; o `PriorityNum` sem uso em *Hosts Enterprise/Standard ativos e conectados* também saiu. O workbook não calcula prioridade nem pontuação.
- **Português:** **Fatos com ícones do workbook:** *ArcStatus* (`Connected` success; `Disconnected`/`Expired` warning; outro ou não reportado unknown), *ExtensionState* (`Succeeded` success; `Failed` critical; outros estados warning; sem extensão unknown) e *ConversionRisk* (risco listado warning; *Sem sinal de risco* success; *Não selecionado pelo script* info), com o texto ao lado do ícone. A nova coluna *ReviewReasons* lista os fatos que a regra anterior usava. *Revisão PAYG por host*, *Pendências de reconciliação* e *Arquitetura* são ordenadas por *CoreEstimateNotBilling* (maior primeiro) e depois por *MachineName*.
- **Português:** **Pendências de reconciliação:** o filtro `PriorityNum <= 2` virou o booleano *HasReviewReason* (*ReviewReasons* preenchido), que seleciona as mesmas linhas (emulação offline em todas as combinações das condições). Colunas intermediárias que nenhuma coluna visível usava saíram das consultas de revisão e de pendências.
- **Português:** **Resumo e matriz:** o bloco *Hosts prioridade alta* virou *Extensão SQL ausente ou diferente de Succeeded*; paleta dos blocos azul. *LicenseType × escopo de revisão*: *HighPriority* virou *NoArcMachineHosts*, *ArcNotConnectedHosts* e *ExtensionNotSucceededHosts*.
- **Português:** **Validações:** *SQL 2014/2016 e ESU*, *Consentimento PAYG recorrente e CSP* e *Hosts com pCore aplicado* mostram ícones em vez de emojis no início do valor (requisito documentado não atendido warning; tipo de assinatura desconhecido ou nenhuma licença visível unknown; plano coincidente ou consentimento registrado success; demais fatos info).
- **Português:** **Um idioma por tela:** títulos e mensagens sem dados seguem *Language* (parâmetros de critério); uma barra de botões por idioma (toolbar), cada uma gravando o próprio parâmetro (`SelectedTabEN` / `SelectedTabPT`); `SelectedTab` segue a barra do idioma escolhido (parâmetro de critério); sem barra no estilo abas, como nos outros workbooks Arc; os botões do caminho guiado gravam o parâmetro do seu idioma. Textos longos só aparecem com *Orientações* = On (padrão Off). Cabeçalho de uma linha e rodapé de duas linhas com os avisos de independência e de IA. O histórico dentro do workbook mostra as cinco últimas versões e aponta para este arquivo; a coluna de revisão com marcadores a preencher saiu.
- **Português:** **Nome e implantação:** Azure Arc SQL Server PAYG Readiness. Um template por idioma: `arc-sql-payg-readiness-azuredeploy.json` (mesmo caminho, abre em inglês) e o novo `arc-sql-payg-readiness-pt-br-azuredeploy.json` (abre em português; só muda o padrão de *Language*). Os guias seguem a ordem de 12 seções. As regras da estimativa de núcleos e as consultas estimadoras não mudaram. Renderização no portal não verificada.

## 2.5.3 — 2026-12-19

- Standardizes the bilingual notice about AI assistance, human review and data protection. No query or analysis rule change.
- **Português:** padroniza o aviso bilíngue sobre apoio de IA, revisão humana e proteção de dados. Sem mudanças nas consultas ou nas regras de análise.

## 2.5.2 — 2026-12-19

- Separates a missing or awaiting Arc agent status from an explicit disconnection. SQL evidence and readiness criteria remain the same. Time in an Arc state no longer produces a billing conclusion.
- **Português:** distingue status ausente ou aguardando conexão de uma desconexão explícita. As evidências SQL e os critérios de prontidão foram mantidos. O tempo em um estado do Arc não gera mais conclusão de cobrança.

## 2.5.1 — 2026-12-19

- pCore plan matching uses only `Activated` core licenses. The workbook flags approximate matches for separate scope validation. Clarified ARM enum values, limitations of ARG change history and consent guidance.
- The optional exporter rejects incomplete ARG results before writing a CSV and aligns Standard core estimates with the workbook for physical and mixed-edition hosts.
- **Português:** o alinhamento de pCore compara planos apenas de licenças de núcleos em `Activated`. A correspondência ainda exige validação de escopo. Foram esclarecidos os valores do ARM, as limitações do histórico ARG e as orientações sobre consentimento.
- O exportador opcional reprova resultados incompletos antes de gravar o CSV e alinha as estimativas Standard ao workbook para hosts físicos e de edições mistas.

## 2.5.0 — 2026-11-13

- **Query integrity:** the *Hosts by LicenseType* chart now counts distinct hosts with SQL instances on the same base as the summary (it counted SQL extensions, including hosts without instances, so totals differed); the review, first-wave and full-inventory queries were shortened below the 12,000-character guidance with identical output on the test tenant (not measured on a large fleet); SQL Server 2012 is now identified and flagged as out of support (Lifecycle, verified on 2026-11-13; the Learn Arc ESU article covers only 2014 and 2016); the free-edition text no longer claims a 0 USD meter (Learn points to LicenseOnly and the metering rules); the Standard core cap (24, or 32 for SQL Server 2025) is no longer applied to physical machines, because Learn says a physical host without VMs is billed for all its physical cores based on the highest edition installed (verified on 2026-11-13). Socket limits are not evaluated. Core estimates for Standard on physical hosts can therefore increase. Not a billing figure.
- **Português:** Integridade das consultas: o gráfico *Hosts por LicenseType* agora conta hosts distintos com instâncias SQL na mesma base do resumo (contava extensões SQL, inclusive de hosts sem instâncias, então os totais divergiam); as consultas de revisão, primeira onda e inventário completo foram encurtadas abaixo da orientação de 12.000 caracteres com saída idêntica no tenant de teste (não medido em uma frota grande); o SQL Server 2012 agora é identificado e sinalizado como fora de suporte (Lifecycle, verificado em 2026-11-13; o artigo da Learn sobre ESU no Arc cobre só 2014 e 2016); o texto de edição gratuita não afirma mais medidor de 0 USD (a Learn indica LicenseOnly e as regras de medição); o teto de núcleos do Standard (24, ou 32 no SQL Server 2025) não é mais aplicado a máquinas físicas, pois a Learn diz que um host físico sem VMs é cobrado por todos os núcleos físicos com base na maior edição instalada (verificado em 2026-11-13). Limites de sockets não são avaliados. As estimativas de núcleos de Standard em hosts físicos podem, portanto, aumentar. Não é valor de cobrança.

## 2.4.8 — 2026-11-13

- **Text:** Portuguese accents restored in labels, descriptions and editorial history (for example *Versão exata*, *Referência*). No query or logic change.
- **Português:** acentuação do português restaurada em rótulos, descrições e histórico editorial (por exemplo *Versão exata*, *Referência*). Sem mudança de query ou lógica.

## 2.4.7 — 2026-11-11

- **Validation:** the *PAYG change history* table now also lists property changes of the `SQLServerLicense` resource (physical core license scenario, for example `billingPlan` Paid to PAYG), with a *Kind* column (SQL extension or SQLServerLicense); the create/delete table is limited to Create and Delete records. No new query (Validation tab stays at 10). Which license property names appear in `resourcechanges` is not verified; portal rendering not verified.
- **Português:** Validações: a tabela *Histórico de mudanças PAYG* agora também lista mudanças de propriedades do recurso `SQLServerLicense` (cenário de licença de núcleos físicos, por exemplo `billingPlan` de Paid para PAYG), com coluna *Kind* (Extensão SQL ou SQLServerLicense); a tabela de criação/exclusão ficou limitada a registros Create e Delete. Nenhuma consulta nova (a aba Validações continua com 10). Quais nomes de propriedade da licença aparecem no `resourcechanges` não foi verificado; renderização no portal não verificada.

## 2.4.6 — 2026-11-11

- **Validation:** new section *PAYG change history* based on the ARG `resourcechanges` table ([Learn](https://learn.microsoft.com/azure/governance/resource-graph/changes/get-resource-changes), checked 2026-11-10). One table lists changes of the SQL extension settings `LicenseType`, `UsePhysicalCoreLicense`, ESU and recurring consent (before and after, who, client); another lists creation and deletion of the SQL extension and `SQLServerLicense`. This gives a before/after view inside the workbook for recent changes. Two read-only queries (Validation tab now has 10). The retention window is not verified (about 10 days seen in one lab); a new property is not listed as a change and deleted resources have no snapshot. Guided step 8 points to the section. Queries not yet run in the portal by me; rendering not verified.
- **Português:** Validações: nova seção *Histórico de mudanças PAYG* baseada na tabela `resourcechanges` do ARG ([Learn](https://learn.microsoft.com/azure/governance/resource-graph/changes/get-resource-changes), consultado em 10/11/2026). Uma tabela lista mudanças das configurações da extensão SQL `LicenseType`, `UsePhysicalCoreLicense`, ESU e consentimento recorrente (antes e depois, quem, cliente); outra lista criação e exclusão da extensão SQL e de `SQLServerLicense`. Dá uma visão antes/depois dentro do workbook para mudanças recentes. Duas consultas somente leitura (a aba Validações agora tem 10). A janela de retenção não foi verificada (cerca de 10 dias vistos em um lab); propriedade nova não aparece como mudança e recursos excluídos não têm snapshot. O passo 8 do guia aponta para a seção. Consultas ainda não executadas por mim no portal; renderização não verificada.

## 2.4.5 — 2026-11-11

- **How to use (text and buttons only):** the quick path is now an 8-step guided path (scope, baseline, fix the base, triage, cores, prerequisites, script dry run, pilot). Each step says where to look, what to do and when it is done; the buttons follow the steps. The priority text now includes hosts without an Arc machine in ARG and the tab table lists *SQL on Azure VMs*. No query changed. Portal rendering and button navigation not verified.
- **Português:** Como usar (somente texto e botões): o caminho rápido virou um caminho guiado de 8 passos (escopo, linha de base, corrigir a base, triagem, núcleos, pré-requisitos, simulação do script, piloto). Cada passo diz onde olhar, o que fazer e quando está pronto; os botões seguem os passos. O texto de prioridade inclui hosts sem máquina Arc no ARG e a tabela de abas lista *SQL em VMs Azure*. Nenhuma consulta alterada. Renderização no portal e navegação dos botões não verificadas.

## 2.4.4 — 2026-11-11

- **Summary/Inventory:** new tile *Hosts with Arc machine in ARG*; the tile *No Arc machine in ARG* is now *Instance without Arc machine (stale?)*. The Inventory adds *LastInstanceInventory* (instance `lastInventoryUploadTime`) and the flag *No Arc machine (stale instance?)*. Observed in the lab on 2026-11-10: for an instance whose machine is not in ARG, the portal says the Arc machine resource was not found, yet mode shows `Connected` with an old upload date, so that `Connected` is not reliable. In two lab subscriptions 5 of 11 and 54 of 84 hosts had no machine in ARG (same subscription, not found by name either). The cause (for example a deleted machine) and billing behavior are not verified in Microsoft Learn. Portal rendering not verified.
- **Português:** Resumo/Inventário: novo bloco *Hosts com máquina Arc no ARG*; o bloco *Sem máquina Arc no ARG* agora é *Instância sem máquina Arc (residual?)*. O Inventário ganha *LastInstanceInventory* (`lastInventoryUploadTime` da instância) e o sinal *Sem máquina Arc (instância residual?)*. Observado no lab em 10/11/2026: numa instância cuja máquina não está no ARG, o portal informa que o recurso da máquina Arc não foi encontrado, mas o modo mostra `Connected` com data antiga de carga; esse `Connected` não é confiável. Em duas assinaturas do lab, 5 de 11 e 54 de 84 hosts não tinham máquina no ARG (mesma assinatura, também não achada por nome). A causa (por exemplo, máquina excluída) e o comportamento de cobrança não foram verificados na Microsoft Learn. Renderização no portal não verificada.
## 2.4.3 — 2026-11-11

- **Summary:** the *Arc not connected* tile counted hosts whose Arc machine is absent from Azure Resource Graph (empty status is "not Connected"), which inflated it (61 in the lab). It now counts only hosts with an Arc machine whose status is not Connected. New tile *No Arc machine in ARG*; *Arc SQL hosts* renamed *Hosts with SQL instances* (it always included hosts without a visible machine). The Inventory note now describes rows without an Arc machine and where to validate them. The lab split after the change is not verified; portal rendering not verified.
- **Português:** Resumo: o bloco *Arc desconectado* contava hosts sem máquina Arc no ARG (status vazio é "não Connected"), inflando o número (61 no lab). Agora conta só hosts com máquina Arc cujo status não é Connected. Novo bloco *Sem máquina Arc no ARG*; *Hosts Arc SQL* renomeado para *Hosts com instância SQL*. A nota do Inventário descreve as linhas sem máquina Arc e onde validá-las. A divisão no lab após a mudança não foi verificada; renderização no portal não verificada.

## 2.4.2 — 2026-11-10

- **SQL on Azure VMs tab:** the values `NotSet` (license type) and `Unknown` (edition), returned by the API in the lab tenant but not listed in the 2023-10-01 spec enum, are now shown as "Not reported" in the summary and review list; the tab note says so. Verified live: 28 SQL VMs returned in the lab, 4 of them with `NotSet`/`Unknown`. Portal rendering of the change not verified.
- **Português:** aba SQL em VMs Azure: `NotSet` (licença) e `Unknown` (edição), retornados pela API no lab mas fora do enum do spec 2023-10-01, agora aparecem como "Not reported" no resumo e na lista; a nota informa isso. Verificado ao vivo: 28 SQL VMs no lab, 4 com `NotSet`/`Unknown`. Renderização no portal da mudança não verificada.

## 2.4.1 — 2026-11-10

- **Text only (PAYG review tab):** the note now gives a reading order for the three tables, the priority rule applied by the query (High, Medium, OK), a column legend, and notes on hosts without an Arc machine and on free/test editions (the script does not filter by edition). No query changed. Portal rendering not verified.
- **Português:** somente texto (aba Revisão PAYG): ordem de leitura das três tabelas, regra de prioridade da consulta (Alta, Média, OK), legenda das colunas e notas sobre hosts sem máquina Arc e edições gratuitas/teste (o script não filtra por edição). Nenhuma consulta alterada. Renderização no portal não verificada.

## 2.4.0 — 2026-11-10

- **New tab "SQL on Azure VMs":** license type summary (PAYG, AHUB, DR) by edition and a review list for paid editions of `Microsoft.SqlVirtualMachine`, joined to the compute VM by `virtualMachineResourceId`. Free editions (Developer, Express) are listed separately; DR is treated as the free HA/DR replica, not as "AHB off". Property names and enum values checked with `scripts/Test-ArcWorkbookContract.ps1` against the 2023-10-01 spec. Software Assurance and vCores are not visible. Not run against live SQL VMs; portal rendering not verified.
- **Português:** nova aba "SQL em VMs Azure": resumo por tipo de licença (PAYG, AHUB, DR) e edição, e lista de revisão das edições pagas de `Microsoft.SqlVirtualMachine`. Developer e Express separadas; DR é a réplica HA/DR gratuita. Propriedades conferidas com o script de contrato (spec 2023-10-01). Software Assurance e vCores não visíveis. Não executado em SQL VMs reais; renderização no portal não verificada.

## 2.3.3 — 2026-11-10

- **SQLServerLicense validation:** removed the `Scope` column (`properties.scope`), which is not in the `SqlServerLicense` API spec; the documented fields are `scopeType` and `tenantId` (checked with `scripts/Test-ArcWorkbookContract.ps1`). Portal rendering not verified.
- **Português:** validação de SQLServerLicense: coluna `Scope` removida (`properties.scope` não consta no spec; os campos documentados são `scopeType` e `tenantId`). Renderização no portal não verificada.

## 2.3.2 — 2026-11-10

- **Language parameter:** removed the non-standard `defaultValue` and the per-item `selected` flags; they appear to make the portal offer a *Default items* choice that sets a value outside EN/PT (red parameter). The initial value is now English, same as the agent-support workbook (options: English and Português). Not reproduced outside the portal; portal rendering not verified.
- **Português:** parâmetro Language sem `defaultValue` e sem `selected`, que parecem gerar a opção *Default items* com valor fora de EN/PT. Idioma inicial agora English (como no agent-support). Renderização no portal não verificada.

## 2.3.1 — 2026-11-10

- indexof in extension-to-host joins is now case-insensitive (indexof(tolower(id), '/extensions')) in 11 queries, matching the reconciliation workbook. The ESU hint in su_gap no longer hard-codes a date; dates moved to the guide with a Microsoft Learn source. Status icons (ArcStatus) and bars (Instances) added to grids. Portal rendering not verified.
- **Português:** indexof sem distinção de maiúsculas em 11 queries; dica de ESU sem data fixa (datas no guia, com fonte); ícones de status e barras nas grades. Renderização no portal não verificada.

## 2.3.0 — 2026-11-06

- **Core-capacity approximation:** Standard uses 24 cores through SQL Server 2022 and 32 for SQL Server 2025, based on the machine's Standard instances. Unknown editions/core counts are not reported as zero. Capacity is explicitly not a licensing requirement or billing meter.
- Per-host architecture recommendations no longer describe Standard capacity as a PAYG billing cap; VM and physical-host guidance is consistent with the estimate methodology in EN/PT.
- Host inventory/review queries preserve `id` for ARG pagination. Shared harness validates completeness, inherited visibility and multi-select subsets; deployment guides explain reusing the workbook GUID.
- **Português:** aproximação de capacidade Standard por versão; valores desconhecidos preservados; capacidade separada de cobrança/licenciamento também nas recomendações por host; `id` nas grades por host; validador e guias EN/PT atualizados. Fontes oficiais verificadas em 2026-11-06.

## 2.2.3 — 2026-11-03

- **Revision tracking:** new editorial row references the currently published Azure revision `ead30319b3554eca9eed11985b6bcd31`; missing historical IDs are explicitly marked *Not recovered / Não recuperada*, preserving the recorded IDs through 2.1.
- Corrected the before-save workflow (EN/PT), synchronized the deployment template and updated the guides.
- No query changed. GitHub publication does not update the deployed workbook.

## 2.2.2 — 2026-11-02

- **Quick path with direct links** (*How to use* tab, EN/PT): buttons jump to Summary, PAYG review and Validation; steps 4–6 link to the script, README, Microsoft Learn (PAYG transition, auto-deploy) and Cost Management.
- No query changed. Tested: 18/18 queries OK (PT and EN), no failures.

## 2.2.1 — 2026-10-31

- Single, shorter base query; no regex; one bilingual tab bar (EN / PT).
- Core estimate per machine (minimum 4, Standard maximum 24, free editions 0, Linux HADR billed as active).
- Backlog without healthy PAYG hosts; "Would the script convert?" column and conversion risk (LicenseOnly, Server+CAL, pCore).
- New checks: ESU for SQL 2014/2016, connectivity older than 30 days, CSP consent, pCore versus billing plan alignment.
- Priority 🔴🟠🟢, tiles, charts, grids up to 10,000 rows with search.
- References corrected. Read-only: no resource is changed.

### Azure revision tracking (historical, up to 2.5.3)

Version 2.6.0 removed the *Previous published revision* column from the in-workbook history; the procedure below is kept as a record.

The embedded editorial history uses **Previous published revision**: the Azure revision published immediately before a new editorial update. Azure assigns revision IDs automatically on save; they are not editorial version numbers, resource IDs or Git commits.

1. Before publishing, read the current revision from the target workbook's Azure revision history.
2. Add the new editorial row with UTC date/time, version, description and that current revision ID.
3. Keep workbook JSON, deployment template, guides and this changelog synchronized.
4. Save/publish to Azure and verify the new content and revision. Use that new ID for the next update.
5. Publish the matching files to GitHub. A GitHub push alone does not update Azure.

**Not recovered / Não recuperada** identifies older IDs that were not recorded and could not be recovered from the available Azure history. Existing recorded IDs are preserved. The recorded IDs refer to the reference deployment; other deployments have their own resource and revision IDs.

**Português:** antes de publicar, consulte a revisão atual no histórico do workbook no Azure e registre esse ID na nova linha editorial, com data/hora UTC, versão e descrição. Sincronize JSON, template, guias e changelog. Após salvar/publicar no Azure, confira o conteúdo e o novo ID, que será usado na próxima atualização. Publique os arquivos correspondentes no GitHub; o push não atualiza o Azure. IDs históricos não recuperados são identificados explicitamente, sem inventar valores. Os IDs registrados pertencem à implantação de referência.
