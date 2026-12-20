# Copilot instructions – AzureArcBRTips

Personal, independent repository (owner: Fabio Rodrigues Vieira Costa). It is **not** an official Microsoft product or documentation. Every user-facing document keeps that statement and links to `DISCLAIMER.md`.

## Repository model (follow it for every project)
Each project is a self-contained unit with the same layout:

```
workbooks/<project>-workbook.json            # the Azure Workbook (Gallery Template JSON)
workbooks/<project>/README.md                # English guide
workbooks/<project>/README.pt-BR.md          # Portuguese (Brazil) guide
workbooks/<project>/CHANGELOG.md             # per-project versions (independent of the repo)
templates/<project>-azuredeploy.json         # ARM template embedding the workbook ("Deploy to Azure" button)
scripts/                                      # shared tooling (Test-ArcWorkbookQueries.ps1 and its offline mock tests Test-ArcWorkbookQueries.Tests.ps1, which must pass after any change to the harness; Test-ArcWorkbookContract.ps1 checks queries against public Microsoft metadata, with offline tests Test-ArcWorkbookContract.Tests.ps1)
README.md / README.en-US.md                  # root catalog in pt-BR (landing page) and English
```
Current projects: `arc-agent-support` (Connected Machine agent compliance), `arc-sql-payg-readiness` (SQL Server enabled by Azure Arc – PAYG readiness), `arc-sql-resource-reconciliation` (SQL resource relationship and metadata exceptions) and `azure-security-posture-and-exposure` (security posture and exposure).

The three Arc projects use the stable names above. `azure-security-posture-and-exposure` uses versioned names: `workbooks/azure-security-posture-and-exposure-workbook-v<version>-compact-<en-us|pt-br>.json`, `templates/azure-security-posture-and-exposure-v<version>-<en-us|pt-br>-azuredeploy.json` and `scripts/Export-AzureWorkbookData-v<version>.ps1`. Each release renames them and updates the exporter allowlist and `-Release` default; kept by owner decision; revisit at a future major change.

## Rules that always apply
1. **Bilingual.** Every user-facing doc exists in English and Portuguese (pt-BR). Change one, change the other in the same commit.
2. **Independent versions.** A project version is not a repo version. The version appears only in: the "Current version" / "Versão atual" line of both project guides, `workbooks/<project>/CHANGELOG.md`, the editorial changelog or version parameter inside the workbook JSON, the ARM template `contentVersion` (`X.Y.Z.0`) and, for the posture project, the versioned file names. Update them together. Never put a version number in the root catalogs, the profile repository (fabiotreze/fabiotreze), video or media file names, or video content.
3. **Do not hand-edit workbook JSON** (90 KB to 1.9 MB). Change it with a script or ask for the change to be generated; never let a tool reformat or truncate it. Always validate it parses as JSON afterwards.
4. **The ARM template is generated from the workbook.** After any workbook change, regenerate `templates/<project>-azuredeploy.json` (clone the existing template, replace `serializedData`; set contentVersion to `X.Y.Z.0`; workbookId stays [newGuid()]) and commit both together.
5. **Catalog.** One table, same rows in the root `README.md` (pt-BR), `README.en-US.md` and the profile repository (absolute `https://github.com/fabiotreze/AzureArcBRTips/blob/main/...` links there). Format and ordering: [docs instructions](instructions/docs.instructions.md).
6. **CHANGELOG.** Every project uses `## X.Y.Z — YYYY-MM-DD` headings (em dash), newest first, the English bullet(s) and then a `**Português:**` bullet. Keep any preamble short so the top heading stays within the first 8 lines (CI reads them).
7. **Files:** UTF-8 without BOM; LF line endings (`.gitattributes` keeps `*.json`, `*.ps1`, `*.md`, `*.yml` as LF in every working tree; do not change it, the exporter hashes the workbook files as checked out); Markdown tables start after a blank line; relative links only; no secrets, subscription IDs, tenant IDs or tokens anywhere (examples use placeholders).
8. **Facts need a source.** Licensing, support and API statements must be checked against Microsoft Learn (or the cited script/CVE record) and linked. If something could not be verified, write "not verified" instead of asserting it. Do not copy Microsoft documentation text; summarize and link. Cite only generally available versions (for example the GA Microsoft cloud security benchmark); label preview content as preview or leave it out.
9. **Read-only by design.** Workbooks only read (Azure Resource Graph / ARM GET). Never add actions that change customer resources.
10. **Never push.** Prepare commits locally; the owner pushes (account differences exist). Never change history that was already pushed.
11. **Dated facts.** Anything that can change (an API returning a version, support dates, prices) is written with "verified on <date>" and a source, never as a timeless statement.
12. **Describe overrides exactly as implemented.** `LatestOverride`, when filled, takes priority over every other source (it is not a maximum); banners, parameter descriptions, methodology text and READMEs must say so and tell the reader to update or clear it on each release.
13. **PowerShell safety.** `[regex]::Replace(input, pattern, replacement, 1)` treats `1` as RegexOptions.IgnoreCase, not a count; use `[regex]::new(pattern).Replace(input, replacement, 1)`. Scripts that rewrite files must back up first and say what they changed. Scripts and tests must not depend on the console encoding: compare accented text through the UTF-8 CSV or use ASCII tokens.
14. **Preview features.** When a panel, column, API version or table depends on a Microsoft feature that is in preview on the review date, label it in the workbook (panel title or info note) as "Preview (checked on YYYY-MM-DD)" / "Preview (verificado em YYYY-MM-DD)", list it in the guide's "Preview features" / "Recursos em preview" table with the Learn source, and re-check the status at every release (workbooks are static).
15. **Release gate.** Every project release ships a claim matrix (claim → where → evidence in code/test → official source checked that day or "not verified" → status: sustained / partially / not proven / incorrect → case that would break the promise → how the product handles it) and a verdict: ready / ready with caveats / not ready. Avoid or negate promise words: guarantee, ensures, proves, fixed/resolved, secure/compliant as a verdict, certifies, prioritizes, low risk, complete, deterministic, "official" for our own flow. Projects compute no own priority, score or risk and do not compare collections.

