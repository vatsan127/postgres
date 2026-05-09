# 05 — Aggregations

## Two related ideas

| | What it does | Keyword |
|---|---|---|
| **Aggregate** | Reduces many values down to one | `COUNT()`, `SUM()`, etc. |
| **Group** | Reduces many rows down to fewer rows (one per group) | `GROUP BY` |

Visualizing the result is key. Sketch the shape before writing the query.

## The five aggregate functions

| Function | Returns |
|---|---|
| `COUNT(expr)` | Number of values (NULLs excluded if not `*`) |
| `SUM(col)` | Sum of values |
| `AVG(col)` | Average |
| `MIN(col)` | Minimum |
| `MAX(col)` | Maximum |

`COUNT(*)` counts rows including those with NULLs. `COUNT(col)` counts rows where `col IS NOT NULL`. They differ.

## GROUP BY mental model

```
GROUP BY user_id
  step 1: find the set of unique user_ids
  step 2: assign each row to a group based on its user_id
  step 3: aggregate functions then collapse each group to one row
```

After `GROUP BY user_id`, your result has **one row per user_id**. You can SELECT `user_id` and any aggregate of the other columns. You **cannot** SELECT a non-aggregated column that isn't in the GROUP BY — there'd be no single value to return for the group.

## Worked example

```sql
-- Number of comments per photo
SELECT photo_id, COUNT(*)
FROM comments
GROUP BY photo_id;
```

```
photo_id | count
---------+------
       1 |     3
       2 |     1
       5 |     2
```

## WHERE vs HAVING

Both filter, but at different stages:

| Keyword | Filters | When |
|---|---|---|
| `WHERE` | individual rows | before grouping |
| `HAVING` | groups | after grouping |

```sql
-- Photos with more than 2 comments, considering only photos with id < 100
SELECT photo_id, COUNT(*)
FROM comments
WHERE photo_id < 100              -- per-row filter
GROUP BY photo_id
HAVING COUNT(*) > 2;              -- per-group filter
```

You generally can't use aggregate functions in WHERE — they only exist after grouping. Put aggregate predicates in HAVING.

## Full clause order

```
FROM      → starting set
WHERE     → per-row filter
JOIN      → merge tables (logically along with FROM)
GROUP BY  → group rows
HAVING    → per-group filter
SELECT    → pick columns
ORDER BY  → sort
LIMIT     → cap rows
```

Memorize this. Most "why doesn't my query work" comes from breaking this order — like trying to reference a SELECT alias in WHERE (alias doesn't exist yet).

## Smell test for aggregations

Words like **"most," "average," "least," "total," "per X"** in a question almost always mean an aggregation:

- "most active user" → `COUNT(*) ... GROUP BY user_id ORDER BY count DESC LIMIT 1`
- "average comments per photo" → `AVG(...)` over a sub-aggregation
- "photo with the most comments" → group by photo_id, COUNT, sort, limit

When the question also mentions multiple resources ("the photo with the most comments and the username of its author"), that's aggregation **plus** join.
