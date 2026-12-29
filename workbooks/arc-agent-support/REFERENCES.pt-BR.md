# Referências e exemplos — Azure Arc Connected Machine Agent Versions

Material estático; abrir este anexo não executa consultas. Uma linha por regra verificada pelo workbook. O trecho é citado literalmente da página do Microsoft Learn em inglês, mesmo nesta edição em português, porque traduzi-lo deixaria de ser uma citação verificável; siga o link para ler no idioma de sua preferência. "Nenhuma citação exata encontrada" significa que a página sustenta o tema geral da regra, mas não tem uma frase única que a declare diretamente — leia a página completa antes de confiar na regra. Fontes verificadas em 2026-12-24; reverifique periodicamente, pois páginas do Learn mudam.

| Regra | Fonte Microsoft Learn | Trecho de apoio (literal, em inglês) |
|---|---|---|
| A página de notas de versão lista cada versão do agente por mês de lançamento (títulos, não uma frase) | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes) | *Nenhuma citação exata encontrada* |
| A Microsoft recomenda manter a versão mais recente do agente | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes) | "Microsoft recommends staying up to date with the latest agent version whenever possible." |
| Só são oficialmente suportadas as versões do agente lançadas no último ano | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes) | "Only Connected Machine agent versions released within the last year are officially supported by the product group." |
| A última versão do agente compatível com um SO depreciado continua com serviço por 12 meses após seu lançamento | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/prerequisites#azure-connected-machine-agent-os-support-and-deprecation) | "Microsoft continues to support and service the final compatible agent version for 12 months after the final agent release." |
| A atualização automática exige agente 1.67 ou posterior | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade) | "Azure Connected Machine agent version 1.67 or later is required." |
| As atualizações automáticas são distribuídas em lotes em horários de baixo uso | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade) | "Upgrades roll out in batches across regions and initiate during off-peak hours to help maintain stability and minimize disruption." |
| O agente se comunica para fora, com o Azure, pela porta TCP 443 | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/network-requirements) | "The Azure Connected Machine agent for Linux and Windows securely communicates outbound to Azure Arc over TCP port 443." |
| *.his.arc.azure.com precisa estar sempre acessível para metadados e serviços de identidade híbrida | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/network-requirements) | "Metadata and hybrid identity services." |

## Matriz de afirmações sobre a janela de lançamento

As fontes abaixo foram verificadas em 2026-12-29.

| O que o workbook mostra | Onde | Evidência | Fonte no Learn | Situação | Caso de limite e tratamento |
|---|---|---|---|---|---|
| Faixa de idade por série documentada do agente, independente do alvo | Inventário | Casos semânticos de `agent-release-window` | [Notas](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes) e [arquivo](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes-archive) | Sustentada para a lógica de datas | Série não listada fica sem confirmação. Um mês que cruza o corte em UTC não é marcado fora da janela. |
| Faixa de idade e mês/ano para versões documentadas da extensão SQL da Microsoft | Extensões | Casos de data, exibição e seleção de `sql-release-window` | [Releases SQL por data](https://learn.microsoft.com/sql/sql-server/azure-arc/release-notes#release-notes-by-date) | Sustentada para a lógica de datas | Versões sem confirmação não aparecem nesta grade. Se nenhuma estiver documentada, aparece um aviso. As demais extensões não exibem a grade. Catálogo e alvo de upgrade são avaliados separadamente. |
| Suporte de SO e arquitetura fica fora do cálculo de idade | Regras e Inventário | Ambas as grades classificam somente as datas documentadas | [Suporte e descontinuação de SO](https://learn.microsoft.com/azure/azure-arc/servers/prerequisites#azure-connected-machine-agent-os-support-and-deprecation) | Não comprovada para servidores individuais | A última release compatível precisa ser conferida para o SO e a arquitetura. O workbook não infere a data de término do suporte. |
| A versão mínima encurta a lista para qualquer extensão selecionada | Extensões | Casos do filtro em `ext-available` | [Documentação de extensões e SO](https://learn.microsoft.com/azure/azure-arc/servers/manage-vm-extensions#extensions) | Sustentada para o filtro da lista | O mínimo não avalia suporte nem elegibilidade para atualização. Sem versão instalada válida, a opção automática mostra todas. |

**Veredito:** pronto para verificação no portal. A execução no Resource Graph real e a renderização das novas grades e do filtro não foram verificadas.
