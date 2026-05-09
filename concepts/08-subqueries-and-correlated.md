# 08 — Subqueries and correlated subqueries

A **subquery** is a SELECT inside another SQL statement. The outer query uses its result as a value, a row, a table, or a condition.

Two flavors that behave very differently — distinction matters for both correctness and performance.

## 1. Non-correlated (independent) subquery

The inner query stands alone — no reference to outer columns. The database runs it **once** and reuses the result.

```sql
-- Posts longer than the average post length
SELECT id, content
FROM posts
WHERE length(content) > (
    SELECT AVG(length(content))    -- runs ONCE; returns a single number
    FROM posts
);
```

**Mental model:** inner query computed first → result plugged in → outer query runs.

Common shapes:
- **Scalar** — returns one value: `WHERE x > (SELECT AVG(...) FROM ...)`
- **Row** — returns one row: `WHERE (a,b) = (SELECT a,b FROM ...)`
- **Table** — returns many rows: `FROM (SELECT ...) AS t`
- **Set** — used with `IN`, `ANY`, `ALL`, `EXISTS`: `WHERE id IN (SELECT user_id FROM follows)`

## 2. Correlated subquery

The inner query **references a column from the outer query**. It can't be computed once — it's re-evaluated for **every row** the outer query processes.

```sql
-- For each user, count their posts
SELECT u.id, u.username,
       (SELECT COUNT(*)
        FROM posts p
        WHERE p.user_id = u.id)        -- u.id is from the OUTER query
       AS post_count
FROM users u;
```

The marker is the dependency: the inner WHERE mentions `u.id`, which only exists in the outer scope.

```
for each user row u:
    run inner query with u.id substituted
    attach result to u
```

That's potentially **N inner executions** for N outer rows. The planner often rewrites this as a join or hash aggregate, but you can't rely on it. Write the join yourself when you can:

```sql
-- Same result, usually faster: one pass with GROUP BY
SELECT u.id, u.username, COUNT(p.id) AS post_count
FROM users u
LEFT JOIN posts p ON p.user_id = u.id
GROUP BY u.id, u.username;
```

## When correlated subqueries are the right choice

`EXISTS` and `NOT EXISTS` are the cleanest case:

```sql
-- Users who have posted at least once
SELECT id, username
FROM users u
WHERE EXISTS (
    SELECT 1
    FROM posts p
    WHERE p.user_id = u.id           -- correlated, but EXISTS short-circuits on first match
);
```

`EXISTS` stops scanning the inner query as soon as it finds one row. With a good index on `posts(user_id)`, this is often faster than a join + DISTINCT.

## Subquery vs JOIN vs CTE — quick guide

| Situation | Use |
|---|---|
| Filter outer rows by membership | `IN (SELECT ...)` or `EXISTS` |
| Compute a per-row aggregate | Prefer `JOIN ... GROUP BY` over correlated subquery |
| Use a derived table multiple times in one query | CTE (`WITH ... AS`) |
| Recursive walks (org charts, threads) | Recursive CTE |
| Compare against a single value | Scalar subquery |
| Rank or compare within partitions | Window function (not a subquery) |

## Common pitfalls

1. **Scalar subquery returns more than one row** → SQL error. Add `LIMIT 1` or fix the predicate.
2. **`NOT IN` with NULLs** is a famous trap. If the inner result contains NULL, `NOT IN` returns nothing. Use `NOT EXISTS` — handles NULLs correctly.
3. **Correlated subquery in SELECT list** runs once per outer row. Cheap on small results, deadly on large ones.
4. **Forgetting the inner query sees outer columns** — name conflicts silently bind to outer scope and "work," masking bugs.

