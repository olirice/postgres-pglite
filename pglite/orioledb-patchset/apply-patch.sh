#!/usr/bin/env bash
# Apply the vendored orioledb PostgreSQL core patchset onto the current tree.
#
# Uses a 3-way merge so the pglite emscripten changes (#ifdef __PGLITE__ guards)
# and the orioledb hunks merge automatically where they touch the same files.
# If a future base introduces real overlaps, this leaves conflict markers for
# you to resolve, then `git add` + commit.
#
# Run from the postgres-pglite repo root:  ./pglite/orioledb-patchset/apply-patch.sh
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(git -C "$here" rev-parse --show-toplevel)"
cd "$repo_root"

patch="$here/orioledb-core.patch"
[ -f "$patch" ] || { echo "missing $patch (run regenerate-patch.sh first)" >&2; exit 1; }

git apply --3way --whitespace=nowarn "$patch"
echo "applied $patch" >&2
