# 11 — Indexes (internals)

For the comparison story (PG vs MySQL, secondary indexes, IOT), see `concepts/01`, `concepts/04`, and `concepts/05`. This note is the internals walkthrough — what an index physically *is*.

## Why indexes exist

> General assumption: fetching a row off a hard disk takes 100–400× longer than processing it.

So scanning a million rows isn't expensive because of the comparing — it's expensive because of the I/O. Indexes turn a "load every block" problem into a "load a few blocks" problem.

## What's stored where

Recap from concept 03:

```
HEAP FILE              one file (or several 1GB segments) per table
   │
   ├── BLOCK 0          8KB
   ├── BLOCK 1          8KB
   ├── BLOCK 2          8KB
   └── ...
       │
       └── TUPLE        one row version inside a block
```

`ctid (block, item)` is the physical address of any tuple. An index entry is just `(key → ctid)`.

## A B-tree index

The default index type. Stored in **pages just like the heap**. Each page has up to ~150 entries (depending on key size).

```
                    ┌── ROOT PAGE ──┐
                    │ page 412      │
                    │ ranges & ptrs │
                    └───┬───┬───┬───┘
                        │   │   │
              ┌─────────┘   │   └──────────┐
              ▼             ▼              ▼
        ┌──────────┐  ┌──────────┐   ┌──────────┐
        │ INTERNAL │  │ INTERNAL │   │ INTERNAL │
        └────┬─────┘  └────┬─────┘   └────┬─────┘
             │             │              │
             ▼             ▼              ▼
        ┌──────────┐  ┌──────────┐   ┌──────────┐
        │ LEAF: 1..│  │ LEAF: ..│    │ LEAF:..  │
        │   entries│  │  entries│    │  entries │
        │   (k→ctid)│ │  (k→ctid)│   │  (k→ctid)│
        └──────────┘  └──────────┘   └──────────┘
                       │
                       └── points into the heap
```

A leaf entry on a B-tree index on `username`:

```
   'Riann'  →  (block 1, item 2)
```

To find the user with username 'Riann':
1. Start at the root page (often cached in RAM).
2. Walk down, choosing the child whose range contains 'Riann'.
3. Hit a leaf. Find the entry. Get the `ctid`.
4. Read the tuple from the heap at that `ctid`.

A million-row table is typically 3–4 levels deep. So ~4 random page reads to find one row, instead of reading the whole table.

## Why an index isn't free

Every UPDATE / INSERT / DELETE has to update every applicable index. More indexes = slower writes. Worse, in Postgres, an UPDATE that creates a new tuple at a different `ctid` requires updating *every* index — even those on columns that didn't change. (See `concepts/02-mvcc-in-postgres.md`.)

So:
- **Index columns you frequently filter or join on.**
- **Don't index columns you don't query by.**
- **Don't index small tables** — seq scan is faster than B-tree walk on a few-hundred-row table.

## In memory vs on disk

The B-tree lives on disk in 8KB pages, just like the heap. Postgres caches recently-used pages in shared_buffers. The root and upper internal nodes get cached almost permanently in a hot index — leaf pages cycle in and out.

This is why "query is fast on the second run" — first run loaded the relevant pages from disk; second run found them in cache.

## When the planner uses an index

The planner picks an index scan over a seq scan when it expects fewer matching rows (low **selectivity** = high % matching = seq scan wins; high selectivity = few rows = index wins).

Rough rule: if more than ~5–10% of rows match, seq scan often wins. Reading 10% of pages randomly is more expensive than reading 100% of pages sequentially.

This is why an index on a column with only two values (`active = true/false`) is usually useless — half the rows match either way.

## Other index types

| Type | Use for |
|---|---|
| **B-tree** (default) | Equality, ordered ranges, sorting |
| **Hash** | Equality only — rarely better than B-tree, mostly historical |
| **GIN** | Multi-value columns: arrays, JSONB, full-text search |
| **GiST** | Geometry, geometric/range types, full-text |
| **BRIN** | Huge tables where data is naturally ordered (time-series). Tiny index, approximate ranges per block group. |
| **SP-GiST** | Specialized partitioned trees |

For a normal column, B-tree is right 95% of the time.

## What an index entry actually looks like

Leaf entries contain the indexed value and the `ctid`. Internal nodes contain key boundaries and child page numbers. Example: a B-tree on `users.username` with `('Aaliyah.H', ctid=(33, 43))`, `('Alyson14', ctid=(20, 7))`, `('Austin.M', ctid=(74, 18))`, etc.

## Hands-on: see your indexes

```sql
\d+ table_name              -- pgAdmin/psql: shows indexes
SELECT * FROM pg_indexes WHERE tablename = 'posts';

EXPLAIN (ANALYZE, BUFFERS) SELECT ... ;   -- see whether the planner used an index
```
