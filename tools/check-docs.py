"""Verify source archive contents and offline documentation."""

import os
import re
import sys
import tarfile
from pathlib import Path


version = sys.argv[1]
required = [
    "Makefile", "LICENSE", "resources/README.md",
    "completions/_tama", "completions/tama.bash", "completions/tama.fish",
    "completions/bash.md", "completions/zsh.md", "completions/fish.md",
]
# Keep the inventory independent of the files present in the candidate.
required.extend(f"src/{name}.{suffix}" for name in (
    "cli", "document", "editor", "install", "store", "task", "terminal"
) for suffix in ("c", "h"))
required.extend(("src/main.c", "src/uninstall.c", "tools/install.c", "tools/check-docs.py"))
required.extend(f"tools/{name}.sh" for name in (
    "checksum", "dist", "dist-check", "release-check", "run-tests", "test-check", "upgrade-check", "version-check",
))
required.extend(f"tests/{name}.sh" for name in (
    "dist", "dist-check", "release-check", "upgrade-check", "version-check",
))
required.extend(f"tests/test_{name}.sh" for name in (
    "bash", "color", "completion", "diagnostics", "edit", "feedback", "fish", "help",
    "init", "install", "json", "ls", "new", "new_id", "options", "paths", "protection",
    "readonly", "report", "show", "status", "uninstall", "uninstall_rollback", "version",
    "write_failure", "zsh",
))
for guide in ("README", "DEVELOPMENT", "CHANGELOG", f"docs/releases/v{version}"):
    required.extend((f"{guide}.md", f"{guide}.zh-CN.md"))

# Reject extra roots, links and local artifacts before unpacking a trusted archive.
if len(sys.argv) == 3:
    prefix = f"tama-{version}"
    files = {f"{prefix}/{name}" for name in required}
    directories = {str(parent) for name in files for parent in Path(name).parents}
    directories.remove(".")
    with tarfile.open(sys.argv[2], "r:gz") as archive:
        for entry in archive:
            allowed = directories if entry.isdir() else files
            if entry.name not in allowed or not (entry.isdir() or entry.isfile()):
                name = entry.name.partition("/")[2] if entry.name.startswith(prefix + "/") else entry.name
                suffix = "/" if entry.isdir() else ""
                sys.exit(f"unexpected {name}{suffix} in source archive")
            allowed.remove(entry.name)
        archive.extractall()
    os.chdir(prefix)

for excluded in (Path("build"), Path("tasks")):
    if excluded.exists() or excluded.is_symlink():
        sys.exit(f"unexpected {excluded}/ in source tree")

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
