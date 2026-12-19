#!/usr/bin/env bash
# Install one compiler into a NEW directory. Does not execute the download.
set -euo pipefail
umask 077
unset TAR_OPTIONS GZIP ZSTD_CLEVEL ZSTD_NBTHREADS
here=$(cd -P -- "$(dirname -- "$0")" && pwd)
# shellcheck source=scripts/upstream.sh
source "$here/scripts/upstream.sh"

usage() {
    echo 'Usage: ./install.sh [--archive FILE] [NEW_DIRECTORY]'
    echo 'Default: ./rattle-linux. For an upstream checkout use its rattle/build directory.'
}

archive=
if [[ ${1-} == --help || ${1-} == -h ]]; then usage; exit 0; fi
if [[ ${1-} == --archive ]]; then
    [[ $# -ge 2 && -n $2 ]] || rattle_die 'missing archive path'
    archive=$2
    shift 2
fi
[[ $# -le 1 && ${1-} != -* ]] || { usage >&2; exit 2; }
rattle_platform
rattle_require mktemp tar sha256sum mv
dest=${1-rattle-linux}
[[ -n $dest && ! -e $dest && ! -L $dest ]] || rattle_die "choose a new directory: $dest"
parent=$(dirname -- "$dest")
work=$(mktemp -d -- "$parent/.rattle-install.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/out"
if [[ -n $archive ]]; then
    [[ -f $archive ]] || rattle_die "missing file: $archive"
    cp -- "$archive" "$work/download"
    case $archive in
        *.tar.gz) suffix=gz ;;
        *.tar.zst) suffix=zst ;;
        *) rattle_die 'expected a .tar.gz or .tar.zst archive' ;;
    esac
else
    rattle_require curl
    if command -v zstd >/dev/null; then suffix=zst; else suffix=gz; fi
    curl -qfSL --proto '=https' --retry 3 --connect-timeout 20 \
        "https://github.com/Abreto/rattle-prebuilt/releases/download/$tag/$asset.tar.$suffix" \
        -o "$work/download"
fi
if [[ $suffix == zst ]]; then
    rattle_require zstd
    rattle_check fcec0b030477421eee3fcfed62a8ffec79705e6d007699c8fb0bc8937a4d7d55 "$work/download"
    zstd -dc -- "$work/download" | tar --no-same-owner -xf - -C "$work/out"
else
    rattle_require gzip
    rattle_check 5839afeabfed76712ef7ad3cb74ba0469b19f2681ea384dd570c9beedfcd43fc "$work/download"
    tar --no-same-owner -xzf "$work/download" -C "$work/out"
fi
rattle_check "$compiler_sha256" "$work/out/rattle"
[[ -x $work/out/rattle && -s $work/out/notices/README.md ]] || rattle_die 'incomplete package'
mv -Tn -- "$work/out" "$dest"
[[ ! -e $work/out ]] || rattle_die 'destination appeared during install'
printf 'Installed %s/rattle\nSHA-256  %s\n' "$dest" "$compiler_sha256"
