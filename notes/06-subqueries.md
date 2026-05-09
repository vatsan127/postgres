# 06 — Subqueries

Worked example: `users`, `orders`, `products`.

For the deep theory (correlated vs not, EXISTS, gotchas), see `concepts/08-subqueries-and-correlated.md`. This note focuses on the practical patterns.

## Where a subquery can appear

A subquery is a SELECT inside another query. It can plug into any of:

| Position | Shape | Example |
|---|---|---|
| `SELECT` list | Scalar (one value) | `SELECT (SELECT MAX(price) FROM products)` |
| `FROM` | Table (many rows) | `FROM (SELECT ... ) AS t` |
| `JOIN` | Table | `JOIN (SELECT ...) AS t ON ...` |
| `WHERE` (compared to value) | Scalar | `WHERE price > (SELECT AVG(price) FROM products)` |
| `WHERE` (compared to set) | List | `WHERE id IN (SELECT user_id FROM ...)` |

## Five common patterns

### 1. Scalar subquery as a constant

```sql
-- Products priced above the average
SELECT name, price
FROM products
WHERE price > (SELECT AVG(price) FROM products);
```

The inner query returns one number; the outer query uses it like a literal.

### 2. Subquery as a derived table

```sql
SELECT department, AVG(price)
FROM (SELECT * FROM products WHERE price > 50) AS expensive
GROUP BY department;
```

Treat the subquery's result as a temporary table. Useful when you need to filter or transform before the outer operation.

### 3. `IN` with a subquery list

```sql
-- Products that have ever been ordered
SELECT name FROM products
WHERE id IN (SELECT product_id FROM orders);
```

Returns products whose `id` appears anywhere in the inner result.

### 4. `ANY` / `SOME` / `ALL`

```sql
-- Products more expensive than ANY product in the 'Toys' department
SELECT name, price FROM products
WHERE price > ANY (SELECT price FROM products WHERE department = 'Toys');

-- Products more expensive than ALL products in 'Toys'
SELECT name, price FROM products
WHERE price > ALL (SELECT price FROM products WHERE department = 'Toys');
```

`> ANY` is "greater than at least one" (basically `>` the minimum). `> ALL` is "greater than every one" (basically `>` the maximum).

`ANY` is identical to `SOME` — both spellings work.

### 5. Correlated subquery

The inner query references an outer column. Re-evaluated per outer row.

```sql
-- For each product, how many orders has it had?
SELECT p.name,
       (SELECT COUNT(*) FROM orders o WHERE o.product_id = p.id) AS order_count
FROM products p;
```

This is convenient but often slower than the join equivalent:

```sql
SELECT p.name, COUNT(o.id) AS order_count
FROM products p
LEFT JOIN orders o ON o.product_id = p.id
GROUP BY p.name;
```

## Source vs shape

A subquery has a **source** (where its data comes from) and a **shape** (one value? one row? many rows? one column?). Pick the operator that matches:

- **One value** → use as scalar (`=`, `>`, `<`, etc.)
- **One column, many rows** → `IN`, `NOT IN`, `ANY`, `ALL`
- **Many columns, many rows** → use as a derived table in `FROM`/`JOIN`
- **Existence check** → `EXISTS` / `NOT EXISTS`

## When to reach for a CTE instead

If you'd write the same subquery twice, factor it into a CTE:

```sql
WITH expensive AS (
    SELECT * FROM products WHERE price > 500
)
SELECT department, COUNT(*) FROM expensive GROUP BY department
UNION ALL
SELECT 'TOTAL', COUNT(*) FROM expensive;
```

CTEs also read top-to-bottom, which is easier on the eye for complex queries.
