"""Verify the offline documentation in the current extracted source tree."""

import re
import sys
from pathlib import Path


for excluded in (Path("build"), Path("tasks")):
    if excluded.exists() or excluded.is_symlink():
        sys.exit(f"unexpected {excluded}/ in source tree")

version = sys.argv[1]
required = [
    "LICENSE", "resources/README.md",
    "completions/_tama", "completions/tama.bash", "completions/tama.fish",
    "completions/bash.md", "completions/zsh.md", "completions/fish.md",
]
for guide in ("README", "DEVELOPMENT", "CHANGELOG", f"docs/releases/v{version}"):
    required.extend((f"{guide}.md", f"{guide}.zh-CN.md"))

for name in required:
    path = Path(name)
    if not path.is_file() or path.is_symlink() or not path.stat().st_size:
        sys.exit(f"Missing or invalid file: {path}")


def markdown(path):
    # The guides use triple-backtick examples, including a sample attachment.
    fenced = False
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("```"):
            fenced = not fenced
        elif not fenced:
            yield line


def anchors(path):
    for line in markdown(path):
        if line.startswith("#"):
            title = line.lstrip("# ").lower()
            yield re.sub(r"[^\w -]", "", title).replace(" ", "-")


root = Path.cwd()
for path in map(Path, required):
    if path.suffix != ".md":
        continue
    for line in markdown(path):
        for link in re.findall(r"\]\(([^)]*)\)", line):
            filename, _, anchor = link.partition("#")
            target = (path.parent / filename).resolve() if filename else path.resolve()
            if (root not in target.parents or not target.is_file()
                    or (anchor and anchor not in anchors(target))):
                sys.exit(f"Broken link: {path} -> {link}")
