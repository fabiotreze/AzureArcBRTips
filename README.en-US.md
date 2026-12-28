# AzureArcBRTips

[![Code: MIT](https://img.shields.io/badge/code-MIT-blue.svg)](LICENSE)
[![Docs: CC BY 4.0](https://img.shields.io/badge/docs-CC%20BY%204.0-EF9421.svg)](LICENSE-DOCS)

[Português (Brasil)](README.md) · **English**

A collection of Azure and Azure Arc workbooks, scripts, deployment templates and practical guides.

> Independent project, not affiliated with or endorsed by Microsoft. Personal collection by Fabio Rodrigues Vieira Costa; it does not represent the author's employer and is not official Microsoft software or documentation. Read the [disclaimer](DISCLAIMER.md) before use.

## Responsible use of AI

> Created with AI assistance; AI-generated content may be inaccurate. Review the results before you share or use them. Whoever uses the results is responsible for analyzing them and for where and how they are used.

Any optional use of AI when running a project is described in its guide. Automated checks do not replace review: check results against official sources and test outside production before acting on them.

- **Data protection:** Keep exports, reports and screenshots with environment data private. Before processing that data with AI, confirm authorization and use only organizational accounts and services approved for that data. Do not share credentials with AI tools or send corporate or customer data through personal accounts, public repositories or unapproved services.

## Project catalog

Projects are listed by last revision, newest first. **Created** is the date of the project's first commit. **Last revision** is the date of the newest changelog entry and links to it.

<!-- catalog:start -->

| Resource | What it helps review | Note | Created | Last revision |
|---|---|---|---|---|
| 🛡️ [Azure Security Posture and Exposure](workbooks/azure-security-posture-and-exposure/README.md) | Inventory, posture and exposure signals, and telemetry coverage | Optional PowerShell export and Copilot in Excel workflow to prepare a verification plan. | 2026-12-17 | [2026-12-28](workbooks/azure-security-posture-and-exposure/CHANGELOG.md) |
| 🔗 [Azure Arc SQL Resource Reconciliation](workbooks/arc-sql-resource-reconciliation/README.md) | Relationships, connectivity, extension health and licensing metadata | Confirm discrepancies at the source. | 2026-11-07 | [2026-12-28](workbooks/arc-sql-resource-reconciliation/CHANGELOG.md) |
| 💳 [Azure Arc SQL Server PAYG Readiness](workbooks/arc-sql-payg-readiness/README.md) | Licensing, ESU, CSP consent and connectivity | Does not determine license entitlement or billing. | 2026-11-02 | [2026-12-28](workbooks/arc-sql-payg-readiness/CHANGELOG.md) |
| 🔄 [Azure Arc Connected Machine Agent Versions](workbooks/arc-agent-support/README.md) | Agent versions, automatic upgrades, Azure Advisor, Azure Policy and extensions | Version comparisons do not determine support. Configuration Manager inventory is separate from agent telemetry. | 2026-02-27 | [2026-12-28](workbooks/arc-agent-support/CHANGELOG.md) |

<!-- catalog:end -->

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

### Profile catalog synchronization

The [workflow](.github/workflows/sync-profile-catalog.yml) uses the catalogs on `main` as the source for both [profile](https://github.com/fabiotreze/fabiotreze) READMEs. It changes only the tables, converts links to absolute URLs and can recognize the existing table to insert markers on the first sync.

1. Install a GitHub App only on the profile repository with **Contents: Read and write**. In AzureArcBRTips, set `PROFILE_SYNC_APP_ID` (variable) and `PROFILE_SYNC_APP_PRIVATE_KEY` (secret) in Actions settings.
2. Once the workflow is on `main`, run **Sync profile catalog** with `publish` unchecked and inspect the diff. A preview does not use the key or write to the profile.
3. Set `PROFILE_SYNC_ENABLED=true` (variable) and run with `publish` checked for the first write. Future catalog changes on `main` sync automatically. Remove the variable or set it to `false` to return to preview mode.

### Validation and optional snapshots

- **Azure Arc workbooks** (Azure Arc Connected Machine Agent Versions, Azure Arc SQL Server PAYG Readiness and Azure Arc SQL Resource Reconciliation): the [query harness](scripts/Test-ArcWorkbookQueries.ps1) runs the queries in Azure, the [contract checker](scripts/Test-ArcWorkbookContract.ps1) compares the fields used with Microsoft public metadata, and the [semantic fixtures](scripts/Test-ArcAgentSemantics.ps1) test the agent workbook's KQL in Azure Resource Graph. The `*.Tests.ps1` suites use mocks, without access to Azure, to test the harness, the contract checker, the snapshot scripts and the invariants of the three workbooks.
- **Azure Security Posture and Exposure:** the [package suite](scripts/Test-PosturePackage.Tests.ps1) checks templates, versions, reviewed hashes and deployment buttons without access to Azure. The exporter has its own offline self-test (`-SelfTest`), described in the project guide.
- **Visual and text standard:** the [standard suite](scripts/Test-WorkbookStandard.Tests.ps1) checks the four workbooks (PT and EN) without access to Azure: icons, palettes, the ▸ marker, AI and independence notices, names, versions and templates.
- **CI:** the [workflow](.github/workflows/workbook-ci.yml) runs the offline suites and the exporter self-test on every pull request to `main` and every push to `main`. Live Azure and portal validation remains manual.
- **PAYG snapshots (optional):** the [snapshot exporter](scripts/Export-ArcSqlPaygSnapshot.ps1) and [offline comparator](scripts/Compare-ArcSqlPaygSnapshot.ps1) support before/after comparisons. Workbooks do not depend on these scripts or their generated files.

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
