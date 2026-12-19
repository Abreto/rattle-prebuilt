#!/usr/bin/env bash
# Run from the top of a pinned Rattle checkout, after bootstrapping.
set -euo pipefail
here=$(cd -P -- "$(dirname -- "$0")" && pwd)
# shellcheck source=upstream.sh
source "$here/upstream.sh"
[[ $(git rev-parse HEAD) == "$revision" ]] || rattle_die 'upstream commit differs'
cd rattle
rattle_check "$compiler_sha256" build/rattle
[[ ! -e build/notices && ! -L build/notices ]] || rattle_die 'build/notices already exists'
script=bootstrap/notices.sh
rattle_check e5152dd0aaac0d65e322dd33a5fc1a8f2aded0e6ad21985e0d5b6cff804b9e15 "$script"

# Upstream resolves every license lookup from an empty lockfile, which now
# rejects the yanked serde_core 1.0.229. Start each lookup with AnTT's
# original lockfile, just as upstream does in locked_crates(). No source edit.
patched=$(sed '/^  echo .* | depend_on$/a\
  install -m 644 Cargo.lock "$work/fetch/Cargo.lock"' "$script")
bash -c "$patched" "$script"
test -s build/notices/README.md
grep -qF '| serde_core | 1.0.229 |' build/notices/README.md
