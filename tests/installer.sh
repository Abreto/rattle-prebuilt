#!/usr/bin/env bash
# Run this with the two downloaded archives in one directory.
set -euo pipefail
umask 077
[[ $# == 1 ]] || { echo 'usage: tests/installer.sh DOWNLOAD_DIRECTORY' >&2; exit 2; }
dist=$(realpath -e -- "$1")
cd -P -- "$(dirname -- "$0")/.."
# shellcheck source=../scripts/upstream.sh
source ./scripts/upstream.sh
base=$(mktemp -d)
trap 'rm -rf -- "$base"' EXIT
for type in gz zst; do
    ./install.sh --archive "$dist/$asset.tar.$type" "$base/valid $type"
    rattle_check "$compiler_sha256" "$base/valid $type/rattle"
    test -s "$base/valid $type/notices/README.md"
done
diff -qr "$base/valid gz" "$base/valid zst"

reject() {
    local file=$1 dest=$2 why=$3
    if ./install.sh --archive "$file" "$dest" >"$base/log" 2>&1; then
        echo 'unexpected install success' >&2
        exit 1
    fi
    grep -Fq "$why" "$base/log" || { cat "$base/log" >&2; exit 1; }
}

head -c 4096 "$dist/$asset.tar.gz" > "$base/partial.tar.gz"
reject "$base/partial.tar.gz" "$base/partial" 'SHA-256 mismatch'
[[ ! -e $base/partial ]]
reject "$dist/$asset.tar.gz" "$base/valid gz" 'choose a new directory'
rattle_check "$compiler_sha256" "$base/valid gz/rattle"
ln -s "$base/missing" "$base/link"
reject "$dist/$asset.tar.gz" "$base/link" 'choose a new directory'
[[ -L $base/link && ! -e $base/missing ]]
echo 'PASS  gzip, zstd, truncated download, existing directory, dangling symlink'