## Workbook design limits (learned in testing)
- Azure Resource Graph throttles at about **15 queries per 5 seconds per user**. Keep **≤ 8–10 ARG queries visible per tab**; hide inactive tabs with conditional visibility (hidden items do not run).
- Keep each query **≤ ~12,000 characters**; 15–17k character queries failed in the portal.
- One bilingual tab bar ("EN / PT" labels) driven by a single parameter. Two tab bars break navigation. `linkLabel` does not resolve `{parameters}` in the portal (the braces are shown literally), so labels cannot follow `Language`; tested 2026-11-13 and reverted.
- Grids: set `rowLimit` explicitly (default 250); `tiles` stack vertically, so prefer compact tables for KPIs.
- Use ARG-supported KQL only (no `let`, limited `join`/`union`); every query must run in both languages.
- ARG limits (Microsoft Learn, "Understand the query language", checked 2026-11-12): at most 3 `join`/`union` in total (only one may be a cross-table join, unless all cross-table joins are Resources↔ResourceContainers); at most 3 `mv-expand`; `union` only inside one table or between Resources and ResourceContainers; a table cannot be the right side more than once (`DisallowedMaxNumberOfRemoteTables`). `policyresources` and `resourcechanges` cannot be combined with each other in a `union` (portal error `UnsupportedRemoteTableScenario`): use one query each.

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
2. `scripts/Test-ArcWorkbookQueries.ps1` passes: `-DryRun`, `-Language PT`, `-Language EN`, `-Burst` (an occasional `OK_AFTER_429` is acceptable; failures are not).
3. Imported in the portal (Advanced Editor), tabs and buttons clicked in PT and EN.
4. Version, changelogs, READMEs (EN/PT), template and catalog updated (rules 2, 4, 5, 6).
5. Posture project: `scripts/Test-PosturePackage.Tests.ps1` and the exporter `-SelfTest -Language pt-br` and `en-us` pass offline.
6. Commit message: imperative, English, mentions project and version, e.g. `Update SQL PAYG readiness workbook to v2.3.0 (...)`.

## Branches and pull requests
- Branch names: `release/<project>-<version>` (e.g. `release/arc-sql-payg-readiness-2.5.4`) for a project release; `docs/<topic>` for documentation-only changes.
- Change `main` only through a pull request that passes the **Offline workbook tests** check; squash merge, then delete the branch (the owner can enable GitHub "Automatically delete head branches").

## GitHub CI

The [workbook CI workflow](workflows/workbook-ci.yml) runs on pull requests to `main` and on pushes to `main`: the offline query, contract and SQL PAYG snapshot suites (three Arc projects), `Test-PosturePackage.Tests.ps1` and the posture exporter `-SelfTest` in both languages (expected `147 passed, 0 failed`; update `POSTURE_SELFTEST_EXPECTED` in the workflow when the exporter changes its number of checks). The **Offline workbook tests** check uses mock data and does not connect to Azure or deploy resources. Continue to follow the live and portal validation requirements above.

## How to answer in this repo
- Reply in the language of the file or of the user's message (Portuguese for pt-BR files).
- Be concise and structured: what changed, why, how it was validated, what remains unverified.
- Before editing, list the files you will touch. After editing, list what to run to validate.
- Ask before: deleting files, renaming projects, changing the layout above, or touching `LICENSE`, `LICENSE-DOCS`, `DISCLAIMER.md`, `SECURITY.md`.

See also: `.github/instructions/*.instructions.md` (path-specific rules) and `.github/prompts/new-workbook-project.prompt.md` (step by step for a new project).
