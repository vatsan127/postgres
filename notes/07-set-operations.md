# 07 — Set operations & misc

Covers UNION/INTERSECT/EXCEPT, plus DISTINCT, GREATEST/LEAST, CASE.

## UNION / INTERSECT / EXCEPT

These combine the **results** of two queries — not the rows of two tables (that's a join). Both queries must return the **same number of columns with compatible types**.

| Operator | Result |
|---|---|
| `UNION` | Rows in either query, **duplicates removed** |
| `UNION ALL` | Rows in either query, **duplicates kept** (faster — no de-dup pass) |
| `INTERSECT` | Rows in **both** queries |
| `EXCEPT` | Rows in the first query but **not** the second |

```sql
-- Users who are both posters and commenters
SELECT user_id FROM posts
INTERSECT
SELECT user_id FROM comments;

-- Users who post but never comment
SELECT user_id FROM posts
EXCEPT
SELECT user_id FROM comments;
```

Use `UNION ALL` over `UNION` whenever you don't actually need duplicate removal — it's measurably faster on large results.

## DISTINCT

Drop duplicate rows from a single query.

```sql
SELECT DISTINCT department FROM products;
SELECT DISTINCT department, manufacturer FROM products;  -- distinct combinations
```

`DISTINCT ON (col)` (Postgres-specific): keep one row per `col`, choosing which by `ORDER BY`:

```sql
-- Most recent post per user
SELECT DISTINCT ON (user_id) user_id, id, content, created_at
FROM posts
ORDER BY user_id, created_at DESC;
```

## GREATEST and LEAST

Per-row functions that pick the max/min of their arguments. Different from `MAX/MIN` which aggregate down a column.

```sql
SELECT name, GREATEST(price * 0.8, 10) AS sale_price FROM products;
-- Sale price is 80% off, but never below $10.

SELECT LEAST(a, b, c) FROM ...;
-- Smallest of three columns on the same row.
```

## CASE

Inline conditional. Like `if/elseif/else` for SQL.

```sql
SELECT name,
       CASE
           WHEN price > 600 THEN 'expensive'
           WHEN price > 300 THEN 'mid'
           ELSE 'cheap'
       END AS bucket
FROM products;
```

Common uses:
- Bucketing values into categories.
- Conditional aggregates: `SUM(CASE WHEN paid THEN amount ELSE 0 END)`.
- Renaming with logic: `CASE WHEN status = 1 THEN 'active' ELSE 'inactive' END`.

The `ELSE` is optional — if no branch matches, the result is NULL.
