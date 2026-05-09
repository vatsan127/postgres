# 14 — Migrations

## Why migrations exist

Schema changes need to be:
1. **Repeatable** — apply the same change to dev, staging, production.
2. **Versioned** — know which changes have been applied.
3. **Reversible** — undo if something goes wrong.
4. **Reviewable** — visible in code review, not buried in someone's pgAdmin history.

Manually editing the schema in pgAdmin breaks all of these. Migrations files solve all four.

## What a migration file looks like

Two parts: **up** (apply the change) and **down** (undo it).

```sql
-- Migration 0001 — up
CREATE TABLE comments (
    id SERIAL PRIMARY KEY,
    created_at TIMESTAMP,
    updated_at TIMESTAMP,
    contents VARCHAR(240)
);

-- Migration 0001 — down
DROP TABLE comments;

-- Migration 0002 — up
ALTER TABLE comments RENAME COLUMN contents TO body;

-- Migration 0002 — down
ALTER TABLE comments RENAME COLUMN body TO contents;
```

A migration tool (`flyway`, `liquibase`, `golang-migrate`, `node-pg-migrate`, `dbmate`, frameworks like Rails / Django / Laravel migrations) tracks which migrations have run by storing applied versions in a small metadata table.

## The deploy flow

```
   ┌─ start deploy ──────────────────────────────────────────────────┐
   │                                                                 │
   │   1. New code is staged on the server                           │
   │   2. Run all pending migrations against the live DB             │
   │   3. Switch traffic to new code                                 │
   │                                                                 │
   └─────────────────────────────────────────────────────────────────┘
```

Migrations run **before** the new code starts taking traffic. The DB schema is always at-or-ahead of what the running code expects.

## Forward-only vs reversible

Two schools of thought:

- **Reversible (up/down):** every migration has a `down`. Useful in development for trying things; rarely used in production (once data exists, "undo" usually loses it).
- **Forward-only:** migrations only go up. To "undo," you write a new migration that reverses the change. Production reality.

Most modern teams write forward-only in production. The `down` is mostly for local dev.

## Schema migrations vs data migrations

| | Schema migration | Data migration |
|---|---|---|
| Changes | Structure (tables, columns, indexes, constraints) | Existing rows |
| Example | `ALTER TABLE users ADD COLUMN status VARCHAR(20);` | `UPDATE users SET status = 'active' WHERE created_at > '...';` |
| Speed | Usually fast (some are slow — see below) | Can be very slow on big tables |
| Reversibility | Often easy | Often impossible (lossy) |

**Don't bundle big data migrations with schema migrations.** Schema migrations should be quick. Big backfills should run as separate jobs after the schema is in place.

## Slow / dangerous schema operations

Some `ALTER TABLE` operations rewrite the whole table or take an `ACCESS EXCLUSIVE` lock — disastrous on big tables in production.

| Operation | Cost |
|---|---|
| Add a nullable column with no default | Cheap (metadata-only since PG 11) |
| Add a column with a non-volatile default | Cheap (PG 11+) |
| Add a column with a volatile default | Rewrites the whole table |
| Add `NOT NULL` to existing column | Scans the whole table; takes ACCESS EXCLUSIVE |
| Add a CHECK constraint | Scans the whole table to validate |
| Add an FK | Validates references — table scan unless `NOT VALID` |
| Drop a column | Cheap (metadata-only; space reclaimed by VACUUM) |
| Change column type | Often rewrites the table |
| Create an index | Locks writes unless `CREATE INDEX CONCURRENTLY` |

Patterns to avoid the lock:

```sql
-- Add CHECK without scan
ALTER TABLE x ADD CONSTRAINT ck CHECK (...) NOT VALID;
ALTER TABLE x VALIDATE CONSTRAINT ck;

-- Add FK without scan
ALTER TABLE x ADD CONSTRAINT fk ... NOT VALID;
ALTER TABLE x VALIDATE CONSTRAINT fk;

-- Add index without locking writes
CREATE INDEX CONCURRENTLY idx_name ON x(col);
```

## Transactional migrations

Postgres has **transactional DDL**: most `CREATE`/`ALTER`/`DROP` work inside a transaction. If anything in the migration fails, the whole thing rolls back. (Notable exception: `CREATE INDEX CONCURRENTLY` cannot run inside a transaction.)

```sql
BEGIN;
    ALTER TABLE users ADD COLUMN status VARCHAR(20);
    UPDATE users SET status = 'active' WHERE created_at > '2026-01-01';
    ALTER TABLE users ALTER COLUMN status SET NOT NULL;
COMMIT;
```

If the UPDATE fails halfway, the column addition is also rolled back. Most other databases (looking at MySQL) can't do this — they auto-commit DDL, leaving you in a half-migrated state.

## Migration filenames

Always use a sortable timestamp prefix or a sequence number:

```
20260509_1430_create_comments.sql
20260509_1530_rename_contents_to_body.sql
```

Avoid numeric prefixes alone (`001_x.sql`, `002_x.sql`) on multi-developer projects — too easy to collide. Timestamp prefixes never collide.

## The discipline

- **Every schema change goes through a migration.** No exceptions.
- **Migrations are immutable once merged.** If a migration is wrong, write a new one. Don't edit the old file — others may have already run it.
- **Test migrations against a copy of production data,** not just the dev DB. Edge-case data exposes bad migrations.
- **Time large migrations.** A migration that takes 30 minutes locks the deploy for 30 minutes.
