# 02 — MVCC in PostgreSQL

**MVCC = Multi-Version Concurrency Control.** Goal: readers never block writers, writers never block readers.

## How Postgres does it

- Every row has two hidden columns: `xmin` (transaction that created this version) and `xmax` (transaction that deleted/superseded it).
- An `UPDATE` does **not** overwrite the row. It writes a **new row version** and marks the old version's `xmax`.
- Each transaction gets a **snapshot** — the set of committed transaction IDs at its start. It only sees row versions whose `xmin` is in its snapshot and whose `xmax` is not.

## Consequence #1 — table bloat

Old row versions stick around until no transaction can still see them. **VACUUM** reclaims that space; if VACUUM doesn't keep up, the heap grows forever. This is the classic Postgres ops problem.

## Consequence #2 — every index points to every version

Postgres indexes store the **physical row location** (`ctid` = block + offset). When a row gets a new version at a different physical location, **every index on that table needs a new entry** pointing to the new location — even indexes on columns that didn't change.

**HOT (Heap-Only Tuple)** updates are an optimization: if no indexed column changed *and* the new version fits on the same page, Postgres skips the index updates. Best-effort, not guaranteed.

## Compare to MySQL/InnoDB

Updates rewrite the row in place; old versions go to a separate **undo log**. Secondary indexes store the **primary key**, not a physical location, so they don't need updating when the row moves. Trade-off: every secondary-index lookup costs an extra primary-key lookup.

## Why this matters for you

1. Update-heavy tables with many indexes can suffer write amplification. Choose indexes deliberately.
2. Long-running transactions block VACUUM (the dead tuples they might still see can't be reclaimed). Avoid them or commit/abort regularly.
3. `VACUUM` (auto by default) and `VACUUM FULL` (rewrites the whole table, locks it) are not the same. Reach for `pg_repack` for online compaction.
4. `fillfactor` < 100 leaves room on each page for HOT updates → fewer index updates on update-heavy tables.

See concept 03 for the physical layout (`ctid`, blocks, tuples) that makes all of this concrete.
