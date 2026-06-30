#!/usr/bin/env bash
# Apply OrioleDB-patchset-induced compatibility fixes to the vendored extension
# submodules, idempotently. The OrioleDB PG18 patchset changes some core APIs
# (e.g. the tableam tupleid parameter ItemPointer -> Datum), which breaks
# in-tree extensions that call them. We keep the submodules pristine in git and
# re-apply these small fixes at build time so the change is reproducible and
# easy to track against both upstreams.
#
# Uses POSIX `patch` (not `git apply`): the WASM build runs inside a container
# where the submodule gitlinks don't resolve, so git-based apply fails.
# Idempotency is a content-marker check (a unique string the patch introduces),
# which is more reliable than patch's reverse-detection.
#
# Run from the postgres-pglite repo root (build-pglite.sh does this before
# building other_extensions).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ext_root="$here/../other_extensions"

# apply_one <subdir> <patchfile> <marker-file> <marker-string>
apply_one() {
	local sub="$1" patch="$2" marker_file="$3" marker="$4"
	if grep -qF "$marker" "$ext_root/$sub/$marker_file"; then
		echo "ext-compat: $sub already patched, skipping"
	else
		patch -p1 -d "$ext_root/$sub" < "$patch"
		echo "ext-compat: applied $(basename "$patch") to $sub"
	fi
}

apply_one pg_ivm "$here/pg_ivm-orioledb-tableam.patch" \
	matview.c "PointerGetDatum(itemPtr)"

apply_one age "$here/age-orioledb-heapam.patch" \
	src/backend/executor/cypher_set.c "oa_lockslot"
