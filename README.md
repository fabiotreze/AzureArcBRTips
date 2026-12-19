# AzureArcBRTips

[![Code: MIT](https://img.shields.io/badge/code-MIT-blue.svg)](LICENSE)
[![Docs: CC BY 4.0](https://img.shields.io/badge/docs-CC%20BY%204.0-EF9421.svg)](LICENSE-DOCS)

**English** · [Português](README.pt-BR.md)

A collection of **projects, workbooks, scripts, deployment templates and practical guidance for Azure Arc and Azure operations**. AzureArcBRTips is the home for multiple initiatives, each with its own purpose, prerequisites, usage instructions and version history.

> Personal, independent project by Fabio Rodrigues Vieira Costa. It does not represent Microsoft or the author's employer and has no institutional endorsement. It is not official Microsoft software or documentation. Read the [disclaimer](DISCLAIMER.md) before use.

## Project catalog

| Project | Current version | Purpose | Documentation |
|---|---|---|---|
| Arc Agent Support Workbook | 5.3.2 | Agent version comparison, automatic upgrade evidence, Advisor, Policy and extension diagnostics. Configuration Manager inventory is distinguished from agent telemetry | [English](workbooks/arc-agent-support/README.md) · [Português](workbooks/arc-agent-support/README.pt-BR.md) · [Changelog](workbooks/arc-agent-support/CHANGELOG.md) |
| SQL Server enabled by Azure Arc PAYG Readiness Workbook | 2.5.2 | PAYG readiness, license type, ESU, CSP consent and connectivity review for SQL Server enabled by Azure Arc | [English](workbooks/arc-sql-payg-readiness/README.md) · [Português](workbooks/arc-sql-payg-readiness/README.pt-BR.md) · [Changelog](workbooks/arc-sql-payg-readiness/CHANGELOG.md) |
| Azure Arc SQL Resource Reconciliation Workbook | 1.2.11 | Technical exceptions in SQL resource relationships, Arc connectivity and SQL extension health, FCI/AG projections and license metadata; candidates require direct provider validation | [English](workbooks/arc-sql-resource-reconciliation/README.md) · [Português](workbooks/arc-sql-resource-reconciliation/README.pt-BR.md) · [Changelog](workbooks/arc-sql-resource-reconciliation/CHANGELOG.md) |
| Azure — Security Posture and Exposure | 1.0.2 | Review Azure inventory, security posture, exposure signals and telemetry coverage across selected subscriptions. Optional PowerShell export and Excel Copilot verification plan. | [English](workbooks/azure-security-posture-and-exposure/README.md) · [Português](workbooks/azure-security-posture-and-exposure/README.pt-BR.md) · [Changelog](workbooks/azure-security-posture-and-exposure/CHANGELOG.md) |

The catalog lists projects currently available in this repository. Future projects will be added as they are published. Project versions are independent; update the "Current version" column together with the project's `CHANGELOG.md`. The workbook's version is not a version for the entire repository.

## Get started

1. Choose a project from the catalog.
2. Read its guide for prerequisites, required permissions, limitations and validation steps.
3. Review the code and any deployment template before running it.
4. Test outside production and assess Azure costs and organizational policies.

Project guides describe how to import or deploy each workbook, depending on what the project provides. Azure — Security Posture and Exposure can be imported manually; the PowerShell exporter and Excel Copilot workflow are optional. The current workbooks' queries are read-only, but deploying or saving a workbook creates or updates a workbook resource. Do not assume future projects are read-only; check each project's documented behavior.

## Repository

| Path | Purpose |
|---|---|
| [workbooks/](workbooks/) | Azure Monitor workbook JSON and project-specific guides and changelogs |
| [scripts/](scripts/) | Scripts for validation, automation or other project tasks |
| [templates/](templates/) | Azure resource deployment templates |
| Root documentation | Repository overview, licenses, citation, disclaimer and security policy |

The repository is organized by artifact type. A project guide connects its related workbook, scripts and templates. Each project guide links its current artifacts; earlier versions remain in the Git history and in the project CHANGELOG.

### Validation and optional snapshots

- The [query harness](scripts/Test-ArcWorkbookQueries.ps1) tests workbook execution. The [contract checker](scripts/Test-ArcWorkbookContract.ps1) verifies public metadata, and the [semantic fixtures](scripts/Test-ArcAgentSemantics.ps1) test the agent workbook's KQL behavior. They cover different failure modes. The PowerShell mock suites run without access to Azure.
- The [snapshot exporter](scripts/Export-ArcSqlPaygSnapshot.ps1) and [offline comparator](scripts/Compare-ArcSqlPaygSnapshot.ps1) are optional for PAYG before/after comparisons. Workbooks do not depend on these scripts or their generated files.

## Adding future projects

- Add an entry to the catalog in both root README files.
- Use descriptive artifact names and a dedicated project guide; avoid overwriting another project's files.
- Document purpose, prerequisites, permissions, read/write effects, costs, limitations, deployment, validation and version history.
- Link related artifacts from the project guide. Put project-specific details and deployment buttons there rather than treating the root as a single-project guide.
- Add directories for new artifact types only when there is content to publish.

## Privacy and safe use

Exports, snapshots and test reports can contain machine names, resource IDs and other operational data. Keep them in approved private storage. The default generated output locations are excluded by [.gitignore](.gitignore). Review any custom output path and discard generated files after use unless approved audit or retention requirements apply.

Use least privilege and get authorization from the organization responsible for any corporate or customer environment. Validate recommendations against current official documentation. Analysis results are not a guarantee of support, security or compliance.

GitHub Copilot in VS Code assisted with PowerShell, KQL, tests and documentation. Automated checks and human review serve different purposes. Maintainers are responsible for reviewing changes before publication. Use only organizational accounts and services approved for the data when using AI. Do not send corporate or customer data to personal accounts, unapproved tools or public repositories. See the [disclaimer](DISCLAIMER.md).

## Feedback and security

For bugs and suggestions, [open an issue](https://github.com/fabiotreze/AzureArcBRTips/issues) with sanitized reproduction steps. Include the project name, version or commit, execution/deployment method and error message, but no credentials or environment data.

For vulnerabilities, follow the [security policy](SECURITY.md); do not disclose them in public issues.

## License and citation

- **Code, scripts, workbook JSON and deployment templates:** [MIT](LICENSE).
- **Original standalone documentation:** [CC BY 4.0](LICENSE-DOCS). Text embedded in workbook JSON or templates follows the code license.
- Third-party materials and trademarks remain subject to their own terms. Repository licenses do not grant rights to them.

Suggested attribution: *AzureArcBRTips by Fabio Rodrigues Vieira Costa, https://github.com/fabiotreze/AzureArcBRTips*. Citation metadata is available in [CITATION.cff](CITATION.cff).

## Related project

[Arc Posture Review](https://github.com/fabiotreze/arc-posture-review) is a separate repository for point-in-time Azure Arc security assessments.
