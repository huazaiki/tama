#!/bin/sh
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
expect_failure() {
    stage=$1
    shift
    if make check "$@" > "$tmp/log" 2>&1 || ! grep -Fx "$stage" "$tmp/log"; then
        cat "$tmp/log" >&2
        exit 1
    fi
}
make clean
expect_failure 'Checking compilation' CC=false
echo 'int broken(void) { int *p = 0; return *p; }' > "$tmp/bad.c"
expect_failure 'Static analysis' ANALYSIS_SOURCES="$tmp/bad.c"
make clean
make check
