#!/usr/bin/env bash
# Change only the specifications. Use a private copy for both experiments.
set -euo pipefail
umask 077
cd -P -- "$(dirname -- "$0")/.."

run_answer() {
    local actual
    actual=$(./demo.sh run "$1")
    [[ $actual == 'answer = 42' ]] || { echo "Unexpected output: $actual" >&2; exit 1; }
    printf '%s\n' "$actual"
}

echo '1. Exact guarantee, exact claim'
run_answer //learn/contract
case_dir=$(mktemp -d "$PWD/toolchain/source/rattle/contractcaseXXXXXXXX")
trap 'rm -rf -- "$case_dir"' EXIT
mkdir "$case_dir/src"
cp -R examples/contract/{BUILD.bazel,proofs} "$case_dir/"
target="//${case_dir##*/}:contract"
source_file=examples/contract/src/main.rt
copy="$case_dir/src/main.rt"
report="$case_dir/report"

echo '2. Weaker guarantee, same exact claim'
sed 's/ensures { result ≡ x + 1 }/ensures { x < result }/' "$source_file" > "$copy"
if ./demo.sh build "$target" >"$report" 2>&1; then
    echo 'Unexpected success with a weaker guarantee' >&2
    exit 1
fi
for phrase in '⟦result ≡ 42⟧ where result = increment.result' '`known.increment.result`' '= `43`'; do
    grep -Fq -- "$phrase" "$report" || { cat "$report" >&2; exit 1; }
done
grep -F '⟦result ≡ 42⟧ where result = increment.result' "$report"
echo 'The contract admits 43. The caller cannot prove 42.'

echo '3. Weaker guarantee, weaker claim'
sed -e 's/ensures { result ≡ x + 1 }/ensures { x < result }/' \
    -e 's/ensures { result ≡ 42 }/ensures { 41 < result }/' "$source_file" > "$copy"
run_answer "$target"
