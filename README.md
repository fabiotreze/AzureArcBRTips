# AzureArcBRTips

[![Code: MIT](https://img.shields.io/badge/code-MIT-blue.svg)](LICENSE)
[![Docs: CC BY 4.0](https://img.shields.io/badge/docs-CC%20BY%204.0-EF9421.svg)](LICENSE-DOCS)

**English** · [Português](README.pt-BR.md)

**Projects and practical guidance for Azure Arc.** The current catalog contains Azure Monitor workbooks. Future topics can be published as standalone guides or automations. Each project explains its purpose, prerequisites, usage and limits.

> Personal, independent project by Fabio Rodrigues Vieira Costa. It does not represent Microsoft or the author's employer and has no institutional endorsement. It is not official Microsoft software or documentation. Read the [disclaimer](DISCLAIMER.md) before use.

## Responsible use of AI

GitHub Copilot in VS Code assisted with PowerShell, KQL, tests and documentation. Any optional use of AI when running a project is described in its guide.

- **Maintainers** are responsible for reviewing changes before publication. Automated checks do not replace human review.
- **Users** are responsible for checking results against official sources and testing outside production before acting on them.
- **Data protection:** Keep exports, reports and screenshots with environment data private. Before processing that data with AI, confirm authorization and use only organizational accounts and services approved for that data. Do not share credentials with AI tools or send corporate or customer data through personal accounts, public repositories or unapproved services.

## Project catalog

| Project | Current version | Purpose | Documentation |
|---|---|---|---|
| Arc Agent Support Workbook | 5.3.3 | Agent version comparison, automatic upgrade evidence, Advisor, Policy and extension diagnostics. Configuration Manager inventory is distinguished from agent telemetry | [English](workbooks/arc-agent-support/README.md) · [Português](workbooks/arc-agent-support/README.pt-BR.md) · [Changelog](workbooks/arc-agent-support/CHANGELOG.md) |
| SQL Server enabled by Azure Arc PAYG Readiness Workbook | 2.5.3 | PAYG readiness, license type, ESU, CSP consent and connectivity review for SQL Server enabled by Azure Arc | [English](workbooks/arc-sql-payg-readiness/README.md) · [Português](workbooks/arc-sql-payg-readiness/README.pt-BR.md) · [Changelog](workbooks/arc-sql-payg-readiness/CHANGELOG.md) |
| Azure Arc SQL Resource Reconciliation Workbook | 1.2.12 | Technical exceptions in SQL resource relationships, Arc connectivity and SQL extension health, FCI/AG projections and license metadata; candidates require direct provider validation | [English](workbooks/arc-sql-resource-reconciliation/README.md) · [Português](workbooks/arc-sql-resource-reconciliation/README.pt-BR.md) · [Changelog](workbooks/arc-sql-resource-reconciliation/CHANGELOG.md) |
| Azure — Security Posture and Exposure | 1.0.2 | Review Azure inventory, security posture, exposure signals and telemetry coverage across selected subscriptions. Optional PowerShell export and Excel Copilot verification plan. | [English](workbooks/azure-security-posture-and-exposure/README.md) · [Português](workbooks/azure-security-posture-and-exposure/README.pt-BR.md) · [Changelog](workbooks/azure-security-posture-and-exposure/CHANGELOG.md) |

Versions apply to individual projects. Each changelog describes what changed in that project.

## Get started

1. Choose a project from the catalog.
2. Read its guide for prerequisites, permissions, read/write effects, limitations and validation steps.
3. Review any code or deployment templates before use.
4. Test outside production and assess Azure costs and organizational policies.

Workbook queries read Azure data. Saving or deploying a workbook creates or updates a workbook resource. Check each project guide for import options and what its scripts and other artifacts read or write.

## Repository

| Path | Purpose |
|---|---|
| [workbooks/](workbooks/) | Azure Monitor workbook JSON and project-specific guides and changelogs |
| [scripts/](scripts/) | Scripts for validation, automation or other project tasks |
| [templates/](templates/) | Azure resource deployment templates |
| Root documentation | Repository overview, licenses, disclaimer and security policy |

Directories group files by artifact type. Start at the project guide in the catalog to find its files, permissions and limitations. Earlier versions remain in Git history and the project changelog.

### Validation and optional snapshots

- The [query harness](scripts/Test-ArcWorkbookQueries.ps1) tests workbook execution. The [contract checker](scripts/Test-ArcWorkbookContract.ps1) verifies public metadata, and the [semantic fixtures](scripts/Test-ArcAgentSemantics.ps1) test the agent workbook's KQL behavior. They cover different failure modes. The PowerShell mock suites run without access to Azure.
- The [snapshot exporter](scripts/Export-ArcSqlPaygSnapshot.ps1) and [offline comparator](scripts/Compare-ArcSqlPaygSnapshot.ps1) are optional for PAYG before/after comparisons. Workbooks do not depend on these scripts or their generated files.

## Privacy and safe use

Exports, snapshots and test reports can contain machine names, resource IDs and other operational data. Keep them in approved private storage. The default generated output locations are excluded by [.gitignore](.gitignore). Review any custom output path and discard generated files after use unless approved audit or retention requirements apply.

Use least privilege and get authorization from the organization responsible for any corporate or customer environment. Validate recommendations against current official documentation. Analysis results are not a guarantee of support, security or compliance.

## Feedback and security

For bugs and suggestions, [open an issue](https://github.com/fabiotreze/AzureArcBRTips/issues) with sanitized reproduction steps. Include the project name, version or commit, execution/deployment method and error message, but no credentials or environment data.

For vulnerabilities, follow the [security policy](SECURITY.md); do not disclose them in public issues.

## Licenses

- **Code, scripts, workbook JSON and deployment templates:** [MIT](LICENSE).
- **Original standalone documentation:** [CC BY 4.0](LICENSE-DOCS). Text embedded in workbook JSON or templates follows the code license.
- Third-party materials and trademarks remain subject to their own terms. Repository licenses do not grant rights to them.
