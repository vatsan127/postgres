# 03 — Heap, blocks, tuples

These three words name the **physical layers** of how Postgres stores a table on disk. MVCC, `ctid`, why secondary indexes carry physical pointers, and why VACUUM exists — all live at this layer.

## The picture

```
TABLE (logical)
   │
   ▼
HEAP   ──  one or more files on disk (one per ~1 GB segment)
   │
   ▼
BLOCK / PAGE   ──  fixed-size chunk (default 8 KB), the I/O unit
   │
   ▼
TUPLE   ──  one row version (header + data)
```

## 1. Heap

The file on disk that holds the table's rows in **no particular order**.

- "Heap" here means *unordered pile* — same sense as the data structure, opposite of "tree."
- Each table has one heap. Big tables get split into multiple 1 GB files automatically.
- New rows go wherever there's free space (often at the end, but not always).
- Indexes are **separate files**; they point *into* the heap.

Postgres tables are called **heap tables** to distinguish them from **index-organized tables** (InnoDB, Oracle IOT) where the table is itself a B-tree. See concept 05.

## 2. Block (page)

The unit of disk I/O — Postgres always reads or writes a full 8 KB at a time.

- 8 KB is the compile-time default. "Block" and "page" are interchangeable.
- The OS reads the block from disk; Postgres caches it in **shared_buffers**.
- All cost calculations in the query planner are in *blocks read*. `seq_page_cost` and `random_page_cost` are per-block.

**Block layout** (simplified):

```
┌─────────────────────────────────────────────────┐
│  Page Header     (24 bytes: LSN, checksum, …)   │
├─────────────────────────────────────────────────┤
│  ItemId array    (line pointers, one per tuple) │
│  ─────────►                                     │
│                                                 │
│            FREE SPACE                           │
│                                                 │
│                              ◄─────────         │
│                              Tuple data         │
│                              (grows downward)   │
│  ─────────────────────────────────────────────  │
│  Special area   (used by index pages, not heap) │
└─────────────────────────────────────────────────┘
```

ItemId array grows from the top. Tuples grow from the bottom. They meet in the middle.

## 3. Tuple

One physical row version on disk. The word "tuple" — not "row" — is deliberate, because in MVCC there can be many tuples for one logical row.

A tuple has:

| Part | Purpose |
|---|---|
| `xmin` | Transaction ID that created this tuple |
| `xmax` | Transaction ID that deleted/superseded it (0 if still live) |
| `ctid` (positionally implied) | (block_number, item_index) — its physical address |
| Null bitmap | Which columns are NULL |
| User data | The actual column values |

The **`ctid`** is what every Postgres index entry stores. `(5, 3)` means "block 5, line pointer 3." That's how the index finds the row in the heap.

## Why this layering matters

1. **MVCC creates new tuples instead of overwriting.** UPDATE writes a new tuple and marks the old one's `xmax`. If the new tuple has a different `ctid`, every index needs a new entry. **This is the write amplification Uber complained about.**
2. **VACUUM reclaims dead tuples.** When no transaction can still see a tuple, VACUUM marks its space as free. Without VACUUM, heap grows forever.
3. **Bloat = dead tuples occupying blocks.** A table with 1M live and 9M dead tuples reads 10× the blocks. `VACUUM FULL` and `pg_repack` rewrite the heap to compact it.
4. **HOT updates** keep the new tuple on the same page as the old, chained via the line pointer. Indexes don't update.
5. **`fillfactor`** reserves free space on each page (default 100). Lower fillfactor → more room for HOT updates.
6. **TOAST** (The Oversized-Attribute Storage Technique). If a column value is too large for one block, Postgres compresses it and/or moves it to a separate TOAST table, leaving a small pointer in the main tuple. Transparent to queries.
7. **Seq scan vs index scan.** Seq scan reads every block sequentially (cheap per block). Index scan walks a B-tree, gets `ctid`s, then does *random* heap fetches (4× per block by default). When > ~5–10% of the table matches, seq scan often wins.

## One picture to remember

```
Index entry:        (key) ─► ctid (4, 7)
                                │
Heap, block 4:                  ▼
   ┌──────────────────────────────┐
   │ Header                       │
   │ ItemId[7] ─► offset 3120  ───┼──┐
   │ ItemId[8] ─► …               │  │
   │  (free)                      │  │
   │  Tuple at offset 3120: ◄─────┼──┘
   │    xmin=412, xmax=0,         │
   │    [data: id=42, name=…]     │
   └──────────────────────────────┘
```

