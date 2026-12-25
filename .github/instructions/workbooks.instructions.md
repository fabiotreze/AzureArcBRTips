---
applyTo: "workbooks/*.json,templates/*.json"
---
# Workbook and template files

- These files are **generated or script-edited**, never hand-edited or reformatted by an assistant. If a change is requested, produce a script (PowerShell 7 or Python) that edits the JSON by structure (parse, change, write back) and prints a summary of what changed.
- After any edit: confirm the file parses as JSON, that it is UTF-8 without BOM, and that no `{Parameter}` is referenced without being defined.
- Do not shorten, reorder or "clean up" queries. Query changes need a reason, a test result and a changelog line.
- Arc workbooks: one independent edition per deployment. Each edition JSON keeps only its own language's text, parameter and footer items (no hidden items gated to the other language); the fixed, hidden `Language` value still gates the edition's own items and language-aware query labels. Use one visible global parameter block and one native `tabs` bar in the edition's language. Each `linkTarget: parameter` action writes its `subTarget` to `cellValue: SelectedTab`; the groups read the same hidden type-1 parameter, initialized with `value` and `defaultValue` (no criteria). No language switch, bilingual labels or links to the other edition. The posture project has one compact workbook per language (`-compact-en-us.json`, `-compact-pt-br.json`) and no `Language` parameter.
- Label anything that depends on a Microsoft preview feature or a `-preview` api-version: "Preview (checked on YYYY-MM-DD)" / "Preview (verificado em YYYY-MM-DD)" in the panel title or an info note (rule 14 of `.github/copilot-instructions.md`).
- Follow the "Visual and text standard" of `.github/copilot-instructions.md` (names, icons, palettes, ▸ marker, Guidance, header/footer with the AI and independence notices, history of the last 5 versions). Red/orange palettes need an entry in `scripts/WorkbookStandard.Allowlist.json`.
- Never put subscription IDs, tenant IDs, resource IDs or tokens in a workbook default value.
- A workbook change is not finished until: the editorial changelog (or the posture `VersaoWorkbook` and `ChangeLog` parameters) inside the workbook, `workbooks/<project>/CHANGELOG.md`, the "Current version" line in both READMEs, and the templates (`templates/<project>-azuredeploy.json` and `templates/<project>-pt-br-azuredeploy.json`; posture: `templates/azure-security-posture-and-exposure-v<version>-<en-us|pt-br>-azuredeploy.json`) are updated (embed the matching edition JSON; set contentVersion to `X.Y.Z.0`; workbookId stays [newGuid()]).
- Posture: any change to a compact workbook changes its SHA-256; update the exporter allowlist (hash of the LF file as stored in Git) in the same change. Keep each template below 2,000,000 bytes.
- Arc validation (run from the repo root; replace the placeholders):
  `./scripts/Test-ArcWorkbookQueries.ps1 -WorkbookPath <workbook.json> -DryRun`
  then, only with authorization, use `-Subscriptions <subscription-id> -Burst` without `-DryRun`. Test each edition independently. The Arc harness does not emulate the Posture workbook's data sources.
  Every project (offline): `./scripts/Test-WorkbookStandard.Tests.ps1`.
  Posture (offline): `./scripts/Test-PosturePackage.Tests.ps1`, then the exporter `-SelfTest -Language pt-br` and `-SelfTest -Language en-us` (must end with `0 failed`).
