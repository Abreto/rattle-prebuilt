#!/usr/bin/env bash
# Bootstrap in an unused directory. No prebuilt Rattle, Bazel or sudo required.
set -euo pipefail
umask 077
here=$(cd -P -- "$(dirname -- "$0")" && pwd)
# shellcheck source=upstream.sh
source "$here/upstream.sh"

[[ $# == 1 ]] || rattle_die 'usage: scripts/reproduce.sh NEW_DIRECTORY'
rattle_platform
rattle_require git rustup cargo rustc gcc sha256sum cmp diff realpath awk sed find nproc
dest=$(realpath -m -- "$1")
[[ $dest =~ ^/[a-zA-Z0-9_./+-]+$ ]] || rattle_die 'use a simple path without spaces'
[[ ! -e $dest && ! -L $1 ]] || rattle_die 'destination already exists'
mkdir -- "$dest"
cd -- "$dest"
mkdir tmp
export TMPDIR="$dest/tmp"
export RUSTUP_HOME="$dest/rustup" CARGO_HOME="$dest/cargo"
export JOBS=${JOBS:-12} CARGO_BUILD_JOBS=${CARGO_BUILD_JOBS:-12}
[[ $JOBS =~ ^[1-9][0-9]*$ && $CARGO_BUILD_JOBS =~ ^[1-9][0-9]*$ ]] || rattle_die 'invalid job count'
unset RUSTUP_TOOLCHAIN RUSTC RUSTC_WORKSPACE_WRAPPER RUN_UNDER X86_MODEL

rattle_checkout "$dest/source"
cd source/antt
rustup toolchain install nightly-2026-08-15 --no-self-update --profile minimal \
    --component rustfmt,clippy --target x86_64-unknown-linux-musl
rustc --version
cargo --version
cd ../rattle
date -u
./bootstrap.sh
cmp build/stage4/rattle build/stage5/rattle
cmp build/stage5/rattle build/rattle
rattle_check "$compiler_sha256" build/rattle
sha256sum build/rattle
date -u
printf 'Compiler matches. Collecting upstream licenses and notices.\n'
(cd .. && "$here/notices.sh")
printf 'Compiler and notices ready in %s/build\n' "$PWD"
