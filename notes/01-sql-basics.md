# 01 — SQL basics

Sample table used: `cities (name, country, population, area)`.

## The four operations

SQL does four things:

| Read | Add | Update | Delete |
|---|---|---|---|
| `SELECT` | `INSERT` | `UPDATE` | `DELETE` |

(Plus DDL — create/edit tables, change DB config — covered later.)

## Common keywords, in evaluation order

```
FROM      → starting set of rows
WHERE     → filter rows
GROUP BY  → group rows by a unique set of values
HAVING    → filter the groups
SELECT    → pick columns
ORDER BY  → sort
LIMIT     → cap row count
```

You write `SELECT … FROM … WHERE …` but the database evaluates `FROM → WHERE → GROUP BY → HAVING → SELECT → ORDER BY → LIMIT`. That's why you can use a column alias from SELECT inside ORDER BY but not inside WHERE.

## SELECT shapes

```sql
SELECT lat, lng FROM cities;            -- specific columns
SELECT * FROM cities;                   -- all columns
SELECT name, name FROM cities;          -- same column twice (legal, rarely useful)
SELECT iso3 AS country_code FROM cities; -- rename a column
```

## Math in SELECT

You can compute expressions per row. Operators: `+ - * /`.

```sql
SELECT name, population / 1000000 AS pop_millions FROM cities;
SELECT name, lat * lng AS coord_product FROM cities;
```

## Comparison operators (for WHERE)

| Operator | Meaning |
|---|---|
| `=` | equal |
| `<>` or `!=` | not equal |
| `>` `<` `>=` `<=` | ordering |
| `BETWEEN a AND b` | inclusive range |
| `IN (a, b, c)` | value in list |
| `NOT IN (a, b, c)` | value not in list (careful with NULLs — see concept 08) |

## WHERE / ORDER BY / LIMIT

```sql
SELECT name, area
FROM cities
WHERE area > 4000
ORDER BY area DESC
LIMIT 10;
```

`ORDER BY` defaults to ascending. Multiple keys: `ORDER BY country ASC, population DESC`.

## UPDATE and DELETE

Always include a WHERE — otherwise it applies to every row.

```sql
UPDATE cities SET population = 39505000 WHERE name = 'Shanghai';

DELETE FROM cities WHERE name <> 'Tokyo';     -- everything except Tokyo
```

Practice this destructively only on a throwaway DB or inside a transaction (`BEGIN; … ROLLBACK;`).

## Mental model: the bakery

A useful analogy — Postgres is the baker:
- You hand it a query (request a cake).
- It has the raw data (pile of dough).
- It transforms the data (oven) and hands you back the result (cake).

You don't read the dough yourself — you ask the baker. The query language is your order form.
