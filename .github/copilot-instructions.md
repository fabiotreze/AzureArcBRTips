# Copilot instructions – AzureArcBRTips

Personal, independent repository (owner: Fabio Rodrigues Vieira Costa). It is **not** an official Microsoft product or documentation. Every user-facing document keeps that statement and links to `DISCLAIMER.md`.

## Repository model (follow it for every project)
Each project is a self-contained unit with the same layout:

```
workbooks/<project>-workbook.json            # English Azure Workbook (stable Gallery Template JSON path)
workbooks/<project>-workbook-pt-br.json      # independent Portuguese Gallery Template JSON
workbooks/<project>/README.md                # English guide
workbooks/<project>/README.pt-BR.md          # Portuguese (Brazil) guide
workbooks/<project>/CHANGELOG.md             # per-project versions (independent of the repo)
templates/<project>-azuredeploy.json         # ARM template embedding the workbook; opens in English ("Deploy to Azure" button of the English guide)
templates/<project>-pt-br-azuredeploy.json   # embeds the standalone Portuguese workbook (Portuguese guide only)
scripts/                                      # shared tooling (Test-ArcWorkbookQueries.ps1 and its offline mock tests Test-ArcWorkbookQueries.Tests.ps1, which must pass after any change to the harness; Test-ArcWorkbookContract.ps1 checks queries against public Microsoft metadata, with offline tests Test-ArcWorkbookContract.Tests.ps1)
README.md / README.en-US.md                  # root catalog in pt-BR (landing page) and English
```
Current projects (folder → single name): `arc-agent-support` → Azure Arc Connected Machine Agent Versions; `arc-sql-payg-readiness` → Azure Arc SQL Server PAYG Readiness; `arc-sql-resource-reconciliation` → Azure Arc SQL Resource Reconciliation; `azure-security-posture-and-exposure` → Azure Security Posture and Exposure.

The three Arc projects use the stable names above. `azure-security-posture-and-exposure` uses versioned names: `workbooks/azure-security-posture-and-exposure-workbook-v<version>-compact-<en-us|pt-br>.json`, `templates/azure-security-posture-and-exposure-v<version>-<en-us|pt-br>-azuredeploy.json` and `scripts/Export-AzureWorkbookData-v<version>.ps1`. Each release replaces the previous five artifacts on `main` and updates the exporter allowlist and `-Release` default. Old releases stay in Git history; supported historical JSONs may still be supplied with `-TemplatePath`.

