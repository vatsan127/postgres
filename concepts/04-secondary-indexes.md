# 04 — Secondary indexes

## The myth

You'll hear: "Postgres doesn't have secondary indexes." Not true. **Postgres absolutely has secondary indexes** — any index that isn't the primary key:

```sql
CREATE INDEX idx_posts_user_id ON posts(user_id);   -- secondary index
CREATE INDEX idx_users_email   ON users(email);     -- secondary index
```

What people *actually* mean is: **Postgres doesn't have *clustered* tables with secondary indexes that point to the primary key.** That's a MySQL/InnoDB design choice.

## What is a secondary index?

Any index other than the primary one. Lets you look up rows by a column that isn't the PK. Without it, `WHERE email = 'x@y.com'` does a full table scan.

The interesting question is **what the index entry actually stores** to find the row.

## MySQL/InnoDB — clustered model

- The **table itself is a B-tree ordered by the primary key.** The clustered index *is* the table.
- A **secondary index** stores `(indexed_column → primary_key)`.
- Lookup via secondary index = **two B-tree walks**: secondary → PK, PK → row.

```
Secondary idx on email:        Clustered (the table):
  'a@x.com' → pk=42              pk=42 → {id:42, email:'a@x.com', name:'Ada', …}
```

**Pro:** When a row's physical location changes, secondary indexes don't care — they point to the stable PK.
**Con:** Every secondary lookup costs an extra PK lookup. Wide PKs bloat secondary indexes.

## PostgreSQL — heap + index model

- The table is an **unordered heap**. Rows live wherever there's space.
- **Every index — including the primary key — is a "secondary" index in InnoDB's sense.** They all point into the heap via `ctid` (block + offset).
- Lookup: 1 B-tree walk → `ctid` → heap fetch.

```
Index on email:                Heap (unordered):
  'a@x.com' → ctid=(5,3)         page 5, slot 3 → {id:42, email:'a@x.com', …}
```

**Pro:** Primary-key lookups and "secondary" lookups have the same cost. No clustered-index tax.
**Con:** When MVCC creates a new tuple at a different `ctid`, **every index needs a new entry** — even indexes on columns that didn't change. This is the write amplification problem.

(`HOT` mitigates this when no indexed column changed *and* the new tuple fits on the same page. Best-effort.)

## Side-by-side

| | **PostgreSQL (heap)** | **MySQL/InnoDB (clustered)** |
|---|---|---|
| Table physical layout | Unordered heap | B-tree ordered by PK |
| Index entries point to | Physical row location (`ctid`) | Primary key value |
| Lookup via PK | 1 B-tree walk + heap fetch | 1 B-tree walk (table *is* the index) |
| Lookup via secondary | 1 B-tree walk + heap fetch | 1 B-tree walk + 1 PK B-tree walk |
| Range scan on PK | Not specially fast | Very fast (rows physically adjacent) |
| Cost of UPDATE on non-indexed column | Potentially rewrites every index (unless HOT) | Updates row in place; secondary indexes untouched |
| Cost of changing the PK value | Cheap-ish (re-insert in PK index) | Expensive — moves the row in the clustered tree, every secondary index updates |
| Wide primary keys | Don't bloat secondary indexes | Bloat every secondary index |

## Why people say "Postgres doesn't have secondary indexes"

Loose phrasing. They mean: **Postgres doesn't treat the primary key as architecturally special the way InnoDB does.** In Postgres, the PK is just another B-tree pointing into the heap. Every index is built and accessed the same way.

So technically: **Postgres has only secondary indexes.** Or equivalently: **Postgres has no clustered indexes.** Same statement, opposite framing.

(`CLUSTER` in Postgres physically reorders a table by an index *once*. Not maintained — new writes drift out of order. Not equivalent to InnoDB's clustered index.)

## Practical takeaways

1. In Postgres, **PK choice doesn't bloat secondary indexes** — UUID PKs are fine, the cost is local to the PK index.
2. In Postgres, **every extra index makes writes more expensive** — because every index potentially needs an update on UPDATE. Don't index reflexively.
3. In MySQL, **choose narrow primary keys** — they're embedded in every secondary index.
4. In MySQL, **range scans on the PK are essentially free** — design your PK to match your most common range query if possible.
