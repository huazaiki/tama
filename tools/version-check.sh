#!/bin/sh
# Run in a freshly built source tree with an independent release expectation.
set -eu
version=$1
prefix=$2
mismatch() {
    echo "Version mismatch in $1 (expected $version)" >&2
    exit 1
}

for guide in DEVELOPMENT.md DEVELOPMENT.zh-CN.md; do
    awk -F '[`[:space:]]+' -v tag="v$version" -v archive="tama-$version.tar.gz" '
        /^## Verifying .* for release$/ || /^## .* 发布验收$/ {
            heading = 1
            if (($2 == "Verifying" ? $3 : $2) != tag) bad = 1
        }
        {
            for (i = 1; i <= NF; i++) {
                if ($i ~ /^build\/tama-/) {
                    build = 1
                    if ($i != "build/" archive) bad = 1
                }
                if ($i == "附注标签" || ($i == "tag" && $(i-1) == "annotated")) {
                    label = 1
                    if ($(i+1) != tag) bad = 1
                }
                if ($i == "tests/release-check.sh") {
                    test_path = 1
                    if ($(i+1) != "/path/to/" archive) bad = 1
                }
                if ($i ~ /^DIST_ARCHIVE=\/path\/to\/tama-/) {
                    example = 1
                    if ($i != "DIST_ARCHIVE=/path/to/" archive) bad = 1
                }
            }
        }
        END { exit bad || !build || !example || !heading || !label || !test_path }
    ' "$guide" || mismatch "$guide"
done

manifest=$prefix/share/tama/install.manifest
awk -v expected="version=$version" '
    /^version=/ { count++; if ($0 != expected) bad = 1 }
    END { exit bad || count != 1 }
' "$manifest" || mismatch "$manifest"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
printf 'tama %s\n' "$version" >"$tmp/expected"
for program in build/tama "$prefix/bin/tama"; do
    "$program" --version >"$tmp/out" 2>"$tmp/err" &&
        cmp -s "$tmp/expected" "$tmp/out" && test ! -s "$tmp/err" ||
        mismatch "$program"
done
