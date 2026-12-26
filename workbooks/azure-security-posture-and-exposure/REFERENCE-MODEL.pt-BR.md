# Modelo de referência e fontes — Azure Security Posture and Exposure

Versão completa do conteúdo de Overview → Referências, movido para fora do workbook na 1.0.16 para que o painel dentro do workbook fique curto. Nada abaixo é conteúdo novo: toda frase e link já existiam na subseção de Referências do workbook antes desta mudança. A única adição é a linha do Well-Architected Framework no modelo de referência.

## O que mostra

**O que mostra** · Fontes oficiais e caminhos de consulta para conferir resultados na origem.
**Onde confirmar** · Compare a mesma chave e janela na fonte indicada.
**Limite** · Duas telas da mesma fonte não são evidência independente.

**Links e caminhos de consulta, não integrações.** Os domínios abaixo organizam as referências por finalidade. A lista não comprova ingestão, licença, permissão, cobertura ou origem de um resultado deste painel. Confira o mesmo recorte na fonte autoritativa, sem mudar configurações.

## Modelo de referência (Microsoft)

Quatro referências, cada uma com um papel. O workbook as usa para **explicar** um sinal; não mede maturidade, não emite laudo e não substitui a fonte.

**O que é medido:** das quatro referências, só o MCSB tem dado por trás (estados de controle que as consultas leem do Defender for Cloud). ALZ, Zero Trust e o Well-Architected Framework ajudam a organizar e explicar a leitura (onde e quem; o quê; como avaliar o design), mas nenhuma consulta os mede diretamente.

