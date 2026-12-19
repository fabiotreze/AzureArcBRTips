# AzureArcBRTips

[![Código: MIT](https://img.shields.io/badge/code-MIT-blue.svg)](LICENSE)
[![Docs: CC BY 4.0](https://img.shields.io/badge/docs-CC%20BY%204.0-EF9421.svg)](LICENSE-DOCS)

[English](README.md) · **Português**

Uma coleção de **projetos, workbooks, scripts, templates de implantação e orientações práticas sobre Azure Arc e operações no Azure**. O AzureArcBRTips reúne múltiplas iniciativas, cada uma com seu objetivo, pré-requisitos, instruções de uso e histórico de versões.

> Projeto pessoal e independente de Fabio Rodrigues Vieira Costa. Não representa a Microsoft nem o empregador do autor e não tem endosso institucional. Não é produto nem documentação oficial da Microsoft. Leia o [aviso legal](DISCLAIMER.md#aviso-legal) antes de usar.

## Catálogo de projetos

| Projeto | Versão atual | Finalidade | Documentação |
|---|---|---|---|
| Arc Agent Support Workbook | 5.3.2 | Comparação de versões do agent, evidências de upgrade automático, Advisor, Policy e diagnósticos de extensões. Distingue inventário do Configuration Manager de telemetria de agente | [English](workbooks/arc-agent-support/README.md) · [Português](workbooks/arc-agent-support/README.pt-BR.md) · [Changelog](workbooks/arc-agent-support/CHANGELOG.md) |
| Workbook de prontidão PAYG – SQL Server habilitado pelo Azure Arc | 2.5.2 | Prontidão para PAYG, tipo de licença, ESU, consentimento CSP e conectividade do SQL Server habilitado pelo Azure Arc | [English](workbooks/arc-sql-payg-readiness/README.md) · [Português](workbooks/arc-sql-payg-readiness/README.pt-BR.md) · [Changelog](workbooks/arc-sql-payg-readiness/CHANGELOG.md) |
| Workbook de reconciliação de recursos SQL no Azure Arc | 1.2.11 | Exceções técnicas de relacionamentos SQL, conectividade Arc e saúde da extensão SQL, projeções FCI/AG e metadados de licenças; candidatos exigem validação direta no provedor | [English](workbooks/arc-sql-resource-reconciliation/README.md) · [Português](workbooks/arc-sql-resource-reconciliation/README.pt-BR.md) · [Changelog](workbooks/arc-sql-resource-reconciliation/CHANGELOG.md) |
| Azure — Postura de segurança e exposição | 1.0.2 | Revise inventário, postura de segurança, sinais de exposição e cobertura de telemetria nas assinaturas selecionadas. Exportação PowerShell e plano de verificação no Copilot do Excel opcionais. | [English](workbooks/azure-security-posture-and-exposure/README.md) · [Português](workbooks/azure-security-posture-and-exposure/README.pt-BR.md) · [Changelog](workbooks/azure-security-posture-and-exposure/CHANGELOG.md) |

O catálogo lista os projetos disponíveis atualmente neste repositório. Novos projetos serão adicionados conforme forem publicados. Cada projeto tem versionamento independente; a coluna "Versão atual" deve ser atualizada junto com o `CHANGELOG.md` do projeto; a versão do workbook não representa uma versão de todo o repositório.

## Primeiros passos

1. Escolha um projeto no catálogo.
2. Leia seu guia para conhecer pré-requisitos, permissões, limitações e validação.
3. Revise o código e os templates de implantação antes de executar.
4. Teste fora de produção e avalie custos do Azure e políticas da organização.

Os guias descrevem como importar ou implantar cada workbook, conforme o que o projeto oferece. O Azure — Postura de segurança e exposição pode ser importado manualmente; a exportação PowerShell e o fluxo com Copilot no Excel são opcionais. As consultas dos workbooks atuais são somente leitura, mas implantar ou salvar um workbook cria ou atualiza um recurso de workbook. Não presuma que projetos futuros serão somente leitura; confira o comportamento documentado em cada projeto.

## Estrutura

| Caminho | Finalidade |
|---|---|
| [workbooks/](workbooks/) | JSONs de workbooks do Azure Monitor e guias e changelogs de cada projeto |
| [scripts/](scripts/) | Scripts de validação, automação ou outras tarefas dos projetos |
| [templates/](templates/) | Templates de implantação de recursos do Azure |
| Documentação da raiz | Apresentação do repositório, licenças, citação, aviso legal e política de segurança |

A organização é por tipo de artefato. O guia de cada projeto conecta seu workbook, scripts e templates relacionados. O guia de cada projeto aponta para os artefatos da versão atual; versões anteriores ficam no histórico do Git e no CHANGELOG do projeto.

### Validação e snapshots opcionais

- O [validador de consultas](scripts/Test-ArcWorkbookQueries.ps1) testa a execução dos workbooks. A [checagem de contrato](scripts/Test-ArcWorkbookContract.ps1) verifica metadados públicos, e os [casos semânticos](scripts/Test-ArcAgentSemantics.ps1) testam o comportamento KQL do workbook de agentes. Cada um cobre um tipo de falha. As suítes PowerShell com mocks rodam sem acesso ao Azure.
- O [exportador de snapshots](scripts/Export-ArcSqlPaygSnapshot.ps1) e o [comparador offline](scripts/Compare-ArcSqlPaygSnapshot.ps1) são opcionais para análises PAYG antes/depois. Os workbooks não dependem desses scripts nem dos arquivos gerados por eles.

## Adicionando projetos futuros

- Adicione uma entrada ao catálogo nos dois READMEs da raiz.
- Use nomes descritivos para os artefatos e um guia dedicado ao projeto; não sobrescreva arquivos de outro projeto.
- Documente objetivo, pré-requisitos, permissões, efeitos de leitura/escrita, custos, limitações, implantação, validação e histórico de versões.
- Vincule os artefatos relacionados no guia do projeto. Mantenha detalhes específicos e botões de implantação nele, sem transformar a raiz em guia de um único projeto.
- Crie diretórios para novos tipos de artefato somente quando houver conteúdo para publicar.

## Privacidade e uso seguro

Exportações, snapshots e relatórios de teste podem conter nomes de máquinas, IDs de recursos e outros dados operacionais. Mantenha-os em armazenamento privado aprovado. Os locais de saída padrão estão no [.gitignore](.gitignore). Confira locais de saída personalizados e descarte os arquivos gerados após o uso, salvo quando houver exigência de auditoria ou retenção aprovada.

Use menor privilégio e obtenha autorização da organização responsável por qualquer ambiente corporativo ou de cliente. Confira as recomendações na documentação oficial atual. Resultados de análise não garantem suporte, segurança ou conformidade.

O GitHub Copilot no VS Code auxiliou na elaboração de PowerShell, KQL, testes e documentação. Verificação automatizada e revisão humana têm funções distintas. Cabe aos mantenedores revisar as alterações antes da publicação. Ao usar IA, utilize apenas contas e serviços organizacionais aprovados para aqueles dados. Não envie dados corporativos ou de clientes a contas pessoais, ferramentas não aprovadas ou repositórios públicos. Consulte o [aviso legal](DISCLAIMER.md#aviso-legal).

## Feedback e segurança

Para bugs e sugestões, [abra uma issue](https://github.com/fabiotreze/AzureArcBRTips/issues) com passos de reprodução sem dados sensíveis. Informe o nome do projeto, versão ou commit, método de execução/implantação e mensagem de erro, sem credenciais ou dados do ambiente.

Para vulnerabilidades, siga a [política de segurança](SECURITY.md); não divulgue detalhes em issues públicas.

## Licença e citação

- **Código, scripts, JSONs de workbooks e templates de implantação:** [MIT](LICENSE).
- **Documentação original em arquivos separados:** [CC BY 4.0](LICENSE-DOCS). O texto incorporado aos JSONs de workbooks ou templates segue a licença do código.
- Materiais de terceiros e marcas seguem seus próprios termos. As licenças deste repositório não concedem direitos sobre eles.

Atribuição sugerida: *AzureArcBRTips por Fabio Rodrigues Vieira Costa, https://github.com/fabiotreze/AzureArcBRTips*. Metadados para citação estão em [CITATION.cff](CITATION.cff).

## Projeto relacionado

[Arc Posture Review](https://github.com/fabiotreze/arc-posture-review) é um repositório separado para avaliações pontuais de segurança do Azure Arc.
