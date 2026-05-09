# PostgreSQL & SQL Learning Workspace

A personal learning workspace for PostgreSQL and SQL. Reference material organized as theory + study notes + cheatsheets, plus a small sample database.

## How it's organized

```
concepts/     — theory: how PG works internally, why design decisions matter.
notes/        — study notes, one file per topic.
cheatsheets/  — quick reference: psql commands, syntax, types, EXPLAIN.
db/           — schema + seed for the social-network sample database.
```

## How to use it

Two entry points:

- **Read theory first** → `concepts/INDEX.md`. Eight short articles building from PG-vs-MySQL up to the Uber case study and subqueries.
- **Browse topic notes** → `notes/INDEX.md`. One file per topic, summarized in plain text.

Cheatsheets in `cheatsheets/` are for quick lookup once you've read the relevant theory.

## Setup

```powershell
# 1. Configure your connection
Copy-Item .env.example .env
# Edit .env with your host, port, db name, user, password

# 2. Load schema + seed data
psql -f db/schema.sql
psql -f db/seed.sql

# 3. (anytime) drop & recreate from scratch
./db/reset.ps1
```

If you don't have psql on PATH, use pgAdmin: File → Open SQL → run `db/schema.sql`, then `db/seed.sql`.

## The sample database

A small social network — enough surface area for joins, aggregations, indexes, transactions, and schema-design tradeoffs without becoming overwhelming.

```
users     — id, username, email, created_at
posts     — id, user_id, content, created_at
follows   — follower_id, followee_id           (many-to-many on users)
likes     — user_id, post_id                    (many-to-many user↔post)
comments  — id, user_id, post_id, body, created_at
```

Relationships:
- `users` has-many `posts`, `comments`, `likes`
- `posts` has-many `comments`, `likes`
- `users` ↔ `users` many-to-many via `follows`
- `users` ↔ `posts` many-to-many via `likes`

## Conventions

- Concepts files in `concepts/` are numbered to indicate reading order — the storage chain (MVCC → heap → indexes → IOT) builds on itself.
- Notes in `notes/` are independent topic summaries; read in any order.

## Progress tracker

Mark topics as you work through them.

### Topic notes
- [ ] SQL basics — `notes/01-sql-basics.md`
- [ ] Schema design — `notes/02-schema-design.md`
- [ ] Foreign keys — `notes/03-foreign-keys.md`
- [ ] Joins — `notes/04-joins.md`
- [ ] Aggregations — `notes/05-aggregations.md`
- [ ] Subqueries — `notes/06-subqueries.md`
- [ ] Set operations — `notes/07-set-operations.md`
- [ ] Data types — `notes/08-data-types.md`
- [ ] Constraints — `notes/09-constraints.md`
- [ ] Views & materialized views — `notes/10-views.md`
- [ ] Indexes — internals — `notes/11-indexes-internals.md`
- [ ] Query planner — `notes/12-query-planner.md`
- [ ] Transactions — `notes/13-transactions.md`
- [ ] Migrations — `notes/14-migrations.md`
- [ ] App architecture — `notes/15-app-architecture.md`
- [ ] Schemas / namespaces / search_path — `notes/16-namespaces-search-path.md`

### Concepts
- [ ] Postgres vs MySQL — `concepts/01-postgres-vs-mysql.md`
- [ ] MVCC in Postgres — `concepts/02-mvcc-in-postgres.md`
- [ ] Heap, blocks, tuples — `concepts/03-heap-blocks-tuples.md`
- [ ] Secondary indexes — `concepts/04-secondary-indexes.md`
- [ ] Index-organized tables — `concepts/05-index-organized-tables.md`
- [ ] Uber: Postgres → MySQL case study — `concepts/06-uber-postgres-to-mysql.md`
- [ ] When to pick which — `concepts/07-when-to-pick-which.md`
- [ ] Subqueries & correlated subqueries — `concepts/08-subqueries-and-correlated.md`
