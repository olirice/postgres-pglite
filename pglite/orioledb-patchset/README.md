# OrioleDB PostgreSQL core patchset

OrioleDB is a table access method, but it needs extensibility hooks that are not
in stock PostgreSQL. Upstream maintains those as a patched PostgreSQL fork
(`github.com/orioledb/postgres`), pinned per major version in the orioledb
extension's `.pgtags` (PG18 -> `patches18_1`).

This directory vendors that patchset as a flat diff so the pglite WASM build can
apply it on top of the pglite postgres tree, and so the change stays cleanly
separable from both upstreams.

## Files

- `PATCHSET_VERSION` - the orioledb/postgres tag we track (keep in sync with the
  orioledb extension's `.pgtags`).
- `PATCHSET_COMMIT` - the exact commit `PATCHSET_VERSION` resolved to (audit trail).
- `orioledb-core.patch` - the vendored diff (`<pg-stamp-base>..<tag>`), applied to core.
- `regenerate-patch.sh` - re-derive `orioledb-core.patch` from the tag.
- `apply-patch.sh` - 3-way apply the diff onto the current tree.

## Maintenance workflow

**Track a newer pglite / PostgreSQL base** (upstream postgres-pglite moved):
1. Rebase/merge this branch onto the new pglite base.
2. `./pglite/orioledb-patchset/apply-patch.sh` (3-way) and resolve any conflicts.
   The conflict surface is only the handful of core files pglite also edits
   (postgres.c, guc.c, fd.c, xlog.c, checkpointer.c, miscinit.c, postinit.c,
   backend_startup.c, pg_dump*, fe-exec.c).

**Track a newer orioledb patchset** (upstream orioledb published `patches18_N`):
1. Update `PATCHSET_VERSION` to the new tag (match the extension's `.pgtags`).
2. `./pglite/orioledb-patchset/regenerate-patch.sh`
3. `./pglite/orioledb-patchset/apply-patch.sh` and resolve, then commit.

The applied core changes are committed as their own commit on top of this one so
they can be dropped and re-applied independently of the vendored patch artifact.
