#!/usr/bin/env bash
# Runs odin test for every package that contains *_test.odin files.
# New sim packages get tested automatically — no registration needed.
set -eu
cd "$(dirname "$0")/.."

test_dirs=$(find source -name '*_test.odin' -exec dirname {} \; | sort -u)
if [ -z "$test_dirs" ]; then
	echo "no test files found" >&2
	exit 1
fi

for dir in $test_dirs; do
	echo "== odin test $dir"
	odin test "$dir" -collection:game=source -collection:libs=libs -strict-style -vet
done