| Referência Microsoft | Papel no workbook | Como aplicar aqui | O que o workbook não verifica |
|---|---|---|---|
| [CAF / Zonas de destino do Azure (ALZ)](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/landing-zone/design-areas) | **Onde** o controle se aplica e **quem** opera | Separe a **zona de destino da plataforma** (base central, p. ex. conectividade, identidade, gerenciamento) das **zonas de destino de carga de trabalho**. Áreas de design: Cobrança do Azure e locatário do Microsoft Entra · Gerenciamento de identidade e acesso · Organização de recursos · Topologia de rede e conectividade · Segurança · Gerenciamento · Governança · Automação de plataforma e DevOps. | Quem opera de fato: o workbook não lê o modelo operacional nem a matriz RACI. |
| [Zero Trust / Security Adoption Framework (SAF)](https://learn.microsoft.com/security/zero-trust/implement-overview) | **O que** proteger e **por quê** | Pilares de tecnologia: Identidade, Pontos de extremidade, Aplicativos, Dados, Infraestrutura, Rede e IA; a tabela da ALZ também usa o pilar Visibilidade, automação e orquestração. **DevSecOps** e **SecOps** são disciplinas do SAF, usadas aqui só como navegação; não são pilares de tecnologia. | Maturidade, licenças e controles fora do Azure (dispositivos de usuário; Microsoft 365 além do acesso a arquivos). |
| [Microsoft cloud security benchmark (MCSB)](https://learn.microsoft.com/security/benchmark/azure/overview-mcsb-v1) | **Qual** controle é verificado | Associe um sinal a uma família ou controle (famílias do MCSB v1: NS, IM, PA, DP, AM, LT, IR, PV, ES, BR, DS, GS) **só** quando a correspondência é direta e diga o que o sinal não cobre. O MCSB v2, ainda em preview (verificado em 2026-12-24), acrescenta AI (segurança de inteligência artificial) e não tem a família GS. O estado por controle vem do Defender for Cloud (Governança → Recomendações e benchmark (Defender)). | Pontuação de conformidade: leitura parcial, amostra ou ausência de linhas não vira nota. |
| [Well-Architected Framework — pilar de Segurança (SE:01–SE:12)](https://learn.microsoft.com/azure/well-architected/security/) | **Como** avaliar o design contra pontos de verificação reconhecidos, e em que ordem lê-los (fundação antes dos controles avançados) | As caixas de resumo da Visão geral seguem a ordem dos pontos de verificação SE do WAF (SE:01 linha de base → SE:05 identidade → SE:06 rede → SE:08 hardening → SE:09 segredos → SE:10 monitoramento), não uma ordem arbitrária de abas. O [checklist do WAF Security](https://learn.microsoft.com/azure/well-architected/security/checklist) afirma explicitamente estar alinhado ao modelo Zero Trust. SE:02 (ciclo de desenvolvimento seguro) e SE:11 (testes de segurança) ficam fora de escopo: são práticas do processo de desenvolvimento da carga de trabalho, não algo que uma revisão de postura somente leitura observa. | Uma avaliação de maturidade: o workbook não pontua níveis de maturidade do WAF — veja o [modelo de maturidade](https://learn.microsoft.com/azure/well-architected/security/maturity-model) para isso. |

**ALZ × Zero Trust.** A Microsoft relaciona os pilares às áreas de design em [Incorporar práticas de Zero Trust na zona de destino](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/landing-zone/design-area/security-zero-trust): a área **Segurança** abrange todos os pilares, e muitos objetivos de Zero Trust ficam **fora da zona de destino** (por carga de trabalho ou fora do Azure).

| Aba | ALZ (onde · quem) | Zero Trust (o que) | MCSB (só se direto) | WAF Security (SE:xx, só se direto) |
|---|---|---|---|---|
| Governança | Governança · Organização de recursos · Cobrança e locatário | Visibilidade, automação e orquestração | GS · AM · PV ¹ | SE:01 (linha de base), SE:03 (classificação, parcial) |
| Telemetria | Gerenciamento · Governança | Visibilidade, automação e orquestração | LT | SE:10 (monitoramento) |
| Identidade | Gerenciamento de identidade e acesso | Identidade | IM · PA | SE:05 (identidade e acesso) |
| Rede | Topologia de rede e conectividade | Rede | NS | SE:04 (segmentação), SE:06 (rede) |
| Dados e segredos | Segurança (carga de trabalho) | Dados | DP | SE:07 (criptografia), SE:09 (segredos) |
| Cargas de trabalho | Gerenciamento · Segurança | Infraestrutura | PV · ES · BR | SE:08 (hardening) |
| IA | Segurança (carga de trabalho) | IA (pilar do SAF; fora da tabela da ALZ) · Dados | AI (se avaliado) · DP · NS · IM | SE:08 (hardening, cargas de IA) |
| DevSecOps (disciplina SAF) | Automação de plataforma e DevOps | Visibilidade, automação e orquestração | DS | SE:02 (fora de escopo aqui, só navegação) |
| SecOps (disciplina SAF) | Gerenciamento · Segurança | Visibilidade, automação e orquestração | IR · LT | SE:10 (monitoramento), SE:12 (resposta a incidentes, só navegação) |
| Plano | conforme a aba de origem | conforme a aba de origem | sinal nativo de cada fonte | — |

¹ Governança → Recomendações e benchmark (Defender) vai além desta linha: lista todas as famílias do MCSB avaliadas pelo Defender for Cloud, não só GS, AM e PV (LT e IR incluídas), além das recomendações abertas por tática MITRE ATT&CK, das recomendações do Advisor e de quem recebe os alertas do Defender (MCSB IR-2).

Aba ↔ área e as colunas MCSB/WAF são uma leitura deste workbook, não um mapeamento da Microsoft; cada pilar Zero Trust é um que a tabela da Microsoft atribui a uma das áreas listadas.

**Responsabilidade compartilhada:** a [matriz de responsabilidades](https://learn.microsoft.com/azure/security/fundamentals/shared-responsibility) divide controles entre a Microsoft e o cliente por modelo de serviço; não atribui responsáveis operacionais.

**Notas de portabilidade:** constantes Microsoft (funções, políticas e iniciativas por ID, APIs e enums) e nomes de tabelas ficam separados dos valores preenchidos em tempo de execução. Importação, desempenho e resultados dependem de verificação no portal, sem salvar. Projeto independente, sem afiliação ou endosso da Microsoft.

## Ideal × fonte no Microsoft Learn

Uma linha por texto "(ideal: …)" dos cabeçalhos de coluna; fontes verificadas em 2026-12-20. A frase sobre o ideal está no aviso do topo da Visão geral.

[Tabela completa e fontes (candidato local 1.0.8)](https://github.com/fabiotreze/AzureArcBRTips/blob/main/workbooks/azure-security-posture-and-exposure/REFERENCIAS-v1.0.8.pt-BR.md#ideal-fontes)

## Microsoft Defender for Cloud · postura, cobertura e exposição

Confirme recomendações, cobertura e caminhos de ataque na fonte.

| Domínio | Caminho no Azure | O que verificar na fonte |
|---|---|---|
| Recomendações | Defender for Cloud › [Recommendations](https://learn.microsoft.com/azure/defender-for-cloud/review-security-recommendations) | Avaliações, recursos afetados, severidade e exceções. O Plano mostra a severidade nativa como a fonte a retorna. |
| Cobertura | Defender for Cloud › Workbooks › [Coverage](https://learn.microsoft.com/azure/defender-for-cloud/custom-dashboards-azure-workbooks) | Plano, extensões e escopo. Plano ativo não prova sensor saudável nem ingestão. Consulte [Defender CSPM](https://learn.microsoft.com/azure/defender-for-cloud/concept-cloud-security-posture-management) e a [visão geral do produto](https://learn.microsoft.com/azure/defender-for-cloud/defender-for-cloud-introduction). |
| Vulnerabilidades | Defender for Cloud › Workbooks › Vulnerability Assessment Findings | Achados nativos de máquinas, contêineres e SQL. Compare por ID do recurso ou digest e ID do achado; CVE sozinho não identifica o item. Sem avaliação recente não significa sem vulnerabilidades. |
| Exposição | Defender for Cloud › [Attack path analysis](https://learn.microsoft.com/azure/defender-for-cloud/how-to-manage-attack-path) | Caminhos nativos do Defender CSPM, no escopo autorizado. Este painel não gera, renderiza nem recalcula o grafo. |
| Histórico de exposição | Defender for Cloud › Workbooks › [Attack Path Over Time](https://techcommunity.microsoft.com/blog/microsoftdefendercloudblog/operationalizing-attack-path-insights/4121643), quando disponível | Requer [Continuous export](https://learn.microsoft.com/azure/defender-for-cloud/benefits-of-continuous-export) dos caminhos de ataque de segurança já configurado para o workspace do Log Analytics selecionado, histórico/snapshots suficientes para a janela, assinatura(s) corretas e permissões de leitura. Sem esses requisitos, não conclua tendência e não reconfigure a exportação para este painel. |
| Pontuação e conformidade | Defender for Cloud › Workbooks › Secure Score Over Time / Compliance Over Time | Compare o mesmo escopo e padrão; separe não aplicável e não avaliado. Para Secure Score histórico, confira exportação e snapshots já existentes. [Microsoft cloud security benchmark](https://learn.microsoft.com/security/benchmark/azure/overview-mcsb-v1). |
| Alertas e atualizações | Defender for Cloud › Workbooks › Active Alerts / System Updates | Compare IDs, janelas e recursos; mapas podem exigir exportação existente. Para patches, confirme avaliação recente, máquina e ID da atualização. |
| Responsáveis e entrega | Defender for Cloud › Workbooks › Governance / DevOps Security (DevOps Security: Preview (verificado em 2026-12-20)) | Confirme regra, responsável e prazo em Governance; leia a postura dos conectores existentes em DevOps Security e confirme no inventário da plataforma. |

**Consulta somente:** não inicie avaliação ativa, instale extensão, habilite plano ou configure conectores ou exportações a partir desta triagem.

**SQL no Arc:** cruze Dados e segredos → Bancos, cache e serviços (proteção e SQL Audit quando disponível) com Cargas de trabalho → VMs, VMSS e Arc e Telemetria → Log de atividades e Telemetria → Cobertura do workspace. Preserve duas linhas do tempo: **Log de atividades do Azure** para operações do plano de controle e **logs Windows** (ex.: `SecurityEvent`, quando coletado) para eventos do host; SQL Audit é uma terceira fonte. Alinhe UTC e mapeie `ResourceId` do Arc para o dispositivo. Um evento de controle não comprova execução no Windows ou no SQL.

## Portais · caminhos por domínio

Abra o portal certo para confirmar um sinal no mesmo escopo.

| Produto | Domínio | Caminho de consulta |
|---|---|---|
| Azure Monitor / Azure Resource Graph | Telemetria, atividade e inventário | Azure › Monitor › Logs (workspace e janela) / Log de atividades (assinatura); [Resource Graph Explorer](https://portal.azure.com/#blade/HubsExtension/ArgQueryBlade) para configuração. |
| Microsoft Defender XDR / Microsoft Sentinel | Incidentes, alertas e investigação | [Portal do Microsoft Defender](https://security.microsoft.com) › Incidents & alerts › Incidents; Microsoft Sentinel › selecione o workspace autorizado e consulte Incidents. [Defender XDR](https://learn.microsoft.com/defender-xdr/microsoft-365-defender) · [Microsoft Secure Score](https://learn.microsoft.com/defender-xdr/microsoft-secure-score). Não substituem a verificação de ingestão. |
| Microsoft Entra | Identidade, privilégios e aplicativos | Centro de administração do Entra › [Conditional Access](https://entra.microsoft.com/#view/Microsoft_AAD_ConditionalAccess/ConditionalAccessBlade/~/Policies), [Privileged Identity Management](https://entra.microsoft.com/#view/Microsoft_Azure_PIMCommon/CommonMenuBlade/~/quickStart) e [App registrations](https://entra.microsoft.com/#view/Microsoft_AAD_RegisteredApps/ApplicationsListBlade); [Identity Secure Score](https://learn.microsoft.com/entra/identity/monitoring-health/concept-identity-secure-score). |
| Azure Update Manager | Atualizações de máquinas | Azure › Azure Update Manager › Machines; confira pendências e data da avaliação, sem iniciar avaliação ou instalação. |
| Microsoft Purview | Classificação e governança de dados | [Portal Microsoft Purview](https://purview.microsoft.com) › Data Map. |
| GitHub / Azure DevOps | Segurança da entrega | GitHub › repositório › Security ([Segurança de código no GitHub](https://docs.github.com/code-security)); [Azure DevOps](https://dev.azure.com) › Organization settings › Auditing (quando disponível). |
| Azure Policy / Azure Advisor | Conformidade e orientação | Azure › Policy › Compliance ([Azure Policy](https://learn.microsoft.com/azure/governance/policy/overview)); Azure › Advisor › Recommendations ([Azure Advisor](https://learn.microsoft.com/azure/advisor/advisor-overview)). |
| Outros ambientes | Postura e proteção externas | [Defender for Cloud](https://portal.azure.com/#view/Microsoft_Azure_Security/SecurityMenuBlade/~/0) › Environment settings para conectores multicloud existentes; Defender for Identity para AD local. Para ferramentas de terceiros, confirme cobertura e achados no console do fornecedor. |

O Resource Graph tem consistência eventual (quase em tempo real, em geral menos de 1 minuto, às vezes mais): confirme no provedor do recurso antes de qualquer ação irreversível. [Estratégia de consulta](https://learn.microsoft.com/azure/governance/resource-graph/choose-query-strategy)

## Abrir as fontes (Microsoft, somente leitura)

[Abrir Resource Graph Explorer](https://portal.azure.com/#blade/HubsExtension/ArgQueryBlade) — abre o explorador sem a consulta e sem o escopo deste workbook: selecione manualmente o mesmo grupo de gerenciamento e as mesmas assinaturas. Amostra somente leitura: acrescente `| take 10` à consulta copiada. Resultados do ARG são paginados e limitados ([trabalhar com grandes conjuntos](https://learn.microsoft.com/azure/governance/resource-graph/concepts/work-with-data)).

**Abrir Logs** — no portal, abra **Logs** no workspace escolhido em *Workspace (Logs)* e use o mesmo *Período*; consulta e escopo não são transferidos. Amostra somente leitura: acrescente `| take 5`. Falta de dados não comprova ausência de eventos. Se a leitura falhar ou não distinguir tabela ausente de falta de permissão, use **Não verificado** ([Log Analytics](https://learn.microsoft.com/azure/azure-monitor/logs/log-analytics-overview)).

## Aviso legal

Projeto independente, não afiliado nem endossado pela Microsoft. Fornecido no estado em que se encontra, sem garantias, sob a licença MIT. As consultas só leem dados do Azure; salvar ou implantar cria ou atualiza um recurso de workbook. Quem usa os resultados decide como analisá-los e aplicá-los. Detalhes: [DISCLAIMER.md](https://github.com/fabiotreze/AzureArcBRTips/blob/main/DISCLAIMER.md) · [LICENSE](https://github.com/fabiotreze/AzureArcBRTips/blob/main/LICENSE).

## Por que este conteúdo saiu do workbook (1.0.16)

Medido antes desta mudança: esta seção tinha **16.283 caracteres** (≈6 páginas) dentro de uma única subseção da Visão geral, sem nenhum dado navegável acima dela — um problema real de usabilidade relatado diretamente contra o workbook ao vivo. Movido para cá por completo (nenhuma frase ou link removido); o painel de Referências do workbook agora tem um resumo curto mais um link para este arquivo. O único conteúdo adicionado em qualquer lugar é a linha/coluna do WAF Security acima.
