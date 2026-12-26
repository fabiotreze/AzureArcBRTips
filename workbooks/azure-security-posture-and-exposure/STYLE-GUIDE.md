# Style Guide — Azure Security Posture and Exposure

Internal formatting standard for this workbook (not an official Microsoft guideline — none exists for Workbooks authoring; verified against 15 Microsoft Learn pages on 2026-12-26). Applies to every tab, in both languages.

## 1. Size budget (hard constraint)

Azure Workbooks have a ~2 MB saved-size limit (HTTP 413 above it) — [confirmed](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-limits#saved-size-limit). Current files: PT-BR 1.72 MB (82%), EN 1.76 MB (84%) — both already close to the ceiling.

- Measure the byte delta of every change (before vs. after) before applying it.
- Prefer modifying an existing item over duplicating one (e.g., don't clone a whole ARM query to add a filter; find a cheaper way first).
- Target staying below ~90% of the limit (~1.9 MB) with margin for future changes.

## 2. Numeric tiles (`visualization: "tiles"`, formatter 12 "Big Number")

- Always set explicit `min` and `max` in `formatOptions`. Without them, the bar scales relative to the other rows in the same render — a low value next to a high one becomes invisible.
- Use a gradient palette (`greenRed` when higher = worse, `redGreen` when higher = better), not a flat `"blue"`.
- `thresholdsGrid` with plain color names (`"orange"`, `"green"`) has **no visible effect** on this formatter — confirmed empirically. Don't use it here; use `min`/`max` + gradient palette instead.
- Pick `max` per metric based on observed values with headroom, not a single number copied across unrelated tiles.

## 3. Tile / query titles (`content.title`)

- Content: "what · short navigation" (e.g., `ver Seção → Painel`). Target ≤100 characters.
- Never embed dynamic selection state (`{SelX}`) or interaction instructions ("clique para limpar") in the title — move them to a separate markdown note below, conditionally visible on the selection parameter (pattern already used in `sel_iacusto`).

## 4. Separators

- `·` — neutral separator within the same sentence/title (dominant convention: 302 uses already in this workbook).
- `→` — navigation only ("ver Seção → Painel").
- `:` — label/code (`SE:01`) or value introduction ("Selecionado:").
- `—` (em dash) — don't use as a general separator (only 9 inconsistent uses found); replace with `·`.

## 5. Informative text (markdown notes, warnings)

- Target ≤500 characters per block. Longer than that: split into bullets or move to a dedicated section/tab (e.g., Referências) with a short pointer left behind.
- `Orientações = On` adds context to what's already visible — it should not double the amount of text on screen.

## 6. Bold

- Bold only the 1–3 key words of a sentence, never a whole title or sentence.

## Review checklist before any change is considered done

1. JSON changed + tested live in the portal.
2. Byte-size delta measured (Rule 1).
3. CHANGELOG updated (bilingual, version bump).
4. README / REFERENCE-MODEL / REFERENCES reviewed — updated if the change affects what they already claim.
5. ARM template resynced (when applicable).
6. Automated test suite green.
7. Commit + PR.
