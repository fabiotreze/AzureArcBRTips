---
applyTo: "workbooks/*.json,templates/*.json"
---
# Workbook and template files

- These files are **generated or script-edited**, never hand-edited or reformatted by an assistant. If a change is requested, produce a script (PowerShell 7 or Python) that edits the JSON by structure (parse, change, write back) and prints a summary of what changed.
- After any edit: confirm the file parses as JSON, that it is UTF-8 without BOM, and that no `{Parameter}` is referenced without being defined.
- Do not shorten, reorder or "clean up" queries. Query changes need a reason, a test result and a changelog line.
- Arc workbooks: keep every item that depends on a language behind `Language` conditional visibility; keep one bilingual tab bar. The posture project has one compact workbook per language (`-compact-en-us.json`, `-compact-pt-br.json`) and no `Language` parameter.
- Label anything that depends on a Microsoft preview feature or a `-preview` api-version: "Preview (checked on YYYY-MM-DD)" / "Preview (verificado em YYYY-MM-DD)" in the panel title or an info note (rule 14 of `.github/copilot-instructions.md`).
- Never put subscription IDs, tenant IDs, resource IDs or tokens in a workbook default value.
- A workbook change is not finished until: the editorial changelog (or the posture `VersaoWorkbook` and `ChangeLog` parameters) inside the workbook, `workbooks/<project>/CHANGELOG.md`, the "Current version" line in both READMEs, and the template (`templates/<project>-azuredeploy.json`; posture: `templates/azure-security-posture-and-exposure-v<version>-<en-us|pt-br>-azuredeploy.json`) are updated (regenerate the template from the workbook; set contentVersion to `X.Y.Z.0`; workbookId stays [newGuid()]).
- Posture: any change to a compact workbook changes its SHA-256; update the exporter allowlist (hash of the LF file as stored in Git) in the same change. Keep each template below 2,000,000 bytes.
- Validation commands (run from the repo root; replace the placeholders):
  `./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath <workbook.json> -Subscriptions <subscription-id> -DryRun`
  then `-Language PT`, `-Language EN`, and `-Burst`.
  Posture (offline): `./scripts/Test-PosturePackage.Tests.ps1`, then the exporter `-SelfTest -Language pt-br` and `-SelfTest -Language en-us` (must end with `0 failed`).
