# 15 — App architecture (using Postgres from code)

Examples below are Node.js + `pg`-flavored, but the patterns are language-agnostic.

## Connection pooling

Each Postgres connection is a separate OS process (~10MB+ each). Opening one per HTTP request crushes the server.

**Always use a pool.** Most language drivers ship one (`pg.Pool` in Node, `psycopg.ConnectionPool` in Python, `database/sql` in Go, `HikariCP` in Java).

The pool keeps a small fixed number of connections open and hands them out to requests. When a request finishes, the connection returns to the pool.

```javascript
// Node.js example shape
const { Pool } = require('pg');
const pool = new Pool({ host, port, database, user, password, max: 20 });

// per request:
const result = await pool.query('SELECT * FROM users WHERE id = $1', [id]);
```

For high-concurrency apps, add a connection pooler **between** your app and Postgres — `pgbouncer` (most common) or `pgcat`. The app connects to the pooler; the pooler multiplexes onto a smaller number of real Postgres connections.

## Repository / data-access layer

Don't sprinkle SQL across your codebase. Funnel database access through a **repository** layer — one module per resource (`UserRepository`, `PostRepository`).

```javascript
class UserRepository {
    async findById(id)     { return pool.query('SELECT * FROM users WHERE id = $1', [id]); }
    async findByEmail(em)  { return pool.query('SELECT * FROM users WHERE email = $1', [em]); }
    async create({...})    { /* INSERT ... RETURNING * */ }
    async update(id, p)    { /* UPDATE ... */ }
}
```

Why:
- Routes/controllers become readable: `userRepo.findById(id)` instead of inline SQL.
- Easy to swap implementations (real DB, in-memory fake for tests).
- One place to see every query a resource has.
- One place to fix a slow query.

## SQL injection — and how to avoid it

Never build SQL by string concatenation:

```javascript
// VULNERABLE — never do this
const result = await pool.query(`SELECT * FROM users WHERE email = '${email}'`);
```

If `email` is `' OR '1'='1`, the query becomes `SELECT * FROM users WHERE email = '' OR '1'='1'` — returns every user.

**Always use parameterized queries** (placeholders). The driver substitutes safely:

```javascript
// SAFE
const result = await pool.query('SELECT * FROM users WHERE email = $1', [email]);
```

The placeholder syntax depends on the driver:
- Postgres native (`pg`, Python `psycopg`): `$1`, `$2`, ...
- Many ORMs / older drivers: `?`
- Named: `:email` (psycopg with named params)

The principle is the same: **values go through the parameter mechanism, never string-concatenation.**

## Testing with the database

Three approaches, in order of fidelity:

1. **In-memory mock / stub repository** — fastest, lowest fidelity. Tests pass while real SQL is broken.
2. **SQLite or testcontainers Postgres per test run** — slower, real SQL. The test runs against a real DB.
3. **Per-test transaction rollback** — wrap each test in `BEGIN ... ROLLBACK`. Each test sees a clean DB. Fast for many tests in series.

For learning purposes, prefer **#2**. Mocking the DB hides too many bugs.

### Parallel test isolation with schemas

If you run tests in parallel (CI, multi-core), they collide on the same tables. Two patterns:
- **Separate database per worker** — clean, but slow startup.
- **Separate Postgres schema per worker** (covered in `notes/16-namespaces-search-path.md`) — fast, single DB, just change `search_path` per worker.

The second pattern is covered in note 16 (schemas / search_path).

## A typical request flow

```
HTTP request
   │
   ▼
[ Route handler ]
   │
   ▼
[ Service / business logic ]
   │
   ▼
[ Repository ]   ← parameterized SQL only
   │
   ▼
[ Connection pool ]
   │
   ▼
[ Postgres ]
```

Each layer has one job. Mixing them is what makes apps unmaintainable as they grow.

## Errors worth catching

| PG error code | Meaning | What to do |
|---|---|---|
| `23505` | unique violation | Surface as "already exists" to the user |
| `23503` | foreign key violation | Usually a bug — surface as 4xx, log details |
| `23514` | check violation | Surface as validation error |
| `40001` | serialization failure (under SERIALIZABLE) | Retry the transaction |
| `40P01` | deadlock detected | Retry the transaction |
| `08006` | connection failure | Reconnect; retry idempotent operations |

Most drivers expose these as numeric codes. Don't pattern-match on error message text — it changes between PG versions.

## ORMs vs query builders vs raw SQL

| | Pros | Cons |
|---|---|---|
| **Raw SQL** | Full power, transparent perf | More boilerplate, easy to forget parameterization |
| **Query builder** (Knex, sqlx, Squirrel) | Composable, parameterized by default | Still requires SQL knowledge, debug-able |
| **ORM** (Prisma, SQLAlchemy, Hibernate, ActiveRecord) | Object-style, conventions, fast for CRUD | Hides query cost, easy to write N+1s, complex queries fight the abstraction |

A common compromise: ORM for simple CRUD, raw SQL or query builder for anything performance-sensitive or analytical.

Whatever you pick, **always know how to read EXPLAIN ANALYZE** for the queries the tool emits — see `notes/12-query-planner.md`.
