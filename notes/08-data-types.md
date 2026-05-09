# 08 — Data types

The most-used Postgres types, when to use each, and the gotchas.

## Numbers

| Type | Range | Use for |
|---|---|---|
| `SMALLINT` | -32K to 32K (2 bytes) | Tiny counters, enum-like flags |
| `INTEGER` (`INT`, `INT4`) | -2.1B to 2.1B (4 bytes) | The default integer |
| `BIGINT` (`INT8`) | -9.2 quintillion (8 bytes) | When INTEGER might run out — IDs at scale, large sums |
| `SERIAL` | auto-increment INTEGER | Primary keys (small/medium) |
| `BIGSERIAL` | auto-increment BIGINT | Primary keys at scale |
| `NUMERIC(p, s)` / `DECIMAL` | Arbitrary precision | **Money.** Always. Never use float for money. |
| `REAL` (4-byte float) | ~6 digits precision | Approximate calculations, scientific data |
| `DOUBLE PRECISION` (8-byte float) | ~15 digits precision | Same |

**Rules of thumb:**
- IDs → `SERIAL` for small projects, `BIGSERIAL` for anything that might grow, or `UUID` for distributed systems.
- Money → `NUMERIC` (or store as integer cents).
- Scientific / approximate → `REAL` or `DOUBLE PRECISION`.

## Strings (character types)

| Type | Behaviour |
|---|---|
| `CHAR(n)` | Fixed length; pads with spaces. **Avoid.** |
| `VARCHAR(n)` | Variable length, max `n`. Errors on too-long input. |
| `VARCHAR` (no length) | Variable length, no upper bound. Same as `TEXT`. |
| `TEXT` | Variable length, no upper bound. The default for free-form text. |

Postgres-specific quirk: there is **no performance difference** between `VARCHAR(n)`, `VARCHAR`, and `TEXT` — they all use the same underlying storage. Use `VARCHAR(n)` when you want a length cap as a constraint; use `TEXT` for arbitrary text.

(In MySQL, the choice has performance implications. In Postgres, it's just a constraint matter.)

## Boolean

```sql
column_name BOOLEAN
```

Accepts `TRUE`/`FALSE`, `true`/`false`, `'t'`/`'f'`, `1`/`0`, `'yes'`/`'no'` on input. Returns `t`/`f` in psql output.

## Dates and times

| Type | Stores | Example |
|---|---|---|
| `DATE` | Y-M-D, no time | `2026-05-09` |
| `TIME` | H:M:S, no date | `13:45:30` |
| `TIMESTAMP` | Date + time, **no timezone** | `2026-05-09 13:45:30` |
| `TIMESTAMPTZ` (TIMESTAMP WITH TIME ZONE) | Date + time + timezone awareness | `2026-05-09 13:45:30+05:30` |
| `INTERVAL` | A duration | `1 day 3 hours` |

**Default to `TIMESTAMPTZ`.** The without-tz version stores the literal string and assumes you know what timezone it's in. The with-tz version stores the moment in UTC and converts to the session's timezone on display. The latter is almost always what you want.

```sql
NOW()                -- current TIMESTAMPTZ
CURRENT_DATE         -- today's date
CURRENT_TIMESTAMP    -- same as NOW()

NOW() - INTERVAL '7 days'    -- a week ago
NOW() + INTERVAL '1 hour'

EXTRACT(year FROM created_at)        -- pull a part out
DATE_TRUNC('month', created_at)      -- floor to month
```

## JSON / JSONB

| Type | Storage |
|---|---|
| `JSON` | Stored as text; reparses on every read |
| `JSONB` | Parsed binary; **always use this** |

`JSONB` lets you query inside the document and create indexes on JSON paths. Among Postgres's superpowers.

```sql
SELECT data ->> 'name' FROM events WHERE data ->> 'type' = 'click';
CREATE INDEX idx_events_type ON events ((data ->> 'type'));
```

## Other useful types

- `UUID` — 128-bit unique IDs. Generate with `gen_random_uuid()`.
- `BYTEA` — raw bytes (file contents, etc.).
- `INET` / `CIDR` — IP addresses with built-in operators.
- `ARRAY` — `INTEGER[]`, `TEXT[]`, etc. Niche but powerful.
- `ENUM` — fixed set of string values, typed.

## NULL is not a value

NULL means "unknown." Comparisons with NULL return NULL (not true, not false):

```sql
NULL = NULL          -- NULL, not TRUE
NULL <> 5            -- NULL
column IS NULL       -- TRUE if column is NULL
column IS NOT NULL   -- TRUE if column is not NULL
```

This trips up `NOT IN` (see concept 08). Use `IS NULL` / `IS NOT NULL` for null checks; never `=` or `<>`.
