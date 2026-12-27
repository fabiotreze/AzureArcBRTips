# Azure Arc Connected Machine Agent Versions

> Conteúdo criado com assistência de IA; o conteúdo gerado por IA pode conter imprecisões. Revise os resultados antes de compartilhar ou usar. A análise dos resultados, o destino e a forma de uso são responsabilidade de quem os utiliza.
>
> Projeto independente, não afiliado nem endossado pela Microsoft. Veja o [aviso legal](../../DISCLAIMER.md#aviso-legal) e a [política de segurança](../../SECURITY.md#política-de-segurança).

**Versão atual: 5.4.10** · **Idioma:** português (Brasil) · **Modo:** consultas somente leitura. Implantar ou salvar cria ou atualiza um recurso de workbook; agentes e servidores não são alterados.

[Changelog](CHANGELOG.md) · [Referências](REFERENCES.pt-BR.md) · Arquivo do workbook: [`arc-agent-support-workbook-pt-br.json`](../arc-agent-support-workbook-pt-br.json)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Ffabiotreze%2FAzureArcBRTips%2Fmain%2Ftemplates%2Farc-agent-support-pt-br-azuredeploy.json)

## O que responde

Workbook do Azure Monitor para servidores habilitados pelo Azure Arc:

1. Como os Connected Machine Agents instalados se comparam com a **referência operacional e o mínimo configurado**?
2. Que evidências existem sobre o **upgrade automático do agente**, a conexão e a última tentativa?
3. Quais servidores e diagnósticos de extensões precisam de revisão, e que **evidências de SO** são reportadas?

A comparação de versões é operacional: a distância entre versões menores não mede idade da release, suporte da Microsoft nem segurança.

## Caminho rápido

1. Escolha as assinaturas e os filtros na primeira linha. Deixe *Orientações* em Off para a visão curta; ligue On para legendas, regras, metodologia, fontes e histórico.
2. **1-2 Visão geral**: revise os servidores que precisam de ação.
3. **4 Inventário** e **5 Upgrade automático**: examine as evidências.
4. Conforme a necessidade: **6 Referência e caminhos**, **3 Advisor**, **7 Policy**, **8 Extensões**.
5. Confirme nas fontes oficiais antes de mudar qualquer coisa.

## Abas

