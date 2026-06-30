#!/usr/bin/env bash
# Regenerate orioledb-core.patch from the orioledb/postgres patchset tag.
#
# OrioleDB requires a patched PostgreSQL core. Upstream ships that patchset as
# a branch/tag in github.com/orioledb/postgres (e.g. patches18_1), NOT as a
# patch file. This script turns that tag into a flat, reviewable diff that we
# vendor and apply on top of the pglite postgres tree.
#
# Run from the postgres-pglite repo root:  ./pglite/orioledb-patchset/regenerate-patch.sh
#
# To track a newer patchset: bump pglite/orioledb-patchset/PATCHSET_VERSION to
# the new tag (keep it in sync with the orioledb extension's .pgtags), re-run
# this, then re-run apply-patch.sh and resolve any conflicts.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(git -C "$here" rev-parse --show-toplevel)"
cd "$repo_root"

TAG="$(cat "$here/PATCHSET_VERSION")"
REMOTE="${ORIOLEDB_POSTGRES_REMOTE:-orioledb}"

if ! git remote get-url "$REMOTE" >/dev/null 2>&1; then
  echo "adding remote '$REMOTE' -> https://github.com/orioledb/postgres" >&2
  git remote add "$REMOTE" https://github.com/orioledb/postgres.git
fi

echo "fetching $REMOTE tag $TAG ..." >&2
git fetch --no-tags "$REMOTE" "tag" "$TAG"

# The patchset forks from an upstream PostgreSQL stamp commit that the pglite
# tree also descends from, so merge-base(tag, HEAD) is exactly that stamp as
# long as we apply the patch as a flat diff (we never merge orioledb history).
BASE="$(git merge-base "$TAG" HEAD)"
echo "base=$BASE tag=$(git rev-parse "$TAG")" >&2

git rev-parse "$TAG" > "$here/PATCHSET_COMMIT"
git diff "$BASE" "$TAG" > "$here/orioledb-core.patch"
echo "wrote $here/orioledb-core.patch ($(grep -c '^diff --git' "$here/orioledb-core.patch") files)" >&2
