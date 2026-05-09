# 16 — Schemas, namespaces, search_path

## "Schema" is overloaded

In SQL, **schema** has two meanings:

1. *The structure of your tables* — colloquial usage. "Our schema has users and posts."
2. *A namespace inside a database* — the technical meaning. This is what's covered here.

Both Postgres and other databases use both meanings. Annoying, but be aware.

## Postgres schemas (the namespace kind)

A Postgres database contains one or more **schemas** (namespaces). Each schema contains tables, views, functions, etc. Tables in different schemas can have the same name.

```
Database: socialnetwork
   │
   ├── schema: public         ← default schema, where everything lives unless told otherwise
   │     ├── users
   │     ├── posts
   │     └── comments
   │
   ├── schema: analytics
   │     └── daily_active_users
   │
   └── schema: test_worker_3
         ├── users            ← different table, same name
         ├── posts
         └── comments
```

To reference a table in a non-current schema, use `schema.table`:

```sql
SELECT * FROM analytics.daily_active_users;
SELECT * FROM test_worker_3.users;
```

## search_path

`search_path` is a per-session setting that controls where unqualified names are resolved.

```sql
SHOW search_path;
-- "$user", public

SELECT * FROM users;          -- looks in $user, then public
```

The default (`"$user", public`) means: first try a schema named after your username, then fall back to `public`. Most projects ignore the per-user schema and just use `public`.

You can change it for a session:

```sql
SET search_path TO test_worker_3, public;
SELECT * FROM users;          -- now resolves to test_worker_3.users
```

Or per-database, per-role, etc.

## Why this matters: parallel tests

The pattern: you want to run your test suite in parallel without tests stepping on each other's data. Three options:

| Option | Cost |
|---|---|
| **Separate database per worker** | Slow startup, each DB needs its own connection setup, schema migrations applied separately |
| **Separate schema per worker** | Fast — same DB, same connection, just change `search_path` |
| **Wrap each test in a transaction and rollback** | Even faster, but breaks if your code already uses transactions |

The schema-per-worker pattern:

```
Database: socialnetwork
   │
   ├── public                ← migrations applied here once
   │
   ├── test_worker_1         ← cloned from public, used by worker 1
   ├── test_worker_2
   └── test_worker_3
```

Each worker sets `search_path` to its dedicated schema before running. No qualifier changes in the test code — the same `SELECT * FROM users` resolves differently for each worker.

## Creating and using schemas

```sql
CREATE SCHEMA analytics;
CREATE SCHEMA test_worker_3 AUTHORIZATION test_user;

-- Create a table in a specific schema
CREATE TABLE analytics.events (...);

-- Drop a schema (and everything in it)
DROP SCHEMA analytics CASCADE;

-- Move a table between schemas
ALTER TABLE public.audit_log SET SCHEMA analytics;
```

## When to use schemas (besides tests)

- **Multi-tenancy** — one schema per customer. Pro: hard data isolation, simple queries. Con: schema migrations × N tenants.
- **Logical grouping** — separate `auth`, `billing`, `analytics`, `audit` even within a single tenant.
- **Read-only / analytics replicas** — materialized aggregates in a separate `reporting` schema.
- **Versioning APIs** — `api_v1.users`, `api_v2.users` for different shapes of the same underlying data.

## Schema permissions

Schemas are also permission boundaries — a useful security feature. You can grant access to a schema and revoke it from another:

```sql
GRANT USAGE ON SCHEMA analytics TO reporting_user;
GRANT SELECT ON ALL TABLES IN SCHEMA analytics TO reporting_user;
REVOKE ALL ON SCHEMA public FROM reporting_user;
```

## Don't overuse schemas

For a small or medium app, **use only `public`**. Adding schemas without a clear reason just makes everything more verbose. Reach for them when you have a specific reason: tests, multi-tenancy, security boundaries, big logical separations.
