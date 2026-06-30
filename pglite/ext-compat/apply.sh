#!/usr/bin/env bash
# Apply OrioleDB-patchset-induced compatibility fixes to the vendored extension
# submodules, idempotently. The OrioleDB PG18 patchset changes some core APIs
# (e.g. the tableam tupleid parameter ItemPointer -> Datum), which breaks
# in-tree extensions that call them. We keep the submodules pristine in git and
# re-apply these small fixes at build time so the change is reproducible and
# easy to track against both upstreams.
#
# Run from the postgres-pglite repo root (build-pglite.sh does this before
# building other_extensions).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ext_root="$here/../other_extensions"

apply_one() {
	local sub="$1"
	local patch="$2"
	if git -C "$ext_root/$sub" apply --reverse --check "$patch" 2>/dev/null; then
		echo "ext-compat: $sub already patched, skipping"
	else
		git -C "$ext_root/$sub" apply "$patch"
		echo "ext-compat: applied $(basename "$patch") to $sub"
	fi
}

apply_one pg_ivm "$here/pg_ivm-orioledb-tableam.patch"
