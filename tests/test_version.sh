#!/bin/sh
set -eu

tama=$1
workdir=$(mktemp -d)
cd "$workdir"
trap 'rm -f stdout stderr; rmdir "$workdir"' EXIT

"$tama" --version >stdout 2>stderr
printf 'tama 0.3.0\n' | diff -u - stdout
test ! -s stderr
test ! -e tasks

check_usage_error() {
    status=0
    "$tama" "$@" >stdout 2>stderr || status=$?
    test "$status" -eq 2
    test ! -s stdout
    test -s stderr
}

check_usage_error --version extra
check_usage_error --unknown
echo "PASS: version and invalid arguments"
