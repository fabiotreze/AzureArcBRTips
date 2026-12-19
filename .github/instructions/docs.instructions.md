---
applyTo: "**/*.md"
---
# Documentation files (Markdown)

- Every user-facing doc has an English file and a Portuguese (pt-BR) twin with the same structure. Edit both in the same change.
- The root `README.md` is the Brazilian Portuguese landing page. Keep the English version in `README.en-US.md` and list Portuguese first in both language selectors. Keep the old `README.pt-BR.md` as a compatibility page with links to the Portuguese README.
- Project READMEs keep this order: title · personal/unofficial notice linking `DISCLAIMER.md` · version/languages/mode line · language and changelog links · Deploy to Azure button · what it answers · quick path · tabs · requirements · import · validation performed · official documentation · known limits.
- The "Deploy to Azure" button uses the raw GitHub URL of `templates/<project>-azuredeploy.json`, URL-encoded, with `https://aka.ms/deploytoazurebutton`, in the same form as the existing projects.
- `CHANGELOG.md`: newest first. Follow the format already used in that project (table or `## <version> - <yyyy-mm-dd>` headings); new projects use headings with short bullets. State "No query changed" when true.
- List projects only in the **Project catalog** table in each root README (`Resource | What it helps review | Note` in English). Use one row per project. Link the resource name to the guide in the README's language, link `vX.Y.Z (YYYY-MM-DD)` to the changelog, and include a link to the other language.
- Keep both catalogs in the same order, newest release or update first. Use the date in the latest changelog entry, or its publication date on `main` if the entry is undated. For the same date, list the most recently published project first. When projects are published together, sort by project directory name.
- Claims about licensing, billing, support dates or APIs must link the official Microsoft Learn page (or the script / CVE record) and say "not verified" when unconfirmed. Summarize; do not paste Microsoft text.
- Do not include secrets, subscription or tenant IDs, internal URLs or customer names. Use placeholders such as `<subscription-id>`.
- Tone: neutral, precise, no marketing language; numbers that are estimates are labeled as estimates.