| Aba | O que mostra |
|---|---|
| 1-2 Visão geral | Conexão, piso, versões e upgrade (primeiros 50 achados). Vazio não cobre Advisor, Política, extensões ou suporte do SO. *Gráficos de distribuição* acrescenta 6 consultas. |
| 3 Advisor | Recomendações visíveis e mudanças de conexão. Percentuais por tenant, ou por assinatura se o tenant não for informado. |
| 4 Inventário | Até 1.000 servidores com os campos de SO reportados; *Orientações* On mostra o resumo datado das duas tabelas oficiais de SO. |
| 5 Upgrade automático | Mínimo de versão atendido (não é elegibilidade completa), configuração, bloqueios e última tentativa. |
| 6 Referência e caminhos | Referência por SO, downloads por versão exata e próximos passos compatíveis com o SO; sem recomendação de rollout ou downgrade. |
| 7 Policy | Avaliações das políticas que gerenciam o agente ou o upgrade automático. |
| 8 Extensões | Publisher, tipo, região e diagnósticos. A seleção ▸ usa uma assinatura da linha no [catálogo regional](https://learn.microsoft.com/rest/api/hybridcompute/extension-metadata/list?view=rest-hybridcompute-2026-09-01); clique novamente para limpar. |

Os botões de navegação, títulos, mensagens e valores calculados são exibidos em português nesta edição. Os nomes de coluna ficam como identificadores técnicos, e os estados reportados pelo Azure (`Connected`, `Succeeded`, `Failed`…) aparecem como reportados.

## Requisitos e permissões

- Executar as consultas: **Leitor** nas assinaturas ou no grupo de gerenciamento.
- Implantar ou salvar: permissão para criar ou atualizar workbooks no grupo de recursos (por exemplo a função **Workbook Contributor**).
- Verificações opcionais: PowerShell 7+ e Az.Accounts.

## Implantação e importação

- O botão **Deploy to Azure** acima usa o [template ARM em português](../../templates/arc-agent-support-pt-br-azuredeploy.json). Esta edição funciona de forma independente; não requer outra implantação nem permite trocar de idioma.
- **Azure CLI**:

  ```azurecli
  az deployment group create -g <resource-group> --template-uri https://raw.githubusercontent.com/fabiotreze/AzureArcBRTips/main/templates/arc-agent-support-pt-br-azuredeploy.json
  ```

- **Manual**: Workbooks → Novo → *Editor avançado* (`</>`) → cole [`arc-agent-support-workbook-pt-br.json`](../arc-agent-support-workbook-pt-br.json) → Aplicar → Salvar.

Parâmetros do template: `workbookDisplayName` (padrão *Azure Arc Connected Machine Agent Versions*), `workbookId` (padrão `newGuid()`, que cria outro workbook) e `location`. **Atualizar um workbook existente desta edição:** acrescente `--parameters workbookId=<guid-do-workbook-existente>`; exporte antes o recurso atual para rollback e fixe `main` no commit revisado. Um push no GitHub não atualiza o workbook implantado.

## Interpretação

**Ícones** usam os nomes oficiais de ícone do workbook; o portal define a cor e o texto fica ao lado: success (verde) = estado esperado ou igual à referência; warning (laranja) = diferente da referência ou regra configurada; info (azul) = informação; critical (vermelho) = erro ou falha informada pelo Azure (`Failed`, upgrade automático com falha); unknown (cinza) = sem dado. As cores dos gráficos seguem o mesmo significado. Não há escala de gravidade própria.

**Referência.** Sem override, a *Latest* é a maior referência informada pelo Azure por SO (alvo do upgrade automático ou endpoint `agentVersions/latest`), indicada em `LatestSource`. O Azure Resource Graph pode atrasar: `Connected` não prova que a versão é atual.

**Regras (modo de edição).**

| Parâmetro | Padrão | Significado |
|---|---|---|
| `SupportWindow` | 12 | Distância em versões menores, **não meses nem suporte** |
| `AutoUpgradeTolerance` | 1 | Heurística para *Em dia*; também exige conexão e última tentativa sem falha |
| `MinAutoUpgradeVersion` | 1.67 | Só a versão mínima; os demais [requisitos](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade) não são validados |
| `SecurityFloorVersion` | 1.70 | Piso operacional, não detector de vulnerabilidade. As [notas do agente](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes#version-170---november-2026) recomendam 1.70 para a CVE-2026-111497 (verificado em 2026-12-25). |
| `LatestOverride` | vazio | Referência manual; preenchida, **tem prioridade sobre todas as fontes**. Atualize ou limpe a cada release |

**Configuration Manager.** Um [dispositivo vinculado](https://learn.microsoft.com/azure/azure-arc/servers/configuration-manager-connector-overview#view-machine-inventory) sem `agentVersion` e com status vazio ou `AwaitingConnection` é *Somente inventário*: listado, mas fora das métricas de agente, desconexão e upgrade.

**Cobertura de SO.** O resumo datado das duas tabelas oficiais de SO é referência para conferência manual, **não um classificador de suporte**. Em caso de dúvida, abra chamado com o suporte Microsoft; não estime datas de término.

## Etapas opcionais

Na raiz do repositório, no PowerShell 7, depois de `Connect-AzAccount -Tenant <tenant-id>`. Todas as etapas são somente leitura.

```powershell
./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook-pt-br.json -DryRun -Language PT
pwsh -NoProfile -File ./scripts/Test-ArcWorkbookQueries.Tests.ps1
./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook-pt-br.json -Subscriptions <subscription-id> -Language PT
./scripts/Test-ArcAgentSemantics.ps1 -Subscription <subscription-id>
./scripts/Test-ArcWorkbookContract.ps1 -WorkbookPath ./workbooks/arc-agent-support-workbook-pt-br.json
```

Esperado: código de saída `0` e 0 FAIL. Linhas **Skipped (aguarda seleção)** aguardam a seleção de uma linha e não são falhas. O CSV em `./workbook-test-results/` pode conter dados do ambiente: mantenha-o privado e apague após a revisão.

## Recursos em preview

| Item | Onde é usado | Fonte | Situação |
|---|---|---|---|
| Conector do Configuration Manager | Classificação de inventário sem agente | [Visão geral do conector](https://learn.microsoft.com/azure/azure-arc/servers/configuration-manager-connector-overview) | Preview (verificado em 2026-12-25) |
| api-version `2024-05-20-preview` do Microsoft.HybridCompute | *Fontes oficiais*: exemplo para ativar upgrade automático; o workbook não o executa | [Upgrade automático do agente](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade) | Preview (verificado em 2026-12-25) |

As consultas usam api-versions sem `-preview` (`ApiVersion` 2025-01-13, `ExtApiVersion` 2026-09-01). Itens em preview podem mudar ou ser retirados; confira a situação a cada revisão.

## Validação realizada

| Data | Escopo | Resultado |
|---|---|---|
| 2026-11-12 | 28 máquinas, PT e EN | 719 consultas com sucesso por idioma; DryRun e Burst aprovados; 73 casos semânticos; contrato 0 FAIL |
| 2026-11-13 | Diagnóstico de extensões, 612 máquinas | 57 linhas agrupadas em 7; condições SQL não saudáveis forçadas numa cópia de teste |
| 2026-12-20 | 5.4.0, offline | Emulação em Python das verificações offline do CI em PT e EN; PowerShell indisponível |
| 2026-12-20 | Candidato local, offline | Templates, filtros, consultas e navegação comparados com a base. |
| 2026-12-21 | 5.4.3, publicada, PT e EN | Duas edições implantadas pelo usuário. Navegação amostrada em laboratório (Visão geral → Inventário, escopo All). |

Consulta de extensões verificada offline em PT e EN. Falta testar no portal: selecionar extensão, trocar alvo, voltar a `latest` e conferir o catálogo. Veja o [histórico](CHANGELOG.md).

## Documentação oficial

- [Gerenciar versões do Connected Machine Agent](https://learn.microsoft.com/azure/azure-arc/servers/manage-agent) · [Release notes do agente](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes)
- [Pré-requisitos e as duas tabelas de SO](https://learn.microsoft.com/azure/azure-arc/servers/prerequisites) · [Upgrade automático do agente](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade)
- [Recomendações do Advisor para servidores Arc](https://learn.microsoft.com/azure/azure-arc/servers/resolve-azure-advisor-recommendations) · [Gerenciamento de extensões](https://learn.microsoft.com/azure/azure-arc/servers/manage-vm-extensions)

## Limites

- **Diagnóstico de extensões** classifica `healthIssues`, `SystemErrors`, `InstancesStatus` e o status da extensão SQL (regras de mensagens observadas, não de catálogo da Microsoft). *Não avaliado* não prova saúde nem suporte. *Last reported by extension (UTC)* é quando a extensão gravou status pela última vez, não quando o problema começou.
- **Defender for SQL `Inactive`** com `Succeeded` é estado por instância ([solução de problemas](https://learn.microsoft.com/azure/defender-for-cloud/troubleshoot-sql-machines-guide)).
- **Catálogos.** Catálogo de extensões vazio ou regional não prova retirada; upgrade automático ativado não garante rollout.
- **Tempo e linhas.** `DaysInStatus` mede o tempo desde a última mudança de estado. As grades vão até 1.000 linhas; não são exportação da frota.
- **Manutenção.** A cada release do agente, consulte as release notes, atualize ou limpe `LatestOverride` e reconfira as tabelas de SO datadas.

## Aviso, uso de IA e atribuições

Projeto independente, não afiliado nem endossado pela Microsoft. Conteúdo criado com assistência de IA; o conteúdo gerado por IA pode conter imprecisões. Revise os resultados antes de compartilhar ou usar. A análise dos resultados, o destino e a forma de uso são responsabilidade de quem os utiliza. O workbook executa consultas predefinidas, sem IA generativa. Microsoft, Azure e Azure Arc são marcas do grupo Microsoft; o Microsoft Learn é citado por link. Termos: [aviso legal](../../DISCLAIMER.md#aviso-legal) · [licença](../../LICENSE) · [licença da documentação](../../LICENSE-DOCS).
