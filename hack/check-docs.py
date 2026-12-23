#!/usr/bin/env python3
# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause-Clear
"""Check the documentation that is published to GitHub Pages.

The docs/ directory is copied to the gh-pages branch, where GitHub Pages renders
the Markdown with Jekyll. This script checks that:

- every file in docs/ has the license header,
- no page uses Liquid syntax, which Jekyll would try to render,
- the docs and READMEs do not refer to internal hosts,
- relative links in docs/ point to files and headings inside docs/,
- each manifest that a page shows matches its file in docs/.

A page shows a manifest with a marker comment followed by a code block:

    <!-- manifest: manifests/example.yaml -->
    ```yaml
    ```

Run with --fix to rewrite these code blocks from the manifest files.
"""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
HEADER = "Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries."
SPDX = "SPDX-License-Identifier: BSD-3-Clause-Clear"
INTERNAL = re.compile(r"docker-registry\.qualcomm\.com|github\.qualcomm\.com|cloudnativestack|qranium")
LIQUID = re.compile(r"\{\{|\{%")
LINK = re.compile(r"\]\(([^)\s]+)\)")
HEADING = re.compile(r"^#{1,6}\s+(.*?)\s*$")
FENCE = re.compile(r"^```")
MANIFEST = re.compile(r"^<!-- manifest: (\S+) -->$")


def slug(heading):
    text = re.sub(r"[^\w\- ]", "", heading.lower())
    return text.replace(" ", "-")


def headings(path):
    anchors, in_code = set(), False
    for line in path.read_text().splitlines():
        if FENCE.match(line):
            in_code = not in_code
        elif not in_code and (m := HEADING.match(line)):
            anchors.add(slug(m.group(1)))
    return anchors


def manifest_body(path):
    lines = path.read_text().splitlines()
    while lines and lines[0].startswith("#"):
        lines.pop(0)
    return lines


def sync_manifests(page, fix):
    errors, out, lines, i = [], [], page.read_text().splitlines(), 0
    rel = page.relative_to(ROOT)
    while i < len(lines):
        out.append(lines[i])
        m = MANIFEST.match(lines[i])
        i += 1
        if not m:
            continue
        target = page.parent / m.group(1)
        if not target.is_file():
            errors.append(f"{rel}: manifest {m.group(1)} not found")
            continue
        if i >= len(lines) or lines[i] != "```yaml":
            errors.append(f"{rel}: manifest {m.group(1)} is not followed by a yaml code block")
            continue
        end = i + 1
        while end < len(lines) and lines[end] != "```":
            end += 1
        want = manifest_body(target)
        if lines[i + 1:end] != want:
            errors.append(f"{rel}: code block differs from {m.group(1)}; run {sys.argv[0]} --fix")
        out += ["```yaml", *want, "```"]
        i = end + 1
    if fix:
        page.write_text("\n".join(out) + "\n")
        return []
    return errors


def check_links(page):
    errors, in_code = [], False
    for n, line in enumerate(page.read_text().splitlines(), 1):
        if FENCE.match(line):
            in_code = not in_code
        if in_code:
            continue
        for link in LINK.findall(line):
            if re.match(r"[a-z]+:", link):
                continue
            path, _, anchor = link.partition("#")
            target = (page.parent / path).resolve() if path else page
            where = f"{page.relative_to(ROOT)}:{n}: {link}"
            if not target.is_relative_to(DOCS):
                errors.append(f"{where}: link leaves docs/, use an absolute URL")
            elif not target.exists():
                errors.append(f"{where}: target not found")
            elif anchor and target.suffix == ".md" and anchor not in headings(target):
                errors.append(f"{where}: heading #{anchor} not found")
    return errors


def main():
    fix = "--fix" in sys.argv[1:]
    errors = []
    for path in sorted(p for p in DOCS.rglob("*") if p.is_file()):
        text = path.read_text()
        rel = path.relative_to(ROOT)
        if HEADER not in text or SPDX not in text:
            errors.append(f"{rel}: missing license header")
        if path.suffix == ".md":
            if LIQUID.search(text):
                errors.append(f"{rel}: Liquid syntax ({{{{ or {{%) breaks the GitHub Pages build")
            errors += sync_manifests(path, fix)
            errors += check_links(path)
    for path in [ROOT / "README.md", *ROOT.glob("charts/*/README.md"), *DOCS.rglob("*")]:
        if path.is_file() and INTERNAL.search(path.read_text()):
            errors.append(f"{path.relative_to(ROOT)}: refers to an internal host")
    for error in errors:
        print(error, file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
