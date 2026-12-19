# shellcheck shell=bash
# Paths must be fresh. Neither the installer nor the bootstrap edits an existing checkout.
revision=3237c1496bb7566637d2bacf51c67d8c984d4e56
compiler_sha256=f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0
bazel_version=9.3.1
bazel_sha256=7f775b54bbec487efaf0f49ccda1d2ed02cd34f582edfdd6aeeec76e39ef585c
tag=build-3237c1496
asset=rattle-3237c1496-x86_64-linux

rattle_die() {
    printf 'rattle-prebuilt: %s\n' "$*" >&2
    exit 1
}

rattle_require() {
    local name
    for name in "$@"; do
        command -v "$name" >/dev/null || rattle_die "missing command: $name"
    done
}

rattle_platform() {
    [[ $(uname -sm) == 'Linux x86_64' ]] || rattle_die 'requires x86-64 Linux'
    grep -qw avx2 /proc/cpuinfo || rattle_die 'AVX2 required'
}

rattle_check() {
    local actual
    actual=$(sha256sum < "$2")
    [[ ${actual%% *} == "$1" ]] || rattle_die "SHA-256 mismatch: $2"
}

# Only call with a file inside the caller's private staging directory.
# Retry broken streams from the last byte. A server can refuse HTTP ranges.
rattle_download() {
    local url=$1 file=$2 attempt status
    for attempt in 1 2 3 4; do
        if curl -qfSL --proto '=https' --retry 2 --connect-timeout 20 \
            --speed-limit 512 --speed-time 120 --continue-at - --output "$file" "$url"; then
            return 0
        else
            status=$?
        fi
        [[ $attempt -lt 4 ]] || return "$status"
        case $status in
            18|28|52|55|56|92) ;;                 # dropped transfer
            33|36) : > "$file" ;;                 # cannot resume
            *) return "$status" ;;
        esac
        printf 'Download interrupted (curl %d). Retrying…\n' "$status" >&2
        sleep "$attempt"
    done
}

rattle_checkout() {
    local dir=$1
    mkdir -- "$dir"
    (
        cd -- "$dir"
        git init --quiet
        git remote add origin https://github.com/anthropics/rattle.git
        GIT_TERMINAL_PROMPT=0 git -c credential.helper= fetch --quiet --no-tags --depth=1 origin "$revision"
        git -c core.autocrlf=false checkout --quiet --detach "$revision"
        [[ $(git rev-parse HEAD) == "$revision" ]] || rattle_die 'upstream commit differs'
        [[ $(< rattle/.bazelversion) == "$bazel_version" ]] || rattle_die 'Bazel version differs'
    )
}
