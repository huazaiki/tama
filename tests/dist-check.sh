#!/bin/sh
# Run separately after make dist so the packaged test suite never recurses.
set -eu
. ./tools/checksum.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
archive="$tmp/${1##*/}"
cp "$1" "$archive"
cp "$1.sha256" "$archive.sha256"
chmod u+w "$archive" "$archive.sha256"
# A matching checksum does not prove this is the intended release.
wrong=tama-0.3.0.tar.gz
cp "$1" "$tmp/$wrong"
(cd "$tmp" && archive_checksum "$wrong" > "$wrong.sha256")
if make dist-check DIST_ARCHIVE="$tmp/$wrong" >"$tmp/log" 2>&1; then
    exit 1
fi
grep -F "Version mismatch in $wrong" "$tmp/log"
sed "s/${archive##*/}/$wrong/" "$1.sha256" >"$archive.sha256"
if make dist-check DIST_ARCHIVE="$archive" >"$tmp/log" 2>&1; then
    exit 1
fi
grep -F 'SHA-256 mismatch' "$tmp/log"
cp "$1.sha256" "$archive.sha256"
printf 'damaged' >> "$archive"
if make dist-check DIST_ARCHIVE="$archive" >"$tmp/log" 2>&1; then
    exit 1
fi
grep -F 'SHA-256 mismatch' "$tmp/log"
cmp "$1.sha256" "$archive.sha256"
# Reject a bad source tree even with a matching checksum.
file=${archive##*/}
root=${file%.tar.gz}
reject_tree() {
    (
        cd "$tmp"
        COPYFILE_DISABLE=1 tar -czf "$file" "$root"
        archive_checksum "$file" > "$file.sha256"
    )
    if make dist-check DIST_ARCHIVE="$archive" >"$tmp/log" 2>&1; then
        echo "accepted an archive with $1" >&2
        exit 1
    fi
    grep -F "$1" "$tmp/log" || { cat "$tmp/log" >&2; exit 1; }
}
tar -xzf "$1" -C "$tmp"
tree=$tmp/$root
mkdir "$tree/build"
echo stale >"$tree/build/tama"
reject_tree 'unexpected build/'
rm "$tree/build/tama"
rmdir "$tree/build"
mv "$tree/CHANGELOG.zh-CN.md" "$tmp/saved"
reject_tree 'CHANGELOG.zh-CN.md'
mv "$tmp/saved" "$tree/CHANGELOG.zh-CN.md"
cp "$tree/README.md" "$tmp/original"
echo '[More help](missing.md)' >>"$tree/README.md"
reject_tree 'missing.md'
cp "$tmp/original" "$tree/README.md"
echo '[More help](README.zh-CN.md#missing-section)' >>"$tree/README.md"
reject_tree 'missing-section'
cp "$tmp/original" "$tree/README.md"
mkdir "$tree/tasks"
reject_tree 'unexpected tasks/'
if [ "${2:-}" != --negative-only ]; then
    make dist-check DIST_ARCHIVE="$1"
fi
