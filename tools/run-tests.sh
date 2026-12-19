#!/bin/sh
set -eu
platform=$1
build=$2
tama=$3
shift 3
passed=0
failed=0
skipped=0
blocked=0
for script do
    name=${script##*/}
    code=0
    output=$(sh "$script" "$tama") || code=$?
    if [ "$code" = 0 ]; then
        printf 'PASS [%s] %s\n' "$build" "$name"
        passed=$((passed + 1))
    elif [ "$code" = 77 ] && [ -n "$output" ]; then
        printf 'SKIP [%s] %s: %s\n' "$build" "$name" "$output"
        skipped=$((skipped + 1))
        if [ "${TEST_STRICT:-0}" = 1 ] && [ "$platform:$name" != Darwin:test_fish.sh ]; then
            printf 'Required test skipped: %s\n' "$name" >&2
            blocked=1
        fi
    else
        printf 'FAIL [%s] %s (exit %d)\n' "$build" "$name" "$code"
        if [ -n "$output" ]; then printf '%s\n' "$output" >&2; fi
        failed=$((failed + 1))
    fi
done
printf 'SUMMARY [%s] PASS=%d FAIL=%d SKIP=%d\n' "$build" "$passed" "$failed" "$skipped"
test "$failed" = 0 && test "$blocked" = 0
