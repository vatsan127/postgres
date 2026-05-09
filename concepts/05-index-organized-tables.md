# 05 — Index-organized tables

An **index-organized table (IOT)** stores the actual row data **inside** the leaf nodes of a B-tree, ordered by some key — usually the primary key. The B-tree *is* the table. There's no separate heap.

Compare to a **heap table** (Postgres's default), where the B-tree only stores pointers to rows that live in an unordered heap somewhere else.

## The picture

```
Heap table (Postgres):                    Index-organized table (InnoDB):

  PK index:                                  PK B-tree (= the table):
   ┌────────────┐                              ┌─────────────────────────────────┐
   │ 42 → ctid  │ ──┐                          │ 42 → {full row: name, email…}   │
   │ 43 → ctid  │   │                          │ 43 → {full row: name, email…}   │
   │ 44 → ctid  │   │                          │ 44 → {full row: name, email…}   │
   └────────────┘   │                          └─────────────────────────────────┘
                    ▼
   Heap (unordered):
   ┌────────────────────────────┐
   │ {42, name, email, …}       │
   │ {43, name, email, …}       │
   └────────────────────────────┘
```

## Where you'll see it

| System | Default? |
|---|---|
| **MySQL / InnoDB** | Yes — every InnoDB table is index-organized by the primary key. Can't turn it off. |
| **Oracle** | Optional — `CREATE TABLE … ORGANIZATION INDEX`. Default is heap. |
| **SQL Server** | Optional but common — a "clustered index" makes the table index-organized. Default since 2005 is clustered on PK. |
| **PostgreSQL** | **No.** Postgres has only heap tables. |
| **SQLite** | Optional — `WITHOUT ROWID` tables are index-organized. |

## Why use one — the wins

1. **PK lookups are one B-tree walk, no heap fetch.** The row is right there in the leaf. ~half the I/O.
2. **Range scans on the PK are blazing fast.** Rows are physically adjacent in PK order.
3. **Better cache locality for PK-driven workloads.** A page in memory has many adjacent rows.
4. **No separate heap to maintain.** Slightly less storage overhead per row.

These wins are why InnoDB chose this design — most web-app queries are "look up user by id," "fetch order by order_id."

## Why not always use one — the costs

1. **Secondary indexes pay a tax.** They store the PK, not a physical pointer. Every secondary lookup = secondary B-tree + PK B-tree.
2. **Wide PKs bloat every secondary index.** A 36-byte UUID PK means every secondary index entry carries 36 bytes of PK overhead.
3. **Inserts in non-monotonic PK order cause page splits.** UUIDv4 inserts randomly throughout the tree → constant page splits, fragmentation, write amplification. **This is why UUIDv7 / ULIDs exist** — time-ordered, so they append.
4. **Updating the PK is expensive.** Physically moves the row in the B-tree *and* updates every secondary index.
5. **Only one ordering.** Table is ordered by *one* key. Workloads with two hot range-scan patterns can't have both.

## PK choice matters way more in IOT systems

In InnoDB and SQL Server, picking the PK is an architectural decision:

| PK choice | Effect in InnoDB |
|---|---|
| `BIGINT AUTO_INCREMENT` | Best — appends at end, narrow, fast |
| `UUIDv4` | Worst — random inserts, page splits, secondary-index bloat |
| `UUIDv7` / time-ordered | OK — appends like an integer, but wider than BIGINT |
| Natural key (e.g. email) | Risky — wide, bloats secondary indexes, painful if it changes |

In Postgres, none of this matters as much because the table is a heap.

## "But Postgres has CLUSTER"

`CLUSTER table USING idx` physically reorders the heap to match an index. **One-shot.** New writes go wherever there's space, drifting out of order. Closest production tools: `pg_repack` (online re-cluster), BRIN indexes (work well *if* the heap happens to be roughly ordered, e.g., append-only time-series).

## When IOT is a clear win or loss

**Clear win:** mostly PK lookups or PK range scans, narrow monotonically-increasing PK, few secondary indexes, read-heavy.

**Clear loss:** many secondary indexes on a wide PK, random PK inserts, frequent PK updates, write-heavy diverse access patterns.

## Mental model

> **Heap table:** the table is a junk drawer; indexes are sticky notes pointing into it.
> **Index-organized table:** the index *is* the drawer, with everything filed in order.