## Rules that always apply
1. **Bilingual.** Every user-facing doc exists in English and Portuguese (pt-BR). Change one, change the other in the same commit.
2. **Independent versions.** A project version is not a repo version. The version appears only in: the "Current version" / "Versão atual" line of both project guides, `workbooks/<project>/CHANGELOG.md`, the editorial changelog or version parameter inside the workbook JSON, the ARM template `contentVersion` (`X.Y.Z.0`) and, for the posture project, the versioned file names. Update them together. Never put a version number in the root catalogs, the profile repository (fabiotreze/fabiotreze), video or media file names, or video content.
3. **Do not hand-edit workbook JSON** (90 KB to 1.9 MB). Change it with a script or ask for the change to be generated; never let a tool reformat or truncate it. Always validate it parses as JSON afterwards.
4. **The ARM template is generated from the workbook.** Embed each edition’s matching workbook JSON byte for byte in its own template. Keep existing English and Portuguese template paths, set `contentVersion` to `X.Y.Z.0`, and keep `workbookId` as `[newGuid()]`.
5. **Catalog.** One table, same rows in the root `README.md` (pt-BR), `README.en-US.md` and the profile repository (absolute `https://github.com/fabiotreze/AzureArcBRTips/blob/main/...` links there). Format and ordering: [docs instructions](instructions/docs.instructions.md).
6. **CHANGELOG.** H1 `# Changelog — {name}` and no preamble; `## X.Y.Z — YYYY-MM-DD` headings (em dash), newest first, the English bullet(s) and then a `**Português:**` bullet. The top heading stays within the first 8 lines (CI reads them); older entries are kept as they are.
7. **Files:** Use UTF-8 without BOM, except for the [SQL workbook semantic test](../scripts/Test-ArcSqlWorkbookSemantics.ps1), which uses a UTF-8 BOM to satisfy PSScriptAnalyzer for its localized fixtures. Use LF line endings. Keep `.gitattributes` unchanged so `*.json`, `*.ps1`, `*.md`, and `*.yml` stay LF in every working tree, as the exporter hashes the checked-out workbook files. Start Markdown tables after a blank line and use only relative links. Never include secrets, subscription IDs, tenant IDs, or tokens. Use placeholders in examples.
8. **Facts need a source.** Licensing, support and API statements must be checked against Microsoft Learn (or the cited script/CVE record) and linked. If something could not be verified, write "not verified" instead of asserting it. Do not copy Microsoft documentation text; summarize and link. Cite only generally available versions (for example the GA Microsoft cloud security benchmark); label preview content as preview or leave it out.
9. **Read-only by design.** Workbooks read through ARG, Logs, Metrics and reviewed ARM endpoints. `POST` is used only for read queries (Resource Graph, Logs or Cost Management), not changes. Never add actions that change customer resources.
10. **Never push.** Prepare commits locally; the owner pushes (account differences exist). Never change history that was already pushed.
11. **Dated facts.** Anything that can change (an API returning a version, support dates, prices) is written with "verified on <date>" and a source, never as a timeless statement.
12. **Describe overrides exactly as implemented.** `LatestOverride`, when filled, takes priority over every other source (it is not a maximum); banners, parameter descriptions, methodology text and READMEs must say so and tell the reader to update or clear it on each release.
13. **PowerShell safety.** `[regex]::Replace(input, pattern, replacement, 1)` treats `1` as RegexOptions.IgnoreCase, not a count; use `[regex]::new(pattern).Replace(input, replacement, 1)`. Scripts that rewrite files must back up first and say what they changed. Scripts and tests must not depend on the console encoding: compare accented text through the UTF-8 CSV or use ASCII tokens.
14. **Preview features.** When a panel, column, API version or table depends on a Microsoft feature that is in preview on the review date, label it in the workbook (panel title or info note) as "Preview (checked on YYYY-MM-DD)" / "Preview (verificado em YYYY-MM-DD)", list it in the guide's "Preview features" / "Recursos em preview" table with the Learn source, and re-check the status at every release (workbooks are static).
15. **Release gate.** Every project release ships a claim matrix (claim → where → evidence in code/test → official source checked that day or "not verified" → status: sustained / partially / not proven / incorrect → case that would break the promise → how the product handles it) and a verdict: ready / ready with caveats / not ready. Avoid or negate promise words: guarantee, ensures, proves, fixed/resolved, secure/compliant as a verdict, certifies, prioritizes, low risk, complete, deterministic, "official" for our own flow. Projects compute no own priority, score or risk and do not compare collections.

## Workbook design limits (learned in testing)
- Azure Resource Graph throttles at about **15 queries per 5 seconds per user**. Keep **≤ 8–10 ARG queries visible per tab**; hide inactive tabs with conditional visibility (hidden items do not run).
- Keep each query **≤ ~12,000 characters**; 15–17k character queries failed in the portal.
- **One navigation bar per Arc deployment.** Use one native `tabs` bar with literal labels in the edition’s language and `link` actions that set the hidden, writable `SelectedTab` directly. Each group reads that same state and starts with a localized current-section label. The fixed, hidden `Language` value gates translations only. Portal navigation, row fit and any overflow require real testing.
- Grids: set `rowLimit` explicitly (default 250); `tiles` stack vertically, so prefer compact tables for KPIs.
- Use ARG-supported KQL only (no `let`, limited `join`/`union`); every query must run in both languages.
- ARG limits (Microsoft Learn, "Understand the query language", checked 2026-11-12): at most 3 `join`/`union` in total (only one may be a cross-table join, unless all cross-table joins are Resources↔ResourceContainers); at most 3 `mv-expand`; `union` only inside one table or between Resources and ResourceContainers; a table cannot be the right side more than once (`DisallowedMaxNumberOfRemoteTables`). `policyresources` and `resourcechanges` cannot be combined with each other in a `union` (portal error `UnsupportedRemoteTableScenario`): use one query each.

