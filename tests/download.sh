#!/usr/bin/env bash
# Offline tests for retry logic. curl is local to this test process.
set -euo pipefail
umask 077
cd -P -- "$(dirname -- "$0")/.."
# shellcheck source=../scripts/upstream.sh
source ./scripts/upstream.sh
tempdir=$(mktemp -d)
trap 'rm -rf -- "$tempdir"' EXIT
sample="$tempdir/target"

curl() {
    local can_resume=no out=''
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --output) out=$2; shift ;;
            --continue-at) [[ $2 == - ]] && can_resume=yes; shift ;;
        esac
        shift
    done
    [[ $can_resume == yes && $out == "$sample" ]] || exit 90
    calls=$((calls+1))
    case "$mode:$calls" in
        resume:1|no_range:1) printf 'abc' > "$out"; return 18 ;;
        resume:2) [[ $(< "$out") == abc ]] || exit 91; printf 'def' >> "$out" ;;
        no_range:2) [[ $(< "$out") == abc ]] || exit 92; return 33 ;;
        no_range:3) [[ ! -s $out ]] || exit 93; printf 'abcdef' > "$out" ;;
        stalled:*) return 28 ;;
        local_error:*) return 23 ;;
        *) exit 94 ;;
    esac
}

for mode in resume no_range; do
    calls=0
    rattle_download 'https://example.invalid/archive' "$sample"
    [[ $(< "$sample") == abcdef ]]
done
for mode in stalled local_error; do
    calls=0
    if rattle_download 'https://example.invalid/archive' "$sample"; then exit 95; else status=$?; fi
    if [[ $mode == stalled ]]; then
        [[ $calls == 4 && $status == 28 ]]
    else
        [[ $calls == 1 && $status == 23 ]]
    fi
done
echo 'PASS  resume, refused range, retry limit, local write error'
