# AzureArcBRTips

[![Código: MIT](https://img.shields.io/badge/code-MIT-blue.svg)](LICENSE)
[![Docs: CC BY 4.0](https://img.shields.io/badge/docs-CC%20BY%204.0-EF9421.svg)](LICENSE-DOCS)

**Português (Brasil)** · [English](README.en-US.md)

Uma coleção de workbooks, scripts, templates de implantação e guias práticos para Azure e Azure Arc.

> Projeto independente, não afiliado nem endossado pela Microsoft. Coleção pessoal de Fabio Rodrigues Vieira Costa; não representa o empregador do autor e não é produto nem documentação oficial da Microsoft. Leia o [aviso legal](DISCLAIMER.md#aviso-legal) antes de usar.

<a name="responsible-use-of-ai"></a>

## Uso responsável de IA

> Conteúdo criado com assistência de IA; o conteúdo gerado por IA pode conter imprecisões. Revise os resultados antes de compartilhar ou usar. A análise dos resultados, o destino e a forma de uso são responsabilidade de quem os utiliza.

Qualquer uso opcional de IA durante a execução de um projeto é descrito no guia dele. Testes automatizados não substituem a revisão: confira os resultados nas fontes oficiais e teste fora de produção antes de agir com base neles.

- **Proteção de dados:** mantenha privadas as exportações, os relatórios e as capturas de tela com dados do ambiente. Antes de processar esses dados com IA, confirme a autorização e use somente contas e serviços organizacionais aprovados para aqueles dados. Não compartilhe credenciais com ferramentas de IA nem envie dados corporativos ou de clientes por contas pessoais, repositórios públicos ou serviços não aprovados.

<a name="project-catalog"></a>

## Catálogo de projetos

Projetos ordenados pela última revisão, da mais recente para a mais antiga. **Criado em** é a data do primeiro commit do projeto. **Última revisão** é a data da entrada mais recente do changelog e leva a ele.

<!-- catalog:start -->

| Recurso | O que ajuda a revisar | Observação | Criado em | Última revisão |
|---|---|---|---|---|
| 🔗 [Azure Arc SQL Resource Reconciliation](workbooks/arc-sql-resource-reconciliation/README.pt-BR.md) | Relacionamentos, conectividade, integridade da extensão e metadados de licenciamento | Confirme as divergências na fonte. | 2026-11-07 | [2026-12-28](workbooks/arc-sql-resource-reconciliation/CHANGELOG.md) |
| 💳 [Azure Arc SQL Server PAYG Readiness](workbooks/arc-sql-payg-readiness/README.pt-BR.md) | Licenciamento, ESU, consentimento CSP e conectividade | Não determina direitos de licenciamento nem cobrança. | 2026-11-02 | [2026-12-28](workbooks/arc-sql-payg-readiness/CHANGELOG.md) |
| 🔄 [Azure Arc Connected Machine Agent Versions](workbooks/arc-agent-support/README.pt-BR.md) | Versões do agente, atualizações automáticas, Azure Advisor, Azure Policy e extensões | Comparar versões não determina suporte. O inventário do Configuration Manager fica separado da telemetria do agente. | 2026-02-27 | [2026-12-27](workbooks/arc-agent-support/CHANGELOG.md) |
| 🛡️ [Azure Security Posture and Exposure](workbooks/azure-security-posture-and-exposure/README.pt-BR.md) | Inventário, sinais de postura e exposição e cobertura de telemetria | Exportação opcional em PowerShell e uso do Copilot no Excel para preparar um plano de verificação. | 2026-12-17 | [2026-12-26](workbooks/azure-security-posture-and-exposure/CHANGELOG.md) |

<!-- catalog:end -->

<a name="get-started"></a>

## Primeiros passos

1. Escolha um projeto no catálogo.
2. Leia seu guia para conhecer pré-requisitos, permissões, efeitos de leitura e gravação, limitações e validação.
3. Revise o código e os templates de implantação, quando houver, antes de usar.
4. Teste fora de produção e avalie custos do Azure e políticas da organização.

As consultas dos workbooks leem dados do Azure. Salvar ou implantar um workbook cria ou atualiza um recurso de workbook. Consulte o guia de cada projeto para saber como importar e o que seus scripts e demais artefatos leem ou gravam.

<a name="repository"></a>

## Estrutura

| Caminho | Finalidade |
|---|---|
| [workbooks/](workbooks/) | JSONs de workbooks do Azure Monitor e guias e changelogs de cada projeto |
| [scripts/](scripts/) | Scripts de validação, automação ou outras tarefas dos projetos |
| [templates/](templates/) | Templates de implantação de recursos do Azure |
| Documentação da raiz | Apresentação do repositório, licenças, aviso legal e política de segurança |

Os diretórios agrupam os arquivos por tipo de artefato. Use o catálogo para encontrar o guia de cada projeto, com seus arquivos, permissões e limitações. Versões anteriores ficam no histórico do Git e no changelog do projeto.

### Sincronização do catálogo do perfil

O [workflow](.github/workflows/sync-profile-catalog.yml) usa os catálogos de `main` como fonte para os dois READMEs do [perfil](https://github.com/fabiotreze/fabiotreze). Ele altera somente as tabelas, converte os links para URLs absolutas e pode reconhecer a tabela existente para inserir os marcadores na primeira sincronização.

1. Instale uma GitHub App somente no repositório do perfil, com permissão **Contents: Read and write**. No AzureArcBRTips, cadastre o ID em `PROFILE_SYNC_APP_ID` (variável) e a chave privada em `PROFILE_SYNC_APP_PRIVATE_KEY` (segredo) nas configurações do Actions.
2. Depois que o workflow estiver em `main`, execute **Sync profile catalog** com `publish` desmarcado e confira o diff. A prévia não usa a chave nem grava no perfil.
3. Defina `PROFILE_SYNC_ENABLED=true` (variável) e execute com `publish` marcado para a primeira gravação. Mudanças futuras no catálogo em `main` sincronizam automaticamente. Remova a variável ou defina `false` para voltar ao modo de prévia.

<a name="validation-and-optional-snapshots"></a>

### Validação e snapshots opcionais

- **Workbooks do Azure Arc** (Azure Arc Connected Machine Agent Versions, Azure Arc SQL Server PAYG Readiness e Azure Arc SQL Resource Reconciliation): o [validador de consultas](scripts/Test-ArcWorkbookQueries.ps1) executa as consultas no Azure, a [checagem de contrato](scripts/Test-ArcWorkbookContract.ps1) compara os campos usados com os metadados públicos da Microsoft e os [casos semânticos](scripts/Test-ArcAgentSemantics.ps1) testam no Azure Resource Graph o KQL do workbook de agentes. As suítes `*.Tests.ps1` usam mocks, sem acesso ao Azure, para testar o validador, a checagem de contrato, os scripts de snapshot e as invariantes dos três workbooks.
- **Azure Security Posture and Exposure:** a [suíte do pacote](scripts/Test-PosturePackage.Tests.ps1) confere, sem acesso ao Azure, templates, versões, hashes revisados e botões de implantação. O exportador tem um autoteste offline próprio (`-SelfTest`), descrito no guia do projeto.
- **Padrão visual e de texto:** a [suíte do padrão](scripts/Test-WorkbookStandard.Tests.ps1) confere, sem acesso ao Azure, os quatro workbooks (PT e EN): ícones, paletas, marcador ▸, avisos de IA e de independência, nomes, versões e templates.
- **CI:** o [workflow](.github/workflows/workbook-ci.yml) roda as suítes offline e o autoteste do exportador em cada pull request para `main` e em cada push para `main`. Validação real no Azure e no portal continua manual.
- **Snapshots PAYG (opcional):** o [exportador de snapshots](scripts/Export-ArcSqlPaygSnapshot.ps1) e o [comparador offline](scripts/Compare-ArcSqlPaygSnapshot.ps1) apoiam análises antes/depois. Os workbooks não dependem desses scripts nem dos arquivos gerados por eles.

<a name="privacy-and-safe-use"></a>

## Privacidade e uso seguro

Exportações, snapshots e relatórios de teste podem conter nomes de máquinas, IDs de recursos e outros dados operacionais. Mantenha-os em armazenamento privado aprovado. Os locais de saída padrão estão no [.gitignore](.gitignore). Confira locais de saída personalizados e descarte os arquivos gerados após o uso, salvo quando houver exigência de auditoria ou retenção aprovada.

Use menor privilégio e obtenha autorização da organização responsável por qualquer ambiente corporativo ou de cliente. Confira as recomendações na documentação oficial atual. Resultados de análise não garantem suporte, segurança ou conformidade.

<a name="feedback-and-security"></a>

## Feedback e segurança

Para bugs e sugestões, [abra uma issue](https://github.com/fabiotreze/AzureArcBRTips/issues) com passos de reprodução sem dados sensíveis. Informe o nome do projeto, versão ou commit, método de execução/implantação e mensagem de erro, sem credenciais ou dados do ambiente.

Para vulnerabilidades, siga a [política de segurança](SECURITY.md); não divulgue detalhes em issues públicas.

<a name="licenses"></a>

## Licenças

- **Código, scripts, JSONs de workbooks e templates de implantação:** [MIT](LICENSE).
- **Documentação original em arquivos separados:** [CC BY 4.0](LICENSE-DOCS). O texto incorporado aos JSONs de workbooks ou templates segue a licença do código.
- Materiais de terceiros e marcas seguem seus próprios termos. As licenças deste repositório não concedem direitos sobre eles.