## Visual and text standard
Owner-approved on 2026-12-20 for every workbook; `scripts/Test-WorkbookStandard.Tests.ps1` checks it offline (palette exceptions in `scripts/WorkbookStandard.Allowlist.json`).
- **Names** (same in PT and EN: `workbookDisplayName`, workbook header, guide H1, `# Changelog — {name}`, catalogs, `DISCLAIMER.md`): Azure Security Posture and Exposure · Azure Arc Connected Machine Agent Versions · Azure Arc SQL Server PAYG Readiness · Azure Arc SQL Resource Reconciliation.
- **AI notice** (exact text; always-visible workbook footer, top of each guide, `DISCLAIMER.md` item 9, root READMEs, profile). EN: "Created with AI assistance; AI-generated content may be inaccurate. Review the results before you share or use them. Whoever uses the results is responsible for analyzing them and for where and how they are used." PT: "Conteúdo criado com assistência de IA; o conteúdo gerado por IA pode conter imprecisões. Revise os resultados antes de compartilhar ou usar. A análise dos resultados, o destino e a forma de uso são responsabilidade de quem os utiliza."
- **Independence** (footer, guides, root docs): "Independent project, not affiliated with or endorsed by Microsoft." / "Projeto independente, não afiliado nem endossado pela Microsoft."
- **Ideal**: "Ideal = initial reference for review; confirm in the Microsoft Learn documentation before deciding." / "Ideal = referência inicial para revisão; confirme na documentação do Microsoft Learn antes de decidir." Column headers "(ideal: …)" are allowed.
- **Icons** (official names, text always next to the icon): `success` = matches the ideal or expected state; `warning` = differs from the ideal; `info` = recorded fact; `critical`/`error` = error or failure reported by the source; `unknown` = no data, not visible or no permission. Native severity: Critical/High `critical`, Medium `warning`, Low `info`. No own scale: no 🔴🟠🟢, `PriorityNum`, numeric icons 1–4, `Sev*` on our own labels or emoji as status.
- **Colors**: red/orange bars and heatmaps only for counts of findings or failures reported by the source or items outside the ideal (listed in the allowlist); inventory, cost and volume are blue; no green bars; tiles blue.
- **Selection**: every grid that exports a parameter has the "▸" column (formatter 18 `Blank` "▸ {0}"), the title "select a row (▸) to…" / "clique numa linha (▸) para…", and child panels say what is selected and how to clear it.
- **Language**: Arc editions have one language per deployment, one visible global control group, no language switch and no links to the other edition. The root catalog may offer a choice before deployment. Paired runs are for QA coverage only.
- **Guidance** Off/On (type 10, default Off): long texts only with On; with Off, 1–2 lines per tab; descriptions ("i") on visible parameters.
- **Header** (1 line): "{Name} · read-only queries · scope: {selected subscriptions} · permissions: Reader". **Footer** (2 lines, always visible): independence · [disclaimer] · [guide] · [history] + AI notice. **History** in the workbook: last 5 versions (version, date, 1 sentence) + link to the CHANGELOG.
- **Templates**: Each Arc guide points only to its own independent template: `templates/<project>-azuredeploy.json` for English or `templates/<project>-pt-br-azuredeploy.json` for Portuguese. Posture keeps one versioned template per language.
- **Guides**: 12 sections in this order: what it answers · quick path · tabs · requirements and permissions · deployment/import · interpretation · optional steps (if any) · preview features · validation performed · official documentation · limits · notice, AI use and attributions. At most 1,500 words; AI notice at the top; version line in the first 12 lines; Portuguese Learn links without `/en-us/`; "Preview (checked on YYYY-MM-DD)" or "No preview items (checked on YYYY-MM-DD)"; MCSB v1, with v2 in preview (never "GA").
- Own short legal notice (do not copy Microsoft text); never translate strings compared by exporters, Excel or prompts; no Microsoft architecture icons embedded in workbooks.

