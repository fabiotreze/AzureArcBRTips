---
applyTo: "**/*.md"
---
# Documentation files (Markdown)

- Every user-facing doc has an English file and a Portuguese (pt-BR) twin with the same structure. Edit both in the same change.
- The root `README.md` is the Brazilian Portuguese landing page; the English version is `README.en-US.md`. List Portuguese first in both language selectors. There is no root `README.pt-BR.md` (removed); do not recreate it or link to it. Project folders keep their own `README.pt-BR.md`.
- Project READMEs keep this order: title · personal/unofficial notice linking `DISCLAIMER.md` · version/languages/mode line (`**Current version: X.Y.Z**` / `**Versão atual: X.Y.Z**`, within the first 12 lines; CI reads it) · language and changelog links · Deploy to Azure button · what it answers · quick path · tabs · requirements · import · validation performed · official documentation · known limits.
- The "Deploy to Azure" button uses the raw GitHub URL of the project's template in `templates/`, URL-encoded, with `https://aka.ms/deploytoazurebutton`, in the same form as the existing projects. Each language guide points to the template of its language when the project has one per language.
- `CHANGELOG.md` (every project): `## X.Y.Z — YYYY-MM-DD` headings (em dash), newest first; under each, the English bullet(s) and then a `- **Português:** ...` bullet (more Portuguese bullets may follow). Keep the preamble short: the top heading must be within the first 8 lines. State "No query changed" when true.
- **Project catalog** (root `README.md`, `README.en-US.md` and the profile repository fabiotreze/fabiotreze `readme.md` / `README.pt-BR.md`): one table, same rows and order everywhere.
  - Columns: `Recurso | O que ajuda a revisar | Observação | Criado em | Última revisão` (pt-BR) and `Resource | What it helps review | Note | Created | Last revision` (English).
  - Resource: icon + linked name of the guide in the page's language (🛡️ posture, 🔄 agent support, 💳 PAYG readiness, 🔗 SQL reconciliation; pick a new icon for a new project). No link to the other language: the selector at the top covers it.
  - Created: date of the project's first commit (`YYYY-MM-DD`, plain text). Last revision: date of the newest CHANGELOG entry, linked to that `CHANGELOG.md`.
  - Order: last revision, newest first; same date: the most recently published project first.
  - Never a version number in the catalogs or the profile. The profile uses absolute `https://github.com/fabiotreze/AzureArcBRTips/blob/main/...` links.
- The version number appears only in the project guide header, its CHANGELOG, the workbook (editorial changelog or version parameter), the ARM `contentVersion` and, for the posture project, its versioned file names. Never in catalogs, the profile, video or media file names, or video content.
- Claims about licensing, billing, support dates or APIs must link the official Microsoft Learn page (or the script / CVE record) and say "not verified" when unconfirmed. Summarize; do not paste Microsoft text. Cite only generally available versions of frameworks (for example the GA Microsoft cloud security benchmark), never preview content as if it were GA.
- **Preview features:** a panel, column, API version or table that depends on a Microsoft feature in preview on the review date is labeled in the workbook ("Preview (checked on YYYY-MM-DD)" / "Preview (verificado em YYYY-MM-DD)") and listed in the guide's "Preview features" / "Recursos em preview" table (item · what depends on it · Learn source · checked on). Re-check every row at each release.
- **Release gate:** each project release ships a claim matrix (claim → where → evidence in code/test → official source checked that day or "not verified" → sustained / partially / not proven / incorrect → case that would break the promise → how the product handles it) and a verdict (ready / ready with caveats / not ready). Avoid or negate promise words: guarantee, ensures, proves, fixed/resolved, secure/compliant as a verdict, certifies, prioritizes, low risk, complete, deterministic, "official" for our own flow. Projects compute no own priority, score or risk and do not compare collections.
- Do not include secrets, subscription or tenant IDs, internal URLs or customer names. Use placeholders such as `<subscription-id>`.
- Tone: neutral, precise, no marketing language; numbers that are estimates are labeled as estimates.
