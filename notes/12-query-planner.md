# 12 — Query planner

## What happens when you submit a query

Four stages:

```
SQL string
   │
   ▼
[ Parser ]  → AST (parsed structure)
   │
   ▼
[ Rewriter ] → expand views, apply rules
   │
   ▼
[ Planner ]  → consider possible plans, pick cheapest
   │
   ▼
[ Executor ] → run the chosen plan
```

The **planner** is the interesting one. Given a query, there are usually many ways to execute it (seq scan vs index scan, hash join vs nested-loop join, different join orders). The planner estimates cost for each and picks the cheapest.

## EXPLAIN and EXPLAIN ANALYZE

| Command | What it does |
|---|---|
| `EXPLAIN <query>` | Build a query plan and show it. **Doesn't run** the query. |
| `EXPLAIN ANALYZE <query>` | Build the plan, run it, show plan + actual timings. |

`EXPLAIN ANALYZE` actually executes — be careful with `UPDATE`/`DELETE`. Wrap them in `BEGIN; ... ROLLBACK;` if you want to inspect without committing.

## Reading a plan

Sample plan:

```
Hash Join  (cost=8.31..1756.11 rows=11 width=81) (actual time=0.277..34.431 rows=7 loops=1)
  Hash Cond: (comments.user_id = users.id)
  ->  Seq Scan on comments  (cost=0.00..1589.10 rows=60410 width=72)
  ->  Hash  (cost=8.30..8.30 rows=1 width=17)
        ->  Index Scan using users_username_idx on users (cost=0.28..8.30 rows=1)
              Index Cond: ((username)::text = 'Alyson14'::text)
Planning Time: 3.445 ms
Execution Time: 34.496 ms
```

Each indented `->` is a node. Read **inside-out, bottom-up**: deepest nodes execute first, feeding their parents.

For each node:
- **Operation** (`Hash Join`, `Seq Scan`, `Index Scan`, `Hash`, `Sort`, ...) — how this node generates data.
- `cost=A..B` — A is startup cost (cost to produce the **first** row), B is total cost (to produce **all** rows).
- `rows=N` — estimate of how many rows this node will produce.
- `width=N` — estimate of average bytes per row.
- `actual time=A..B rows=N loops=N` — measured (only with ANALYZE).

## What "cost" means

Cost is in **arbitrary units** based on:

```
cost = (# pages read sequentially) × seq_page_cost
     + (# pages read at random)    × random_page_cost
     + (# rows scanned)            × cpu_tuple_cost
     + (# index entries scanned)   × cpu_index_tuple_cost
     + (# operator/function evals) × cpu_operator_cost
```

Default constants:

| Constant | Default | What it means |
|---|---|---|
| `seq_page_cost` | 1.0 | One page read sequentially |
| `random_page_cost` | 4.0 | One page read at random — 4× as expensive |
| `cpu_tuple_cost` | 0.01 | Process one row — 1% of a page read |
| `cpu_index_tuple_cost` | 0.005 | Process one index entry — half of a row |
| `cpu_operator_cost` | 0.0025 | Run one operator — half of an index tuple |

These are tuneable per-server. On SSDs you can lower `random_page_cost` (2.0 is common) — the gap between sequential and random reads is much smaller than on spinning disk.

## Worked example

Two plans for "find users with username = 'Alyson14'":

```
Plan A: index scan on users_username_idx, then heap fetch
   2 random page reads × 4 = cost 8

Plan B: seq scan on users (110 pages)
   110 sequential page reads × 1 = cost 110
```

Plan A wins. The planner picks index scan.

But for "fetch all users" — no filter — plan B wins because plan A would read the whole table at random instead of sequentially. The cost model captures this.

## Common operations you'll see

| Operation | What it does |
|---|---|
| **Seq Scan** | Read every block of the heap |
| **Index Scan** | Walk a B-tree, fetch matching tuples from heap |
| **Index Only Scan** | Walk a B-tree, return values from the index alone (no heap fetch — possible only when all needed columns are in the index AND the visibility map says no recent updates) |
| **Bitmap Heap Scan** | Walk index, build a bitmap of matching ctids, then read heap pages once each. Good for medium-selectivity queries. |
| **Hash** | Build an in-memory hash table |
| **Hash Join** | Build hash of one side, probe with the other. Fast for big-big or big-small joins when one side fits in memory. |
| **Nested Loop** | For each row in outer, scan inner. Fast when outer is small. |
| **Merge Join** | Both sides sorted, walk in lockstep. Fast on already-sorted inputs. |
| **Sort** | Materialize ordered result |
| **Materialize** | Cache a sub-plan's output for repeated reads |
| **Aggregate** | Apply COUNT/SUM/etc. |
| **HashAggregate** | Aggregate via hash table — for GROUP BY |

## Reading the actuals

In `EXPLAIN ANALYZE`, compare estimated `rows=N` to actual `rows=N`. If they're wildly different, the planner has bad statistics. Run `ANALYZE table_name;` to update them. Persistent mis-estimates may need `ALTER TABLE ... SET STATISTICS` or extended statistics objects.

## Ten-second EXPLAIN debugging guide

1. **Big seq scan you didn't expect** → missing or unused index. Maybe the column is wrapped in a function (`WHERE lower(email) = ...` ignores an index on `email` unless you create an expression index on `lower(email)`).
2. **Hash join with massive estimated rows** → planner thinks one side is huge. Check ANALYZE freshness.
3. **Nested loop with high inner cost** → would be faster as hash join. Often a stale-stats issue.
4. **Long Sort node** → consider an index that already provides the order, or `work_mem` is too low (sort spills to disk).
5. **Big difference between Planning Time and Execution Time** → if execution is much smaller, planning overhead dominates; consider prepared statements.

## EXPLAIN options worth knowing

```sql
EXPLAIN (ANALYZE, BUFFERS) <query>;     -- shows cache hits/misses per node
EXPLAIN (ANALYZE, FORMAT JSON) <query>; -- machine-readable
EXPLAIN (ANALYZE, VERBOSE) <query>;     -- shows column lists, schemas
```

`BUFFERS` is the secret weapon — tells you whether the cost was real disk I/O or just cache hits.
