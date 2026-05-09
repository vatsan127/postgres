# 07 — When to pick which

## When MySQL is better

1. **Simple, high-volume OLTP web apps** — classic CRUD, lots of small reads/writes, simple queries. WordPress, forums, basic SaaS dashboards.
2. **Read-heavy with many replicas** — MySQL replication is dead simple to operate.
3. **Massive connection counts without a pooler** — thread-per-connection scales more gracefully than process-per-connection.
4. **Update-heavy on wide rows with many indexes** — the Uber case. In-place updates + PK-based secondary indexes mean less write amplification.
5. **You want the boring, well-trodden path** — more hosting providers, more StackOverflow answers, lower operational risk.
6. **Storage engine flexibility matters** — pluggable engines per table (in-memory, columnar, etc.). Niche but real.

## When PostgreSQL is better

1. **Complex queries / analytics-ish workloads** — window functions, recursive CTEs, lateral joins, sophisticated planner.
2. **Rich data types** — JSONB (query and index inside JSON), arrays, ranges, hstore, custom types, PostGIS for geospatial.
3. **Strong correctness / data integrity** — strict SQL adherence, real CHECK constraints, transactional DDL (`ALTER TABLE` inside a transaction can be rolled back), no silent truncation.
4. **Full-text search built in** — good enough that many apps skip Elasticsearch entirely until they hit real scale.
5. **Extensibility** — `pg_stat_statements`, **`pgvector`** (huge for AI/RAG), `TimescaleDB`, `Citus`, `pg_cron`, `pgcrypto`. You can extend Postgres without forking it.
6. **Mixed OLTP + lightweight analytics in one DB** — run reports against operational data without a separate warehouse.
7. **Concurrent writes with complex transactions** — MVCC + Serializable Snapshot Isolation that actually works.
8. **AI / vector search** — `pgvector` is the default for embedding storage in RAG/LLM apps in 2026.

## Quick decision heuristic

| If your app is mostly… | Pick |
|---|---|
| Simple CRUD, lots of reads, easy ops | **MySQL** |
| Anything with complex queries, JSON, geo, vectors, or analytics | **Postgres** |
| Huge write volume on wide indexed tables | **MySQL** (or sharded Postgres with care) |
| You're not sure | **Postgres** — safer default in 2026 |

## The honest meta-answer

In 2026, for a brand-new project, **Postgres is the default unless you have a specific reason to choose MySQL.** The feature gap has widened (especially with `pgvector` and JSONB), and managed Postgres (RDS, Supabase, Neon, Crunchy) has erased most of the historical ops disadvantages.
