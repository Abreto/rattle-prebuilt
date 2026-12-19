#!/usr/bin/env bash
# Set up a project-local upstream checkout once, then pass arguments to Bazel.
set -euo pipefail
umask 077
cd -P -- "$(dirname -- "$0")"
# shellcheck source=scripts/upstream.sh
source ./scripts/upstream.sh
rattle_platform
rattle_require git gcc g++ curl sha256sum
[[ $PWD != *' '* ]] || rattle_die 'Bazel needs a workspace path without spaces'
if [[ ! -e toolchain ]]; then
    if [[ ! -e rattle-linux ]]; then ./install.sh >&2; fi
    rattle_check "$compiler_sha256" rattle-linux/rattle
    [[ -s rattle-linux/notices/README.md ]] || rattle_die 'missing compiler notices'
    stage=$(mktemp -d .toolchain.XXXXXXXX)
    trap 'rm -rf -- "$stage"' EXIT
    mkdir "$stage/work"
    if [[ -n ${RATTLE_BAZEL:-} ]]; then
        cp -- "$RATTLE_BAZEL" "$stage/work/bazel"
    else
        url="https://releases.bazel.build/$bazel_version/release/bazel-$bazel_version-linux-x86_64"
        curl -qfSL --proto '=https' --retry 3 --connect-timeout 20 -o "$stage/work/bazel" "$url"
    fi
    rattle_check "$bazel_sha256" "$stage/work/bazel"
    chmod 700 "$stage/work/bazel"
    rattle_checkout "$stage/work/source"
    cp -R rattle-linux "$stage/work/source/rattle/build"
    ln -s ../../../examples "$stage/work/source/rattle/learn"
    mkdir "$stage/work/cache"
    mv -Tn -- "$stage/work" toolchain
    [[ ! -e $stage/work ]] || rattle_die 'another setup is in progress'
    rmdir "$stage"
    trap - EXIT
fi

tools=$PWD/toolchain
rattle_check "$bazel_sha256" "$tools/bazel"
rattle_check "$compiler_sha256" "$tools/source/rattle/build/rattle"
cd "$tools/source/rattle"
[[ $(git rev-parse HEAD) == "$revision" ]] || rattle_die 'unexpected Rattle commit'
if [[ $# == 0 ]]; then set -- run //learn/hello; fi
export XDG_CACHE_HOME="$tools/cache"
exec "$tools/bazel" --batch --nosystem_rc --nohome_rc --output_user_root="$tools/cache/bazel" "$@"
