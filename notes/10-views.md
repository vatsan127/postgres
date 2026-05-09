# 10 — Views & materialized views

## Plain views

A **view** is a saved query that you can SELECT from like a table. The view doesn't store data — it re-runs the underlying query each time.

```sql
CREATE VIEW popular_posts AS
SELECT p.id, p.content, COUNT(l.user_id) AS like_count
FROM posts p
LEFT JOIN likes l ON l.post_id = p.id
GROUP BY p.id, p.content;

SELECT * FROM popular_posts WHERE like_count > 10;
```

Use views to:
- Hide complex joins behind a friendly name.
- Provide a stable interface to changing schemas.
- Restrict what columns/rows users can see (security).

## Pros and cons

**Pros:**
- Queries against the view are always up-to-date.
- The underlying query is in one place — change once, everyone sees it.

**Cons / downsides:**
- Re-runs every time. Expensive views are expensive **every** call.
- Can hide what's really happening — `SELECT * FROM v` looks cheap but might join 5 tables.

## Materialized views

A **materialized view** stores the result of the query physically, like a real table. It doesn't update automatically — you refresh it manually:

```sql
CREATE MATERIALIZED VIEW popular_posts AS
SELECT p.id, p.content, COUNT(l.user_id) AS like_count
FROM posts p
LEFT JOIN likes l ON l.post_id = p.id
GROUP BY p.id, p.content;

REFRESH MATERIALIZED VIEW popular_posts;
-- or: REFRESH MATERIALIZED VIEW CONCURRENTLY popular_posts;  (no read lock)
```

Materialized views are useful when:
- The underlying query is expensive.
- The data only needs to be fresh "every X minutes," not real-time.
- Many readers query the same expensive aggregation.

## View vs materialized view — quick guide

| | View | Materialized view |
|---|---|---|
| Storage | None (just the query) | Stores result rows |
| Freshness | Always live | Stale until refreshed |
| Read cost | Same as the underlying query | Like reading a table |
| Write cost | None | Refresh cost on every refresh |
| Indexable | No (but can index underlying tables) | Yes — `CREATE INDEX` on the matview |

## CONCURRENTLY refresh

Plain `REFRESH MATERIALIZED VIEW` takes an exclusive lock — readers wait. `REFRESH ... CONCURRENTLY` builds the new version alongside, then swaps. Requires a UNIQUE index on the matview.

```sql
CREATE UNIQUE INDEX ON popular_posts (id);
REFRESH MATERIALIZED VIEW CONCURRENTLY popular_posts;
```

Use the concurrent form in production. It costs more and runs longer, but doesn't block reads.

## When NOT to use a materialized view

- The query is fast enough that re-running is fine. (Most aren't worth materializing.)
- You need real-time freshness. (Use a view, or denormalize via triggers.)
- Storage is precious — the matview duplicates data.

A common middle ground: a regular table populated by a scheduled job (`pg_cron` or external scheduler) — same idea, more control.
