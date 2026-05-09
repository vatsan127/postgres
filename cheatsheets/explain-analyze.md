# EXPLAIN / EXPLAIN ANALYZE cheatsheet

For the conceptual walkthrough, see `notes/12-query-planner.md`. This is a quick reference.

## The two commands

```sql
EXPLAIN <query>;          -- show the plan, don't run
EXPLAIN ANALYZE <query>;  -- run the query and show plan + actual timings
```

`ANALYZE` actually executes — wrap UPDATE/DELETE/INSERT in a transaction:

```sql
BEGIN;
EXPLAIN ANALYZE UPDATE ...;
ROLLBACK;
```

## Useful options

```sql
EXPLAIN (ANALYZE, BUFFERS)         <query>;   -- shared/local buffer hits + reads
EXPLAIN (ANALYZE, FORMAT JSON)     <query>;   -- machine-readable
EXPLAIN (ANALYZE, VERBOSE)         <query>;   -- columns, schemas, expressions
EXPLAIN (ANALYZE, SETTINGS)        <query>;   -- non-default planner settings
EXPLAIN (ANALYZE, WAL)             <query>;   -- WAL records generated
```

`BUFFERS` is the most underused — it tells you whether your query is hitting cache or going to disk.

## Reading a plan

```
Hash Join  (cost=8.31..1756.11 rows=11 width=81) (actual time=0.277..34.431 rows=7 loops=1)
  Hash Cond: (comments.user_id = users.id)
  ->  Seq Scan on comments  (cost=0.00..1589.10 rows=60410 width=72) (actual time=0.008..14.297 rows=60410 loops=1)
  ->  Hash  (cost=8.30..8.30 rows=1 width=17)
        ->  Index Scan using users_username_idx on users  (cost=0.28..8.30 rows=1)
              Index Cond: ((username)::text = 'Alyson14'::text)
Planning Time: 3.445 ms
Execution Time: 34.496 ms
```

Read **inside-out, bottom-up**. Each `->` is a node feeding its parent.

Per node:
- **Operation** — Seq Scan / Index Scan / Hash Join / Sort / etc.
- `cost=A..B` — A = startup, B = total. Arbitrary units.
- `rows=N` — estimated rows returned.
- `width=N` — estimated bytes per row.
- `actual time=A..B` — wall time, ms (only with ANALYZE).
- `loops=N` — how many times this node ran. **Always check this.** A nested-loop with loops=10000 is not the same as loops=1.

## Common operations

| Node | What it does | When it's good |
|---|---|---|
| **Seq Scan** | Read every block of the table | Small tables; > ~5–10% rows match |
| **Index Scan** | B-tree walk + heap fetch | Few matching rows |
| **Index Only Scan** | B-tree walk, no heap fetch | All needed cols are in the index AND visibility-map says no recent updates |
| **Bitmap Heap Scan** | Walk index → bitmap → read heap pages once each | Medium selectivity |
| **Hash Join** | Build hash of one side, probe with other | Large + large or large + small joins; one side fits in memory |
| **Nested Loop** | For each outer row, scan inner | Small outer; inner has good index |
| **Merge Join** | Both sorted, walk in lockstep | Inputs already sorted by join key |
| **Sort** | Materialize ordered output | When ORDER BY can't use an index |
| **HashAggregate** | Group via hash table | GROUP BY |
| **GroupAggregate** | Group from sorted input | When already sorted |
| **Materialize** | Cache subplan output for re-reads | Inside nested-loop joins |

## Diagnosing common problems

| Symptom | Likely cause | Fix |
|---|---|---|
| Big Seq Scan you didn't expect | Missing index, or expression hides one (`WHERE lower(email) = ...`) | Add index, or expression index on `lower(email)` |
| Estimated `rows` wildly different from actual `rows` | Stale stats | `ANALYZE table_name` |
| Nested Loop with high inner cost | Planner thinks outer is small but it isn't | Stale stats; or rewrite as join |
| Sort spilling to disk ("external merge") | `work_mem` too low | Bump `work_mem` for that query; or add ordered index |
| High Planning Time, low Execution Time | Query parsing overhead | Use prepared statements |
| `Buffers: shared read=N` (with BUFFERS) | Cache miss | Cold cache; or working set > shared_buffers |
| `Buffers: shared hit=N` | Cache hit | Good — query stays in RAM |

## What's NOT in EXPLAIN

- Lock acquisition time
- Network transfer time to client
- Time spent in the parser / rewriter (mostly, until you turn on `SETTINGS`)

For full timing detail, use `\timing on` in psql alongside EXPLAIN ANALYZE.

## Pasting plans

For sharing plans (e.g. asking for help), use [explain.depesz.com](https://explain.depesz.com/) or [explain.dalibo.com](https://explain.dalibo.com/). They visualize and color-code expensive nodes.

## Cost constants worth knowing

| Setting | Default | Meaning |
|---|---|---|
| `seq_page_cost` | 1.0 | Cost of a sequential page read |
| `random_page_cost` | 4.0 | Cost of a random page read |
| `cpu_tuple_cost` | 0.01 | Cost of processing a row |
| `cpu_index_tuple_cost` | 0.005 | Cost of processing an index entry |
| `cpu_operator_cost` | 0.0025 | Cost of an operator/function call |
| `effective_cache_size` | 4GB | Hint about OS+PG cache size |
| `work_mem` | 4MB | Memory per sort/hash before spilling to disk |

On SSDs, lower `random_page_cost` (e.g., to 1.5–2.0) often gives better plans.
