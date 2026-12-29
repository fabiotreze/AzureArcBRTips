# Changelog — Azure Arc Connected Machine Agent Versions

## 5.4.12 — 2026-12-29

- Added separate 12-month release views for Connected Machine agent series and installed SQL extension versions, using the [agent release notes and archive](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes) and [SQL extension release notes](https://learn.microsoft.com/sql/sql-server/azure-arc/release-notes#release-notes-by-date) checked on 2026-12-29. Missing dates and boundary months without a documented day are not marked outside the window.
- **Português:** Acrescentadas grades dos últimos 12 meses para as séries do Connected Machine Agent e as versões instaladas da extensão SQL, com datas verificadas no Learn em 2026-12-29. Datas ausentes e meses de corte sem dia registrado não são marcados fora da janela.
- The published version list starts at the oldest valid installed version by default for any selected extension. Choose a different minimum or show all. The catalog source, target calculation and diagnostics are unchanged.
- **Português:** A lista de versões começa pela menor instalada válida para qualquer extensão selecionada. Selecione outro mínimo ou exiba todas. A fonte do catálogo, o cálculo do alvo e o diagnóstico não mudaram.
- The SQL release view shows only documented versions and displays month and year. It shows a message if the list has no releases documented in Learn.
- **Português:** A grade de lançamento SQL mostra somente versões documentadas, com mês e ano. Se o Learn não documenta nenhuma versão da lista, aparece um aviso.

## 5.4.11 — 2026-12-28

- Reads both regional catalog response shapes, honors the selected target, uses the highest in-scope installed version when latest has no catalog, and counts the same servers as the detail grid. Published version distances stay blank without a catalog. The target appears once in the summary above the full-width server grid.
- **Português:** Lê os dois formatos do catálogo regional, respeita o alvo selecionado, usa a maior versão instalada no escopo quando latest não tem catálogo e conta os mesmos servidores da grade. As distâncias em versões publicadas ficam vazias sem catálogo. O alvo aparece uma vez no resumo acima da grade de servidores em largura total.
- The upgrade outlook evaluates the selected target first. The summary resolves the target once and shows it even when no servers match.
- **Português:** A perspectiva de atualização usa primeiro o alvo selecionado. O resumo resolve o alvo uma vez e o mostra mesmo sem servidores no escopo.

## 5.4.10 — 2026-12-27

- Shortened `ext-detail` in both editions by using the edition's labels and reusing the target version input. Catalog and diagnostic rules are unchanged. The 12,000-character target was met offline with sample inputs; portal refresh and larger catalogs were not verified.
- **Português:** reduzida `ext-detail` nas duas edições com rótulos do idioma e reaproveitamento do valor da versão-alvo. As regras de catálogo e diagnóstico não mudaram. A meta de 12.000 caracteres foi atendida offline com entradas de exemplo; atualização no portal e catálogos maiores não foram verificados.

## 5.4.9 — 2026-12-26

- **Reliability (Extensions tab):** removed the redundant `ExtAvailable` parameter — it called the exact same Extension Metadata API `/versions` endpoint as `ExtAvailableJson` purely to feed the same string concatenation, so cutting it to one hidden call reduces the chance of the two racing. Added a caveat next to *Comparison target*: if every row in *Published by Azure* or *Per server vs target* suddenly shows *Not returned*/*Unknown (no versions returned)* right after selecting a target, the catalog fetch did not refresh for that render (not a finding about the environment) — click the same row again to clear back to `latest`, or collapse and reopen the section to force a fresh fetch.
- Reported by a user screenshot showing the catalog columns going empty immediately after selecting a specific version row (not the TOTAL row, which already had its own fallback since 5.4.7); the two grids' own query text has no dependency on the selected target, so the catalog parameters themselves not refreshing in time is the most likely explanation. Not yet reverified live against an Azure subscription against this specific click sequence.
- **Português:** **Confiabilidade (aba Extensões):** removido o parâmetro redundante `ExtAvailable` — ele chamava exatamente a mesma API de metadados de extensão `/versions` que `ExtAvailableJson`, só para alimentar a mesma concatenação de texto; reduzir para uma única chamada oculta diminui a chance de as duas competirem entre si. Adicionado um aviso ao lado de *Alvo da comparação*: se todas as linhas de *Publicadas pelo Azure* ou *Por servidor vs alvo* passarem a mostrar *Não retornada*/*Desconhecida (nenhuma versão retornada)* logo após selecionar um alvo, a busca do catálogo não foi atualizada nessa renderização (não é um achado sobre o ambiente) — clique na mesma linha de novo para voltar a `latest`, ou recolha e reabra a seção para forçar uma nova busca.
- Relatado por uma captura de tela do usuário mostrando as colunas do catálogo esvaziarem logo após selecionar uma linha de versão específica (não a linha TOTAL, que já tinha seu próprio fallback desde a 5.4.7); o texto das duas consultas não depende do alvo selecionado, então o mais provável é que os parâmetros do catálogo não tenham atualizado a tempo. Ainda não reverificado ao vivo numa assinatura Azure com essa sequência exata de cliques.

## 5.4.8 — 2026-12-26

- **Text fix completion (follow-up to 5.4.5).** The 5.4.5 fix for the Portuguese typo "manuaa" → "manual" only corrected 9 of the occurrences; 7 more remained, plus 2 of a related typo "locaa" → "local", all embedded inside query `case()`/`iff()` literals (the Portuguese label shown for a KQL output value) and their matching `seriesLabelSettings`/`thresholdsGrid` formatter values — the formatter's string must match the query's literal exactly for color-coding to work, so both sides had to be fixed in lockstep. The historical CHANGELOG citation of "manuaa" in the in-workbook Version History text (quoting the original 5.4.5 entry) was intentionally left untouched — it is a correct historical record. No query logic changed; verified by diff that the query text is otherwise byte-identical to 5.4.7.
- **Português:** **Conclusão da correção de texto (seguimento da 5.4.5).** A correção da 5.4.5 para o erro de digitação "manuaa" → "manual" só corrigiu 9 das ocorrências; restavam mais 7, além de 2 de um erro relacionado "locaa" → "local", todas embutidas em literais `case()`/`iff()` da consulta (o rótulo em português mostrado para um valor de saída do KQL) e seus `seriesLabelSettings`/`thresholdsGrid` correspondentes — o texto do formatador precisa bater exatamente com o literal da consulta para a codificação por cor funcionar, então os dois lados precisaram ser corrigidos em conjunto. A citação histórica de "manuaa" no texto de Histórico de Versões dentro do workbook (que cita a entrada original da 5.4.5) foi deixada intencionalmente intocada — é um registro histórico correto. Nenhuma lógica de consulta mudou; verificado por diff que o texto da consulta é, fora isso, idêntico byte a byte à 5.4.7.

## 5.4.7 — 2026-12-25

- The [Extension Metadata API](https://learn.microsoft.com/rest/api/hybridcompute/extension-metadata/list?view=rest-hybridcompute-2026-09-01) now uses a visible subscription from the selected extension row. The TOTAL row uses the same filters as the per-version counts; selecting TOTAL falls back to the latest target. Canceled provisioning is retained even when a diagnostic message is present.
- **Português:** a [API de metadados de extensão](https://learn.microsoft.com/rest/api/hybridcompute/extension-metadata/list?view=rest-hybridcompute-2026-09-01) usa uma assinatura visível da linha selecionada. A linha TOTAL usa os mesmos filtros das versões e, se selecionada, usa a versão mais recente como alvo. O provisionamento cancelado mantém esse estado mesmo com uma mensagem de diagnóstico.

- Shared offline QA now rejects ARG `mv-apply`, preserves KQL quoting and workbook parameter order, recomputes dependent filter values, and reports scope truncation. Contract checks keep literal and actual property accesses separate and preserve property casing. No query changed for these QA changes.
- **Português:** a validação offline compartilhada agora rejeita `mv-apply` no ARG, preserva aspas KQL e ordem dos parâmetros, recalcula valores dependentes e informa truncamento do escopo. O validador de contratos distingue literais de acessos reais e respeita maiúsculas/minúsculas. Nenhuma consulta mudou por essas alterações de QA.

- Final offline review: the operational floor is 1.70 for the newer CVE called out in the [agent release notes](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes#version-170---november-2026), not a security verdict. Advisor ratios are scoped by tenant (subscription fallback). Extension drill-down counts distinct catalog entries exactly. Overview and Extensions no longer use a local urgency sort; the Overview explains its empty state, and Configuration Manager inventory is marked preview.
- **Português:** revisão offline final: piso operacional 1.70 para a CVE mais recente destacada nas [notas do agente](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes#version-170---november-2026), sem veredito de segurança. Percentuais do Advisor são por tenant (ou assinatura). O detalhamento de extensões conta entradas distintas do catálogo sem estimativa. Visão geral e Extensões não usam ordenação própria de urgência; a Visão geral explica o estado vazio e o inventário do Configuration Manager está marcado como preview.

- **Usability (Extensions tab):** *Extension versions published by Azure* now includes a "TOTAL (all versions)" row with the exact distinct-machine count across every version of the selected extension (same dedupe-by-machineId-then-count method as 5.4.6), so selecting one version's row shows how many machines that is out of — labeled directly in *Version* (not a long sentence that could truncate), with the OS/status/auto-upgrade filter scope note moved to the tab caption. *Per server vs. target*: the *Target* column now gets a slight info-color highlight (icon + tint on every row) plus a "→" prefix, visually distinct from *InstalledVersion* at a glance (both previously rendered as plain, identically styled version strings with no grid formatter at all).
- Queries verified live against an Azure subscription with Arc machines: 18/18 OK in both editions, including a live check of the 5.4.6 fixes (first live validation of that release; its own PR had offline-only coverage).
- **Português:** **Usabilidade (aba Extensões):** *Versões de extensão publicadas pelo Azure* ganha uma linha "TOTAL (todas as versões)" com a contagem exata de máquinas distintas em todas as versões da extensão selecionada (mesmo método de deduplicar por machineId e depois contar, da 5.4.6), para que marcar uma versão mostre de quantas no total ela representa — rotulada direto na coluna *Version* (não uma frase longa que poderia truncar), com a nota do escopo dos filtros de SO/status/atualização movida para a legenda da aba. *Por servidor vs. alvo*: a coluna *Target* ganha um leve realce de cor (ícone + tom informativo em toda linha) além do prefixo "→", visualmente distinta de *InstalledVersion* (antes as duas apareciam como texto simples, sem nenhuma formatação de grade).
- Consultas verificadas ao vivo em uma assinatura Azure com máquinas Arc: 18/18 OK nas duas edições, incluindo uma checagem ao vivo das correções da 5.4.6 (primeira validação ao vivo dessa versão; o PR dela teve cobertura só offline).

## 5.4.6 — 2026-12-25

- Fixed six bugs found by a full-repo audit: SecurityFloorVersion default raised 1.61 -> 1.65 (agents below are affected by CVE-2026-47632 CVSS 8.8, below 1.63 also CVE-2026-40381); Advisor panels (Advanced summary, cross-check, detail, inventory) now exclude Completed/Postponed/Dismissed recommendations instead of counting them as active; machine counts that used dcount(machineId) (an estimate) now deduplicate by machineId first for an exact count; added the missing Azure Linux (CBL-Mariner) 4.0 row to the supported-OS table; SQL Server extension health text/CHANGELOG no longer claims to follow the complete Microsoft health definition (connectivity and provisioning state are not evaluated); a Canceled extension operation no longer reads as "In progress".
- **Português:** Corrigidos seis bugs encontrados por uma auditoria de todo o repositório: piso padrão de SecurityFloorVersion elevado de 1.61 para 1.65 (agentes abaixo são afetados pela CVE-2026-47632, CVSS 8.8; abaixo de 1.63 também pela CVE-2026-40381); os painéis do Advisor (resumo avançado, verificação cruzada, detalhe, inventário) agora excluem recomendações Completed/Postponed/Dismissed em vez de contá-las como ativas; contagens de máquinas que usavam dcount(machineId) (uma estimativa) agora deduplicam por machineId antes, para uma contagem exata; adicionada a linha que faltava do Azure Linux (CBL-Mariner) 4.0 na tabela de SO suportados; o texto/CHANGELOG da saúde da extensão SQL Server deixa de afirmar que segue a definição completa da Microsoft (conectividade e estado de provisionamento não são avaliados); uma operação de extensão Canceled deixa de aparecer como "Em andamento".

## 5.4.5 — 2026-12-24

- **Fix (full-repo audit):** *Advanced summary* and *Policy compliance* now apply the same Configuration-Manager-inventory-only exclusion filter already used by the other 22 items in this workbook, so a machine that exists only as a Configuration Manager connector stub (no Arc agent version reported, awaiting connection) is no longer counted as an agent or policy finding.
- **Text:** fixed a Portuguese typo ("manuaa" → "manual") in the latest-version and update-paths references (9 occurrences). No query change.
- Queries verified live against an Azure subscription with Arc machines: 18/18 OK in both editions.
- **Português:** **Correção (auditoria completa do repositório):** *Resumo avançado* e *Conformidade de política* passam a aplicar o mesmo filtro de exclusão de máquinas somente-inventário do Configuration Manager já usado pelos outros 22 itens deste workbook, então uma máquina que existe só como stub do conector do Configuration Manager (sem versão do agente Arc informada, aguardando conexão) deixa de ser contada como achado de agente ou de política.
- **Texto:** corrigido erro de digitação em português ("manuaa" → "manual") nas referências de versão mais recente e caminhos de atualização (9 ocorrências). Sem mudança de consulta.
- Consultas verificadas ao vivo em uma assinatura Azure com máquinas Arc: 18/18 OK nas duas edições.

## 5.4.4 — 2026-12-24

- **References:** new standalone annex (`REFERENCES.md` / `REFERENCES.pt-BR.md`), one row per rule the workbook checks, with the Microsoft Learn source and a verbatim supporting excerpt; entries without a single clean supporting sentence say so explicitly instead of paraphrasing. No query change. Checked 2026-12-24.
- **CI:** `Test-WorkbookStandard.Tests.ps1` now requires every CHANGELOG entry (current and historical) to carry Portuguese text, with a documented, closed allowlist (`WorkbookStandard.Allowlist.json`) for entries that predate the bilingual convention; no new entry may be added to that list.
- **Português:** **Referências:** novo anexo independente (`REFERENCES.md` / `REFERENCES.pt-BR.md`), uma linha por regra verificada pelo workbook, com a fonte do Microsoft Learn e um trecho de apoio literal; entradas sem uma frase única de apoio dizem isso explicitamente, em vez de parafrasear. Sem mudança de consulta. Verificado em 2026-12-24.
- **CI:** `Test-WorkbookStandard.Tests.ps1` agora exige que toda entrada do CHANGELOG (atual e histórica) tenha texto em português, com uma lista de exceção documentada e fechada (`WorkbookStandard.Allowlist.json`) para entradas anteriores ao padrão bilíngue; nenhuma entrada nova pode entrar nessa lista.

## 5.4.3 — 2026-12-21

- **Layout:** the *Distribution charts* switch moved from the global filter row into **1-2 Overview** (the only tab it affects; default Off), leaving six global controls. Hidden text, footer and download parameters of the other language were removed from each edition; the visible content, filters, `SelectedTab` navigation, queries and icons are unchanged. Published on 2026-12-21: both editions were deployed from their own public Deploy to Azure buttons and the workbook resources were present; navigation was spot-checked separately in a lab (not exhaustive).
- **Português:** **Layout:** a chave *Gráficos de distribuição* saiu da linha de filtros globais para a **1-2 Visão geral** (a única aba afetada; padrão Off), deixando seis controles globais. Textos, rodapé e parâmetros de download ocultos do outro idioma foram removidos de cada edição; conteúdo visível, filtros, navegação por `SelectedTab`, consultas e ícones não mudaram. Publicada em 2026-12-21: as duas edições foram implantadas com os próprios botões públicos Deploy to Azure e os recursos de workbook estavam presentes; a navegação foi verificada por amostragem, separadamente, em laboratório (não exaustiva).

## 5.4.2 — 2026-12-20

- **Local navigation candidate (not published):** one native tab bar writes directly to hidden `SelectedTab`, the same state that controls the content. Filters, Guidance, queries and icons are unchanged. Portal retest pending for both editions.
- **Português:** **Candidato local de navegação (não publicado):** uma única barra de abas nativa grava diretamente no `SelectedTab` oculto, o mesmo estado que controla o conteúdo. Filtros, Orientações, consultas e ícones não mudaram. Reteste no portal pendente nas duas edições.

## 5.4.1 — 2026-12-20

- **Local retest candidate (not published):** independent deployment in one language with no language switch or cross-edition link, one group of global controls, and one horizontal toolbar with a current-section label in the content. No query or status icon changed. The portal retest is pending.
- **Português:** **Candidato local para reteste (não publicado):** implantação independente em um idioma, sem troca nem link entre edições, com um grupo de controles globais e uma barra horizontal com indicação da seção atual no conteúdo. Nenhuma consulta ou ícone de status foi alterado. Reteste no portal pendente.

## 5.4.0 — 2026-12-20

- **Name:** one name, *Azure Arc Connected Machine Agent Versions*, in the template (`workbookDisplayName`, was “Azure Arc – Agent Version Compliance”), the workbook header, the guides and this changelog.
- **Templates:** one template per language, because the portal *Deploy to Azure* link cannot pass parameter values: `arc-agent-support-azuredeploy.json` (opens in English) and the new `arc-agent-support-pt-br-azuredeploy.json` (opens in Portuguese; only the *Language* default differs). Template parameters gain descriptions; `contentVersion` 5.4.0.0.
- **Language:** navigation, titles, parameter labels and descriptions, empty-grid hints and calculated values follow *Language*. In Portuguese the grids show Portuguese values while filters, icon rules and tests keep the English keys. No “EN / PT” label remains except *Language / Idioma*. Navigation is one button bar per language instead of one bilingual tab bar. Column names stay technical identifiers; states reported by Azure appear as reported.
- **Guidance:** *Show guide* (Yes/No) becomes *Guidance* (Off/On, default Off). Long texts (about, rules, legends, OS tables, Advisor and extension notes, methodology, official sources, history) appear only with On; *Show changelog* was removed.
- **Header and footer:** one-line header (name, read-only queries, scope, permissions: Reader); two-line footer always visible (independence, permissions, disclaimer, guide, history and the AI notice).
- **Icons and colors:** numeric icons 2/3/4 replaced by official icon names. Configured rules (outside the window, below the floor or minimum, not published by Azure, disconnected or expired) are *warning*; *Ahead of reference* is *info*; *critical* only for errors and failures reported by Azure; values outside the list fall to *unknown*; Advisor High/Medium/Low map to critical/warning/info. Rules that never matched now use the values the queries emit (`DesiredVsOfficial`, `ReferenceCheck`, `UpgradeOutlook`, `AdvisorFreshness`). Charts: equal green, different orange, source error red, information blue, unknown grey; `BehindTarget` bar yellow → orange.
- **History in the workbook:** last five versions and a link to this changelog; placeholders and the Azure revision column removed.
- **Wording:** “compliance” → “version comparison” in the download-version descriptions.
- **Navigation:** one button bar per language (toolbar), each writing its own parameter (`SelectedTabEN` / `SelectedTabPT`); `SelectedTab` follows the bar of the selected language (criteria parameter); no tabs-style bar; the same pattern is used in the three Arc workbooks.
- **Tests:** `Test-ArcWorkbookQueries.Tests.ps1` now requires one navigation bar per language (no tabs style) and checks that the Portuguese template equals the workbook except the *Language* default.
- No change to the version comparison, automatic upgrade, floor or extension diagnostic logic; translation runs after filtering and only when *Language* = PT. Portal not verified.

**Português:**

- **Nome:** um só nome, *Azure Arc Connected Machine Agent Versions*, no template (`workbookDisplayName`, era “Azure Arc – Agent Version Compliance”), no cabeçalho do workbook, nos guias e neste changelog.
- **Templates:** um template por idioma, porque o link *Deploy to Azure* do portal não repassa valores de parâmetro: `arc-agent-support-azuredeploy.json` (abre em inglês) e o novo `arc-agent-support-pt-br-azuredeploy.json` (abre em português; só muda o padrão de *Language*). Os parâmetros do template ganham descrição; `contentVersion` 5.4.0.0.
- **Idioma:** navegação, títulos, rótulos e descrições de parâmetros, dicas de grade vazia e valores calculados seguem *Language*. Em português as grades mostram valores em português, enquanto filtros, regras de ícone e testes mantêm as chaves em inglês. Não resta rótulo “EN / PT”, exceto *Language / Idioma*. A navegação passa a ser uma barra de botões por idioma, no lugar da barra de abas bilíngue. Os nomes de coluna continuam técnicos; estados reportados pelo Azure aparecem como reportados.
- **Orientações:** *Mostrar guia* (Yes/No) vira *Orientações* (Off/On, padrão Off). Textos longos (sobre, regras, legendas, tabelas de SO, notas do Advisor e das extensões, metodologia, fontes oficiais, histórico) só aparecem com On; *Exibir histórico* foi removido.
- **Cabeçalho e rodapé:** cabeçalho de uma linha (nome, consultas somente leitura, escopo, permissões: Leitor); rodapé de duas linhas sempre visível (independência, permissões, aviso legal, guia, histórico e aviso de IA).
- **Ícones e cores:** ícones numéricos 2/3/4 trocados pelos nomes oficiais. Regras configuradas (fora da janela, abaixo do piso ou do mínimo, não publicada pelo Azure, desconectado ou expirado) são *warning*; *Acima da referência* é *info*; *critical* só para erros e falhas informados pelo Azure; valores fora da lista caem em *unknown*; Advisor High/Medium/Low viram critical/warning/info. Regras que nunca casavam passam a usar os valores emitidos pelas consultas (`DesiredVsOfficial`, `ReferenceCheck`, `UpgradeOutlook`, `AdvisorFreshness`). Gráficos: igual verde, diferente laranja, erro da fonte vermelho, informação azul, desconhecido cinza; barra `BehindTarget` amarela → laranja.
- **Histórico no workbook:** só as cinco últimas versões e o link para este changelog; placeholders e a coluna de revisão do Azure removidos.
- **Texto:** “compliance” → “comparação de versões” nas descrições da versão de download.
- **Navegação:** uma barra de botões por idioma (toolbar), cada uma gravando o próprio parâmetro (`SelectedTabEN` / `SelectedTabPT`); `SelectedTab` segue a barra do idioma escolhido (parâmetro de critério); sem barra no estilo abas; o mesmo padrão vale nos três workbooks Arc.
- **Testes:** `Test-ArcWorkbookQueries.Tests.ps1` passa a exigir uma barra de navegação por idioma (sem estilo de abas) e confere que o template em português é igual ao workbook, exceto o padrão de *Language*.
- Sem mudança na lógica de comparação de versões, upgrade automático, piso ou diagnóstico de extensões; a tradução ocorre depois dos filtros e só quando *Language* = PT. Portal não verificado.

## 5.3.5 — 2026-12-20

- **Preview label:** the automatic-upgrade REST call in *Official sources* is marked as using a preview api-version (`2024-05-20-preview`, the version documented on Microsoft Learn; checked on 2026-12-20). The guides gain a *Preview features* table. No query or analysis rule change. Portal not verified.
- **Português:** **Rótulo de preview:** a chamada REST de upgrade automático em *Fontes oficiais* passa a indicar que usa uma api-version preview (`2024-05-20-preview`, a versão documentada no Microsoft Learn; verificado em 2026-12-20). Os guias ganham a tabela *Recursos em preview*. Sem mudanças nas consultas ou nas regras de análise. Portal não verificado.

## 5.3.4 — 2026-12-19

- **Extensions:** clickable rows are marked with ▸ in both selectable grids (installed extensions and *Published by Azure*); captions say what a click does; a banner shows the selected extension and the comparison target in use, and how to clear them; the side-by-side grid titles follow the selected language. No query or analysis rule change. Portal not verified.
- **Português:** **Extensões:** linhas clicáveis marcadas com ▸ nas duas grades com seleção (extensões instaladas e *Publicadas pelo Azure*); as legendas dizem o que o clique faz; um aviso mostra a extensão selecionada e o alvo de comparação em uso, e como limpar; os títulos das grades lado a lado seguem o idioma escolhido. Sem mudanças nas consultas ou nas regras de análise. Portal não verificado.

## 5.3.3 — 2026-12-19

- Standardizes the bilingual notice about AI assistance, human review and data protection. No query or analysis rule change.
- **Português:** Padroniza o aviso bilíngue sobre apoio de IA, revisão humana e proteção de dados. Sem mudanças nas consultas ou nas regras de análise.

## 5.3.2 — 2026-12-19

- **Configuration Manager:** inventory-only devices remain in Inventory but are excluded from agent evaluation and upgrade metrics. Overview counts only explicit disconnected or expired statuses as such.
- **Português:** **Configuration Manager:** dispositivos de somente inventário continuam no Inventário e ficam fora da avaliação de agente e das métricas de upgrade. A visão geral considera desconectados ou expirados apenas os estados explícitos.

## 5.3.1 — 2026-12-19

- **Diagnostics:** the extension summary and per-server details share one classification. Inventory reports the Azure Resource Graph source separately from the connection status. Removed unused query fields without changing the configured comparison or upgrade rules.
- **Português:** **Diagnósticos:** o resumo e o detalhe por servidor usam a mesma classificação. O Inventário informa a fonte Azure Resource Graph separadamente do status de conexão. Campos de consulta sem uso foram removidos sem alterar as regras configuradas de comparação ou upgrade.

## 5.3.0 — 2026-11-13

- **Performance:** the extension per-server grid (`ext-detail`) now computes catalog statistics once per distinct installed version instead of once per machine, and shows up to 1000 most urgent rows. Output was identical to the previous query in 15 scenarios on a small test tenant; timing on very large fleets was not measured.
- **Português:** **Desempenho:** a grade por servidor das extensões (`ext-detail`) calcula as estatísticas do catálogo uma vez por versão instalada distinta, e não por máquina, e mostra até 1000 linhas mais urgentes. A saída foi idêntica à da query anterior em 15 cenários num tenant de teste pequeno; o tempo em frotas muito grandes não foi medido.

## 5.2.1 — 2026-11-13

- **Text:** Portuguese accents restored in labels, descriptions and editorial history (for example *Versão exata*, *Referência*). No query or logic change.
- **Português:** **Texto:** acentuação do português restaurada em rótulos, descrições e histórico editorial (por exemplo *Versão exata*, *Referência*). Sem mudança de query ou lógica.

## 5.2.0 — 2026-11-13

- **Extension issues:** health of the SQL Server extension (`WindowsAgent.SqlServer`, `LinuxAgent.SqlServer`) applies the status-message criteria of the Microsoft health query ([Learn](https://learn.microsoft.com/en-us/sql/sql-server/azure-arc/troubleshoot-extension), verified 2026-11-13): with provisioning `Succeeded`, no `SQL Server Extension Agent: Healthy`, no `uploadStatus : OK`, or `timestampUTC` outside the last 3 days or absent is a Health warning. This is not the complete Microsoft definition: machine connectivity is not evaluated and provisioning state is not a health criterion (`Failed` is reported as *Failure*), so a disconnected server with a recent healthy message can be *Not assessed* and not listed in *Extension issues*. A plugin failure under `Healthy` is not part of that definition and is shown separately as *Diagnostic review*. Portal not verified.
- **Português:** **Problemas de extensão:** a saúde da extensão SQL Server (`WindowsAgent.SqlServer`, `LinuxAgent.SqlServer`) aplica os critérios de mensagem de status da consulta de saúde da Microsoft ([Learn](https://learn.microsoft.com/en-us/sql/sql-server/azure-arc/troubleshoot-extension), verificado em 2026-11-13): com provisionamento `Succeeded`, sem `SQL Server Extension Agent: Healthy`, sem `uploadStatus : OK`, ou `timestampUTC` fora dos últimos 3 dias ou ausente é Health warning. Não é a definição completa da Microsoft: a conectividade da máquina não é avaliada e o estado de provisionamento não é critério de saúde (`Failed` aparece como *Falha*), então um servidor desconectado com mensagem saudável recente pode ficar *Não avaliado* e não aparecer em *Problemas de extensão*. Falha de plugin sob `Healthy` não faz parte dessa definição e aparece separada como *Diagnostic review*. Portal não verificado.

## 5.1.5 — 2026-11-13

- **Extension issues:** new column *Last reported by extension (UTC)* with the newest timestamp the extension wrote in its own status message (SQL agent `timestampUTC`, Defender for SQL `TimestampUTC`). Other extensions do not expose a date in Azure Resource Graph and show *Not reported by extension*. It is when the extension last reported, not when the problem started. Portal not verified.
- **Português:** **Problemas de extensão:** nova coluna *Last reported by extension (UTC)* com o timestamp mais recente que a própria extensão grava na mensagem de status (`timestampUTC` do agente SQL, `TimestampUTC` do Defender for SQL). As demais extensões não expõem data no Azure Resource Graph e mostram *Not reported by extension*. É quando a extensão reportou pela última vez, não quando o problema começou. Portal não verificado.

## 5.1.4 — 2026-11-13

- **Extension issues:** *Issue* for `InstancesStatus` lists only the instances with a problem as `instance: status - errors` instead of the first Status and Errors found. Portal not verified.
- **Português:** **Problemas de extensão:** *Issue* de `InstancesStatus` lista só as instâncias com problema como `instância: status - erros` em vez do primeiro Status e Errors encontrados. Portal não verificado.

## 5.1.3 — 2026-11-13

- **Extension issues:** a SQL Server extension message that reports `Healthy` but also contains a plugin entry with status failed, a timeout or an exception is a Health warning (v5.1.1 would have hidden it as Not assessed); *Issue* shows the plugin detail. Portal not verified.
- **Português:** **Problemas de extensão:** mensagem da extensão SQL Server que diz `Healthy` mas traz plugin com status failed, timeout ou exceção é Health warning (a v5.1.1 a esconderia como Not assessed); *Issue* mostra o detalhe do plugin. Portal não verificado.

## 5.1.2 — 2026-11-13

- **Tabs:** back to the single bilingual tab bar of v5.1.0; the two language-specific bars of v5.1.1 did not navigate when clicked in the portal. New offline invariant: exactly one always-visible tab bar. Extension issue rules of v5.1.1 kept. Portal clicks not yet confirmed.
- **Português:** **Abas:** volta a barra única bilíngue da v5.1.0; as duas barras por idioma da v5.1.1 não navegavam ao clicar no portal. Nova invariante offline: exatamente uma barra de abas sempre visível. Regras de problemas de extensão da v5.1.1 mantidas. Cliques no portal ainda não confirmados.

## 5.1.1 — 2026-11-13

- **Extension issues:** classification follows the status text actually reported (`healthIssues`, `SystemErrors`, `InstancesStatus`, `SQL Server Extension Agent` status token, explicit success messages, `onboardingPackageOperationResultCode`); *Issue* shows the cause without timestamps, GUIDs or numbers so servers group (57 rows became 7 on a 612-machine scope). Rules are derived from observed messages, not a Microsoft catalog. **Tabs:** the tab bar shows only the selected language (two link items, conditional visibility). Portal not verified.
- **Português:** **Problemas de extensão:** a classificação segue o texto de status realmente reportado; *Issue* mostra a causa sem horários, GUIDs ou números, agrupando servidores (57 linhas viraram 7 em 612 máquinas). Regras derivadas de mensagens observadas, não de catálogo da Microsoft. **Abas:** a barra mostra só o idioma selecionado. Portal não verificado.

## 5.1.0 — 2026-11-12

- **Performance:** the self-join by `osType` that computed the fleet maximum, desired/last-attempt maximum and the catalog list is replaced by one hidden parameter (`FleetRef`) read once; 16 queries and the *Latest summary* parameter no longer join. Same columns and rules, no new source. v5.0.0 baseline on 13,860 machines: 1.0-1.4 s per join-based query (`inventory` 2.6 s); v5.1.0 timing at that scale not yet measured. Equivalent rows on a 612-machine scope (only the order of concatenated Advisor text differs). Portal not verified.
- **Português:** **Desempenho:** o self-join por `osType` foi trocado por um parâmetro oculto (`FleetRef`) lido uma vez; 16 queries e o parâmetro *Latest summary* deixam de fazer join. Mesmas colunas e regras. Linha de base da v5.0.0 em 13.860 máquinas: 1,0 a 1,4 s por query com join (`inventory` 2,6 s); tempo da v5.1.0 nessa escala ainda não medido. Linhas equivalentes em 612 máquinas (só a ordem do texto de Advisor difere). Portal não verificado.

## 5.0.0 — 2026-11-12

- **Evidence, not inferred support / Evidências, não suporte inferido:** replace release-distance Supported/Out of support with operational version comparison, distinguishing at/ahead of reference; retain internal filter names. Inventory separates OS name, SKU, version and reported architecture and adds dated summaries of both official OS tables, architecture-specific final-agent exceptions and the distinct final-release servicing policy; no automatic OS-support classifier. Correct minimum-version/unknown-enablement handling and aggregated upgrade blockers without rollout guarantees. Extension version counts honor machine filters; retain exact version strings; missing versions/catalogs remain uncertain. Recognize reported functional errors even with Succeeded and JSON followed by text; preserve unparsed diagnostics for review. Correct Advisor freshness/count labels, Policy empty state, time-in-state wording, source links and unofficial notice. Add anonymous live KQL regression fixtures and contract alias coverage. / Comparação operacional separada de suporte, evidências e tabelas de SO, requisitos parciais de upgrade, filtros e diagnósticos funcionais de extensões, Advisor e Policy corrigidos. Suporte ambíguo ou prazo não declarado exige validação com suporte Microsoft. Portal not verified / Portal não verificado.

## 4.9.0 — 2026-11-10

- **Overview – Needs action:** *Needs action* and the *Servers that need action* list no longer count servers that only have automatic upgrade disabled while eligible (312 of 328 in the lab fleet); they get an *Eligible, not enabled* recommendation tile. Disconnected/expired, below security floor, out of support, failing/lagging upgrade and manual-upgrade-needed servers still count. The *Extension issues* grid shows up to 1000 rows (was 200). Defaults re-checked on 2026-11-10: auto-upgrade minimum 1.67 (Learn), floor 1.61 (CVE-2026-26117 record), support window per the one-year policy in the release notes. Not verified in the portal. *Precisam de ação* e a lista deixam de contar servidores que só têm upgrade automático desativado mas elegíveis; eles ganham o bloco de recomendação *Elegível, não ativado*. Padrões reverificados em 2026-11-10. Renderização no portal não verificada.

## 4.8.0 — 2026-11-10

- **Latest reference:** *Latest override* no longer ships a hard-coded version (empty by default); the catalog API can lag a new release by days (verified 2026-11-10: 1.70 in release notes and download host, API still 1.69). The download selector pre-selects the API-confirmed version, so a newer override does not return 404. The *Published by Azure* grid on Extensions now lists every version returned by the API (it was capped at 25 rows). Banner text no longer cites a fixed version. Not verified in the portal. *Override* sem versão fixa por padrão; O seletor de download pré-seleciona a versão confirmada pela API; a grade *Publicadas pelo Azure* (Extensões) lista todas as versões retornadas pela API (antes limitada a 25 linhas); texto do banner genérico. Renderização no portal não verificada.

## 4.7.1 — 2026-11-06

- **Extension catalog / Catálogo de extensões:** GETARRAY transformers read the merged root array rather than the REST value envelope; the harness now mirrors this shape for one or multiple pages, with regressions for incorrect envelope paths. Missing catalogs keep upgrade outlook unknown; enabled auto-upgrade no longer promises rollout. JSONPath do catálogo corrigido; validador alinhado ao array do portal; catálogo ausente preserva incerteza e upgrade habilitado não garante atualização.

## 4.7.0 — 2026-11-06

- **Exact references and regional comparisons / Referências exatas e comparações regionais:** unstable paged agent lists replaced by exact latest/version lookups, with optional download-only overrides. Extension rows/drill-down retain region and extension catalogs use GETARRAY. Shared harness uses ARG REST metadata, fails incomplete results, preserves ancestor visibility, honors selected dropdown defaults, supports exhaustive non-empty multi-select subsets and all offered extension targets, and records identical-query cache hits. Referências exatas, downloads opcionais, comparações por região e validação de completude, subconjuntos e versões-alvo.

## 4.6.9 — 2026-11-03

- **Revision tracking:** new editorial row references the currently published Azure revision `8fcdca84b78947658b3772b694036d0d`; missing historical IDs are explicitly marked *Not recovered / Não recuperada*. Corrected the before-save workflow (EN/PT), synchronized the deployment template and updated the guides. No query changed; GitHub publication does not update the deployed workbook.

## 4.6.8 — 2026-11-02

- **Row limits:** the *extension servers*, *auto-upgrade attempts*, *extensions*, *policy* and *Advisor summary* tables now show up to 1000 rows (portal default is 250), so large fleets are not cut silently. No query changed.

## 4.6.7 — 2026-11-02

- **Latest override has priority over every other source** (it is not a maximum): when filled, it is the reference version even if the catalog API or the Azure auto-upgrade target report a higher one. Banner, parameter description and methodology text corrected; update or clear the field after each release. No query changed.

## 4.6.6 — 2026-11-02

- **Override banner highlighted:** warning-style box with heading, effect and how to clear it (EN/PT). No query changed.

## 4.6.5 — 2026-11-02

- **Manual latest reference:** *Latest override* now defaults to 1.69 (agent release notes) because the catalog API (`osType/agentVersions/latest`) returned 1.68 in every registered api-version (verified on 2026-11-02); bilingual banner while the override is set. No query changed.

## 4.6.4 — 2026-11-02

- **Text aligned with Microsoft Learn and CVE records:** auto-upgrade tolerance is described as a heuristic (batch rollout, retries) instead of a documented one-version guarantee; auto-upgrade requirements stated (agent 1.67+, PowerShell RemoteSigned, Linux cron, public cloud) in section 5, legend and methodology, with a preview note; security floor 1.61 basis documented (CVE-2026-26117 < 1.61, CVE-2025-49692 < 1.49), Windows-advisory scope and newer fixes noted; *Latest* may lag the newest release (use *Latest override*); Azure CLI row marked unverified in Learn. No query changed.

## 4.6.3 — 2026-11-02

- **Overview, action first:** banner when servers are disconnected / expired (their version and upgrade status are last reported values); two compact KPI blocks (*Fleet status*; *Version & upgrade*); new *Servers that need action* list with the reason and a clickable server; distribution charts are optional (*Show distribution charts*, default No).
- **Terminology:** *Disconnected / expired* instead of *Offline* (Azure agent status, with definitions in the guide and in Official sources); derived columns are labelled *(estimate)* / *(configured)*.
- **Policy:** lists only agent / automatic-upgrade policies (built-in *Configure Azure Arc-enabled Servers to enable automatic upgrades*, f9dfba6f-7430-4214-a666-342b3d3d0d62); explicit message when none is assigned.
- **Advisor:** each recommendation links to its list of impacted resources in Azure Advisor; server names are links.
- **Extensions:** versions shown exactly as published by Azure; comparison hint fixed; any version format is read (2-part versions such as 4.11 were being dropped); *Extension issues* lists every affected server, not 5 examples (column renamed so the *Servers* bar formatter no longer swallows it; same fix for *LastAttempt* columns in the upgrade tables).
- **Agent catalog:** the list API is non-deterministic (random first page, repeated pages, `$top` ignored) – 4 calls are merged, the false *API behind target* alert is gone, downloads come from *Agent Version – Get* by exact version, with the latest target pre-selected.
- **Usability:** one table height (about 10 visible rows); inventory and upgrade detail show up to 1000 rows (portal default is 250); empty-state message on every table; *Official sources* only with *Show guide* (adds the policy definition and the local auto-upgrade block command).
- **Validation:** end-to-end tests on a 328-server fleet (26 filter / rule scenarios, every extension drill-down, catalog stability). Read-only: no Azure resource was modified.

## 4.6.0 — 2026-11-02

- Performance and accuracy review: KPI tiles consolidated from 12 identical Resource Graph queries to 2; sections moved to tabs so only the selected section queries Resource Graph (lower risk of HTTP 429 throttling); extension parameters evaluate only in the Extensions tab; **Min version for auto-upgrade corrected from 1.57 to 1.67** (current Microsoft Learn prerequisite).

## 4.5.1 — 2026-10-29

- Prioritize failed attempts and disconnected servers before *On track* (validated against seven offline Arc machines). Clarify that support is a release-count estimate and the configurable 1.61 floor is not a security certification; add regression checks.

## 4.5.0 — 2026-10-25

- **Security floor** (parameter, default 1.61 – known agent elevation-of-privilege CVEs, aligned with *Arc Posture Review*): new KPI tile, *SecurityFloor* column in inventory and auto-upgrade detail (below-floor servers listed first), upgrade-path action *Upgrade now (below security floor)*; reference line, legend and methodology updated.

## 4.4.0 — 2026-10-25

- **Logic fixes from end-to-end review**: OS / Connection status / Auto upgrade filters now applied to Advisor, Policy and Extensions (were ignored); Advisor totals respect filters; Advisor freshness column (status changed after recommendation).
- Policy: Exempt/Unknown no longer counted as compliant (new *OtherMachines*).
- Extension issues: multi-line messages parsed, boilerplate removed, run/scope IDs normalised so identical causes group together.
- Latest: fallback to the auto-upgrade target of the other OS when an OS has none (avoids relying on the unstable catalog API); unknown agent version no longer shown as *Lagging*.

## 4.3.0 — 2026-10-25

- **Extension issues (generic, any extension)**: IssueCategory (Failure / Health warning / In progress / OK) and Issue (root-cause phrase + exit code, or health issues reported by the extension) parsed from the extension status – no extension names or error catalog in the workbook.
- New table *Extension issues – all extensions, grouped by cause*; per-server comparison sorted failures first.

## 4.2.0 — 2026-10-25

- **Fix**: per-server extension comparison blocked after switching extension (stale multi-select parameter) – version list now also read as a single value and the parameter is optional.
- *Published by Azure* list built in Resource Graph: numeric version sort (1.0.16.6 above 1.0.9.2), machines per version, installed versions no longer offered.

## 4.1.0 — 2026-10-25

- Extensions: clicking a published version sets it as **comparison target** for the per-server table (Target / BehindTarget / At or above target / Below target); click again to return to latest. Compact height for the extensions grid.

## 4.0.0 — 2026-10-25

- **Section order** follows the analysis flow: Overview → Distribution → Advisor (blockers) → Inventory → Automatic upgrade → Manual upgrade paths & downloads → Policy → Extensions → Methodology & sources; sections numbered; intro aligned.

## 3.9.0 — 2026-10-25

- Layout: small tables use compact height (no blank area under *Latest reference*); reference line split into short bullets; legend split into two side-by-side compact tables.

## 3.8.0 — 2026-10-25

- Fix: translated titles failed under Resource Graph throttling – titles are now bilingual caption blocks (no extra queries).
- Legend rendered as plain markdown (HTML details/summary not supported).

## 3.7.0 — 2026-10-25

- **Self-explanatory & bilingual (EN/PT)**: Language selector; always-visible intro (what it answers / how to use) and *reference in use* line with disclaimer; legend with meaning and action per status; one-line purpose per section; translated titles, KPI tiles and footer.
- Column names harmonised (Latest, LatestPublished, VersionFreshness); catalog-match column removed from inventory; changelog moved to Edit mode.

## 3.6.0 — 2026-10-25

- Layout: *Latest reference per OS* (40%, 6 columns) and *Installed versions → latest* (60%, 7 columns) side by side under one header; catalog download tables appear only when the API has versions ≥ the oldest agent in the fleet.

## 3.5.0 — 2026-10-25

- **Extensions compliance (dynamic)**: fleet view per publisher/type (auto-upgrade coverage, versions in use, failures) with click-through to the versions Azure publishes (Extension Metadata V2 API) and a per-server comparison (Latest / Behind / No longer offered, auto-upgrade outlook).

## 3.4.0 — 2026-10-25

- Compact *Upgrade paths & download options*: one row per installed version (replaces the per-catalog-entry table); catalog downloads filtered from the oldest fleet version upwards and hidden for OSes with no machines.
- Settings parameters shown only in Edit mode (cleaner header).

## 3.3.0 — 2026-10-25

- Layout: KPI tiles split into two rows (5 × 20% version compliance, 6 × 16.66% connectivity/auto-upgrade), full-width tiles with per-metric colours; charts set to medium size.

## 3.2.0 — 2026-10-25

- Removed curly-brace placeholders from text blocks (were parsed as parameters → UNTRUSTED_PARAM / external-link prompt).
- LastAttemptStatus normalised (success → Success) so icons apply.
- Titles aligned with the latest-reference model; note on catalog API variability.

## 3.1.0 — 2026-10-25

- **Fix**: ParserFailure in *Official latest vs fleet*.
- **Latest model**: catalog API proved paged/incomplete (did not return 1.68) – latest now = max(Azure auto-upgrade target, catalog API, optional fleet max, optional override) with *LatestSource* column.
- Versions behind = sequential minor distance; per-machine catalog join simplified (no row explosion).
- Policy: per-machine de-duplication, initiative reference ID as readable name.

## 3.0.0 — 2026-10-25

- **Official source of truth**: latest/catalog read from ARM the agent catalog API per OS (Windows/Linux) instead of the fleet maximum.
- Versions behind = count of newer official releases; catalog match column (listed / older / newer / gap) and catalog sanity check.
- Auto-upgrade: eligibility (min version parameter), health (On track / Lagging / Failing / Blocked), desired vs official latest, last attempt details.
- New sections: Azure Advisor (Arc recommendations, cross-check with version status), Azure Policy compliance, VM extensions, data freshness.
- Dynamic OS and connection-status filters; all thresholds exposed as parameters; KPI tiles consolidated in one query.
- Fix: notes/changelog were permanently hidden (referenced non-existent parameters).

## 2.1.0 — 2026-08-25

- Fleet-based latest detection (superseded).

### Azure revision tracking (historical, until 5.3.5)

From 5.4.0 the in-workbook history shows only the last five versions and no Azure revision column.


The embedded editorial history uses **Previous published revision**: the Azure revision published immediately before a new editorial update. Azure assigns revision IDs automatically on save; they are not editorial version numbers, resource IDs or Git commits.

1. Before publishing, read the current revision from the target workbook's Azure revision history.
2. Add the new editorial row with UTC date/time, version, description and that current revision ID.
3. Keep workbook JSON, deployment template, guides and this changelog synchronized.
4. Save/publish to Azure and verify the new content and revision. Use that new ID for the next update.
5. Publish the matching files to GitHub. A GitHub push alone does not update Azure.

**Not recovered / Não recuperada** identifies older IDs that were not recorded and could not be recovered from the available Azure history. Existing recorded IDs are preserved. The recorded IDs refer to the reference deployment; other deployments have their own resource and revision IDs.

**Português:** antes de publicar, consulte a revisão atual no histórico do workbook no Azure e registre esse ID na nova linha editorial, com data/hora UTC, versão e descrição. Sincronize JSON, template, guias e changelog. Após salvar/publicar no Azure, confira o conteúdo e o novo ID, que será usado na próxima atualização. Publique os arquivos correspondentes no GitHub; o push não atualiza o Azure. IDs históricos não recuperados são identificados explicitamente, sem inventar valores. Os IDs registrados pertencem à implantação de referência.