## Lessons learned (evidence discipline)
- Never assume a table, property or value. Confirm it on Microsoft Learn, the REST spec, the SDK reference or Azure Policy aliases (`Get-AzPolicyAlias`) and record the source and date. If it cannot be confirmed, keep it UNVERIFIED and defer to Microsoft support; do not state it as fact.
- Third-party scripts and community sites (for example AzAdvertizer) are leads, not sources; label them as such.
- Inspect workbook queries by parsing the JSON per query name, not with raw-text regex: `resources | where` also matches inside `advisorresources | where`.
- Mock tests do not prove KQL semantics or ARG limits; real tenant runs and portal clicks do. Say what remains unverified.
- Do not retract or assert a claim based on one tenant: say how many scopes and records were observed.
- Classification rules come from the Microsoft catalog (Learn, REST specs, official queries). The test tenant only validates query structure, field types and execution failures; never present its sample size as a limit or as the basis of a rule. If a branch has no data in the tenant, force the condition in a test copy of the query to check the output. Example: the SQL extension health definition is in Learn "Troubleshoot Azure extension for SQL Server".
- Extension health: never trust the first token of a status message (a SQL agent `Healthy` can carry a failed plugin). Classify from the whole message, test the rules on real captured text, and state that the rules come from observed messages, not a Microsoft catalog.
- `instanceView.status` of Arc extensions has only `level`, `code` and `message`: there is no date in Azure Resource Graph. Show a date only when the extension writes it in its message, and say it is the last report, not the start of the problem.
- Harness: `-FilterCombos` takes `None|OneFactor|Full|Subsets` (`Full` ran for over 25 minutes without finishing; use `OneFactor`), and `-Subscriptions` is required or global parameters stay unresolved.

## Definition of done for any workbook change
1. JSON parses; no undefined `{Parameter}` references.
2. For Arc only, `scripts/Test-ArcWorkbookQueries.ps1` passes `-DryRun` per edition, then `-Burst` in an authorized Azure scope. The harness is not a Posture data-source validator. An occasional `OK_AFTER_429` is acceptable; failures are not.
3. Imported in the portal (Advanced Editor), tabs and buttons clicked in PT and EN.
4. Version, changelogs, READMEs (EN/PT), template and catalog updated (rules 2, 4, 5, 6).
5. Posture project: `scripts/Test-PosturePackage.Tests.ps1` and the exporter `-SelfTest -Language pt-br` and `en-us` pass offline. Every project: `scripts/Test-WorkbookStandard.Tests.ps1` passes offline.
6. Commit message: imperative, English, mentions project and version, e.g. `Update SQL PAYG readiness workbook to v2.3.0 (...)`.

## Branches and pull requests
- Branch names: `release/<project>-<version>` (e.g. `release/arc-sql-payg-readiness-2.5.4`) for a project release; `docs/<topic>` for documentation-only changes.
- Change `main` only through a pull request that passes the **Offline workbook tests** check; squash merge, then delete the branch (the owner can enable GitHub "Automatically delete head branches").

## GitHub CI

The [workbook CI workflow](workflows/workbook-ci.yml) runs on pull requests to `main` and on pushes to `main`: the offline query, contract and SQL PAYG snapshot suites (three Arc projects), `Test-PosturePackage.Tests.ps1`, `Test-WorkbookStandard.Tests.ps1` (visual and text standard, four projects) and the posture exporter `-SelfTest` in both languages (expected `183 passed, 0 failed`; update `POSTURE_SELFTEST_EXPECTED` in the workflow when the exporter changes its number of checks). The **Offline workbook tests** check uses mock data and does not connect to Azure or deploy resources. Continue to follow the live and portal validation requirements above.

## How to answer in this repo
- Reply in the language of the file or of the user's message (Portuguese for pt-BR files).
- Be concise and structured: what changed, why, how it was validated, what remains unverified.
- Before editing, list the files you will touch. After editing, list what to run to validate.
- Ask before: deleting files, renaming projects, changing the layout above, or touching `LICENSE`, `LICENSE-DOCS`, `DISCLAIMER.md`, `SECURITY.md`.

See also: `.github/instructions/*.instructions.md` (path-specific rules) and `.github/prompts/new-workbook-project.prompt.md` (step by step for a new project).
