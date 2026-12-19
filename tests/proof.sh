#!/usr/bin/env bash
# Run the real example, then check two deliberate mistakes in a private copy.
set -euo pipefail
umask 077
cd -P -- "$(dirname -- "$0")/.."
./demo.sh | cmp - <(printf 'Hello, Rattle!\n41 + 1 = 42\n')
case_dir=$(mktemp -d "$PWD/toolchain/source/rattle/proofcaseXXXXXXXX")
trap 'rm -rf -- "$case_dir"' EXIT
mkdir "$case_dir/src"
cp -R examples/hello/{BUILD.bazel,proofs} "$case_dir/"
target="//${case_dir##*/}:hello"

expect_rejection() {
    local reason=$1
    if ./demo.sh build "$target" >"$case_dir/report" 2>&1; then
        echo "Unexpected success for $reason" >&2
        exit 1
    fi
    if ! grep -F -- "$2" "$case_dir/report"; then
        cat "$case_dir/report" >&2
        echo "No expected diagnostic for $reason" >&2
        exit 1
    fi
    echo "PASS  $reason"
}

# Same result at 41. The postcondition fails only at 254.
sed 's/^    x + 1$/    let next = x + 1;\n    if next < 255 { next } else { x }/' \
    examples/hello/src/main.rt > "$case_dir/src/main.rt"
expect_rejection 'wrong result at 254' 'at `known.args.x` = `254`, `known.if-next-lt255.value` = `254`, `known.next.result` = `255`'

# Correct body, caller outside the precondition.
sed 's/increment(41)/increment(255)/' \
    examples/hello/src/main.rt > "$case_dir/src/main.rt"
expect_rejection 'out-of-domain call at 255' '⟦x < 255⟧ where x = 255'
