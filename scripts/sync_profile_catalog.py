"""Render the two profile catalogs from the AzureArcBRTips root catalogs."""

import argparse
from datetime import date
from pathlib import Path
import re


START = "<!-- catalog:start -->"
END = "<!-- catalog:end -->"
PUBLIC_ROOT = "https://github.com/fabiotreze/AzureArcBRTips/blob/main/"
SEPARATOR = "|---|---|---|---|---|"
EDITIONS = (
    ("README.en-US.md", "readme.md", "README.md",
     "| Resource | What it helps review | Note | Created | Last revision |"),
    ("README.md", "README.pt-BR.md", "README.pt-BR.md",
     "| Recurso | O que ajuda a revisar | Observação | Criado em | Última revisão |"),
)
GUIDE = re.compile(r".+\[([^\[\]]+)\]\((workbooks/([a-z0-9-]+)/[^()/]+\.md)\)")
REVISION = re.compile(r"\[(\d{4}-\d{2}-\d{2})\]\((workbooks/[a-z0-9-]+/CHANGELOG\.md)\)")
CHANGELOG = re.compile(r"^## \d+\.\d+\.\d+ — (\d{4}-\d{2}-\d{2})$", re.MULTILINE)


def marked_block(lines, path, required):
    starts = [i for i, line in enumerate(lines) if line.rstrip("\r\n") == START]
    ends = [i for i, line in enumerate(lines) if line.rstrip("\r\n") == END]
    if not starts and not ends and not required:
        return None
    if len(starts) != 1 or len(ends) != 1 or starts[0] >= ends[0]:
        raise ValueError(f"{path}: expected exactly one ordered catalog marker pair.")
    return starts[0], ends[0]


def read_source(root, source_name, guide_name, header):
    path = root / source_name
    lines = path.read_text(encoding="utf-8").splitlines()
    start, end = marked_block(lines, path, required=True)
    table = "\n".join(lines[start + 1:end]).strip().splitlines()
    if len(table) < 3 or table[:2] != [header, SEPARATOR]:
        raise ValueError(f"{path}: expected a nonempty catalog with the standard header.")

    metadata, rendered, seen = [], table[:2], set()
    for row in table[2:]:
        cells = [cell.strip() for cell in row.strip().strip("|").split("|")]
        if not row.startswith("|") or not row.endswith("|") or len(cells) != 5:
            raise ValueError(f"{path}: malformed catalog row: {row}")
        resource, _, _, created, revision = cells
        guide = GUIDE.fullmatch(resource)
        changelog = REVISION.fullmatch(revision)
        if not guide or not changelog:
            raise ValueError(f"{path}: expected relative guide and changelog links: {row}")
        name, guide_path, project = guide.groups()
        revised, history_path = changelog.groups()
        if guide_path != f"workbooks/{project}/{guide_name}" or history_path != f"workbooks/{project}/CHANGELOG.md":
            raise ValueError(f"{path}: mismatched project or language for {name}.")
        created_on, revised_on = date.fromisoformat(created), date.fromisoformat(revised)
        if (created_on.isoformat() != created or project in seen or created_on > revised_on
                or (metadata and revised_on > metadata[-1][3])):
            raise ValueError(f"{path}: duplicate project or invalid date order for {name}.")
        seen.add(project)
        if not (root / guide_path).is_file():
            raise ValueError(f"{path}: guide does not exist: {guide_path}")
        history = CHANGELOG.search((root / history_path).read_text(encoding="utf-8"))
        if not history or history[1] != revised:
            raise ValueError(f"{path}: last revision for {name} does not match its changelog.")
        metadata.append((project, name, created_on, revised_on))
        rendered.append(row.replace(f"]({guide_path})", f"]({PUBLIC_ROOT}{guide_path})")
                        .replace(f"]({history_path})", f"]({PUBLIC_ROOT}{history_path})"))
    return metadata, rendered


def render_profile(path, header, table):
    text = path.read_bytes().decode("utf-8")
    lines = text.splitlines(keepends=True)
    newline = "\r\n" if "\r\n" in text else "\n"
    block = marked_block(lines, path, required=False)
    replacement = [START, "", *table, "", END]
    if block:
        start, end = block
        return "".join(lines[:start]) + newline.join(replacement) + newline + "".join(lines[end + 1:])

    matches = [i for i, line in enumerate(lines) if line.rstrip("\r\n") == header]
    if len(matches) != 1:
        raise ValueError(f"{path}: expected one legacy catalog; add explicit catalog markers to adopt it.")
    start = matches[0]
    if start + 2 >= len(lines) or lines[start + 1].rstrip("\r\n") != SEPARATOR:
        raise ValueError(f"{path}: legacy catalog separator or rows missing.")
    end = start + 2
    while end < len(lines) and re.match(r"^\|.*\]\((?:https://github\.com/fabiotreze/AzureArcBRTips/blob/main/)?workbooks/", lines[end]):
        end += 1
    if end == start + 2 or (end < len(lines) and lines[end].startswith("|")):
        raise ValueError(f"{path}: ambiguous legacy catalog rows; add explicit catalog markers to adopt it.")
    return "".join(lines[:start]) + newline.join(replacement) + newline + "".join(lines[end:])


def render_catalogs(source_root, profile_root):
    sources = [read_source(source_root, source, guide, header)
               for source, _, guide, header in EDITIONS]
    if sources[0][0] != sources[1][0]:
        raise ValueError("English and Portuguese catalogs differ in projects, order, names or dates.")
    return {profile: render_profile(profile_root / profile, header, table)
            for (_, profile, _, header), (_, table) in zip(EDITIONS, sources)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-root", required=True, type=Path)
    parser.add_argument("--profile-root", required=True, type=Path)
    parser.add_argument("--output-dir", required=True, type=Path, help="New directory for the rendered files.")
    args = parser.parse_args()
    try:
        rendered = render_catalogs(args.source_root, args.profile_root)
        args.output_dir.mkdir()
        for name, content in rendered.items():
            with (args.output_dir / name).open("x", encoding="utf-8", newline="") as handle:
                handle.write(content)
            print(f"Rendered {name}")
    except (OSError, ValueError) as error:
        parser.exit(1, f"Catalog synchronization failed: {error}\n")


if __name__ == "__main__":
    main()
