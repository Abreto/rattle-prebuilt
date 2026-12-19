#!/usr/bin/env bash
# Produce byte-stable archives with GNU tar, gzip and zstd.
set -euo pipefail
umask 077
export LC_ALL=C
unset TAR_OPTIONS GZIP ZSTD_CLEVEL ZSTD_NBTHREADS
here=$(cd -P -- "$(dirname -- "$0")" && pwd)
# shellcheck source=upstream.sh
source "$here/upstream.sh"

[[ $# == 2 ]] || rattle_die 'usage: scripts/package.sh CHECKOUT NEW_OUTPUT_DIRECTORY'
rattle_require git realpath sha256sum cmp tar gzip zstd sort xargs
root=$(realpath -e -- "$1")
[[ $(git -C "$root" rev-parse HEAD) == "$revision" ]] || rattle_die 'wrong source commit'
git -C "$root" diff --exit-code HEAD -- >/dev/null || rattle_die 'changed upstream sources'
epoch=$(git -C "$root" show -s --format=%ct HEAD)
build=$root/rattle/build
rattle_check "$compiler_sha256" "$build/rattle"
cmp "$build/stage4/rattle" "$build/stage5/rattle"
cmp "$build/stage5/rattle" "$build/rattle"
[[ -d $build/notices && ! -L $build/notices ]] || rattle_die 'missing upstream notices'
[[ -z $(find "$build/notices" ! -type f ! -type d -print -quit) ]] || rattle_die 'unexpected file in notices'
notices_hash=$(cd "$build/notices" && find . -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum)
[[ ${notices_hash%% *} == b152f3696a11d6e02e9458491ca4c6ad75fa39fc8b09d1ba4d8dd16e044fcf23 ]] || rattle_die 'review changed license set'
mkdir -- "$2"
cd -- "$2"
work=$(mktemp -d .package.XXXXXXXX)
trap 'rm -rf -- "$work"' EXIT
install -m 755 "$build/rattle" "$work/rattle"
cp -R -- "$build/notices" "$work/notices"
install -m 644 "$root/LICENSE" "$root/NOTICE" "$work/notices/"
cat > "$work/BUILD-INFO.txt" <<EOF
Unofficial Rattle compiler, x86-64 Linux with AVX2
https://github.com/Abreto/rattle-prebuilt/releases/tag/$tag
Upstream https://github.com/anthropics/rattle/commit/$revision
Bootstrap ./bootstrap.sh from the unmodified rattle directory
Rust nightly-2026-08-15, target x86_64-unknown-linux-musl
SHA-256 $compiler_sha256  rattle
See notices/README.md and notices/NOTICE. Keep notices/ with the executable.
Research preview. The compiler executable itself is unverified.
EOF
# Normalize files individually. A private build directory may have a 077 umask.
find "$work/notices" -type d -exec chmod 755 {} +
find "$work/notices" -type f -exec chmod 644 {} +
chmod 644 "$work/BUILD-INFO.txt"
tar --format=gnu --sort=name --mtime="@$epoch" --owner=0 --group=0 --numeric-owner \
    --hard-dereference -C "$work" -cf - BUILD-INFO.txt notices rattle > "$work/archive.tar"
zstd -q -19 -T1 -c "$work/archive.tar" > "$asset.tar.zst"
gzip -9n -c "$work/archive.tar" > "$asset.tar.gz"
sha256sum "$asset.tar.gz" "$asset.tar.zst" > SHA256SUMS
sha256sum --check SHA256SUMS
