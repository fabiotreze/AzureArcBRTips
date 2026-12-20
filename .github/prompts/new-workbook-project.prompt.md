---
description: Add or update a workbook project end to end in AzureArcBRTips (files, docs EN/PT, template, catalog, validation)
agent: agent
---
You are working in the AzureArcBRTips repository. Follow `.github/copilot-instructions.md`. Do not commit or push.

Project: ${input:project:Folder name, e.g. arc-sql-payg-readiness}
Version: ${input:version:e.g. 2.3.0}
What changed (one line, English): ${input:change:Short summary}

Do the following, in order, and report each step:
1. Check that these exist and list any that are missing: `workbooks/${input:project}-workbook.json`, `workbooks/${input:project}/README.md`, `workbooks/${input:project}/README.pt-BR.md`, `workbooks/${input:project}/CHANGELOG.md`, `templates/${input:project}-azuredeploy.json`. For `azure-security-posture-and-exposure`, use its versioned names instead (see `.github/copilot-instructions.md`).
2. Do NOT edit the workbook JSON. If it needs a change, write a script and ask me to run it.
3. Add a top entry to `workbooks/${input:project}/CHANGELOG.md`: `## ${input:version} — <today, YYYY-MM-DD>`, the English bullet(s), then a `**Português:**` bullet. Update the "Current version" line in both project READMEs.
4. Update the project's row in both root catalogs and in the profile repository (add it if missing): "Last revision" = the new CHANGELOG date, no version number. Use the [catalog format and ordering](../instructions/docs.instructions.md) to keep the tables in sync.
5. Check every relative link in the project READMEs resolves to an existing file.
6. Print the exact commands I must run, from the repo root: create the branch `release/${input:project}-${input:version}`; regenerate the ARM template from the workbook; run `scripts/Test-ArcWorkbookQueries.ps1` with `-DryRun`, `-Language PT`, `-Language EN` and `-Burst` (posture: `scripts/Test-PosturePackage.Tests.ps1` and the exporter `-SelfTest` in both languages); then `git diff --stat`. The change reaches `main` only through a pull request with the **Offline workbook tests** check.
7. Re-check every preview feature the project lists ("Preview features" table and in-workbook labels) against Microsoft Learn and give the date checked.
8. Finish with the release-gate claim matrix and verdict (ready / ready with caveats / not ready; see `.github/copilot-instructions.md` rule 15), what is not verified, and the suggested commit message.
