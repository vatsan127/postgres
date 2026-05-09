# Postgres types cheatsheet

Quick reference. For the deeper "when to use which" story see `notes/08-data-types.md`.

## Numeric

| Type | Bytes | Range | Use for |
|---|---|---|---|
| `SMALLINT` (`INT2`) | 2 | ±32K | Tiny counters |
| `INTEGER` (`INT`, `INT4`) | 4 | ±2.1B | Default integer |
| `BIGINT` (`INT8`) | 8 | ±9.2 quintillion | IDs at scale, big sums |
| `SERIAL` | 4 | auto-incr INT | Small/medium PKs |
| `BIGSERIAL` | 8 | auto-incr BIGINT | Scaled PKs |
| `NUMERIC(p, s)` / `DECIMAL` | variable | exact | **Money. Always.** |
| `REAL` | 4 | ~6 digits | Approximate |
| `DOUBLE PRECISION` | 8 | ~15 digits | Approximate |

## String

| Type | Cap | Notes |
|---|---|---|
| `CHAR(n)` | n | Pads with spaces. Avoid. |
| `VARCHAR(n)` | n | Errors on overlong input. |
| `VARCHAR` | none | Same as TEXT. |
| `TEXT` | none | Default for free-form text. |

In Postgres, **all variable-length strings have the same performance** — pick by intended length cap.

## Boolean

| Type | Accepts |
|---|---|
| `BOOLEAN` | `true/false`, `t/f`, `1/0`, `yes/no` |

## Date / time

| Type | Stores |
|---|---|
| `DATE` | Y-M-D |
| `TIME` | H:M:S |
| `TIMESTAMP` | date + time, no tz |
| `TIMESTAMPTZ` | date + time + tz awareness ← **default to this** |
| `INTERVAL` | duration: `'1 day 3 hours'` |

```sql
NOW()                                 -- TIMESTAMPTZ
CURRENT_DATE                          -- today
NOW() - INTERVAL '7 days'             -- a week ago
EXTRACT(year FROM created_at)         -- pull a part
DATE_TRUNC('month', created_at)       -- floor to month
AGE(NOW(), created_at)                -- INTERVAL difference
```

## JSON

| Type | Storage |
|---|---|
| `JSON` | text; reparses on read |
| `JSONB` | binary; **always use this** |

```sql
data ->> 'name'           -- text value
data -> 'metadata'        -- JSONB sub-document
data #>> '{a, b, c}'      -- text at deep path
data @> '{"k":"v"}'       -- contains? (uses GIN index)
data ? 'key'              -- has top-level key?
jsonb_array_elements(data->'tags')  -- expand array

CREATE INDEX ON t USING gin (data);                         -- index whole jsonb
CREATE INDEX ON t USING gin (data jsonb_path_ops);          -- smaller, fewer ops
CREATE INDEX ON t ((data ->> 'type'));                      -- index a single path
```

## Arrays

```sql
tags TEXT[]
INSERT INTO t (tags) VALUES ('{"red","green","blue"}');
SELECT * FROM t WHERE 'red' = ANY (tags);
SELECT * FROM t WHERE tags @> ARRAY['red', 'green'];   -- contains all
SELECT unnest(tags) FROM t;                            -- expand to rows
```

## UUID

```sql
id UUID DEFAULT gen_random_uuid()    -- requires pgcrypto in older PG; built-in in PG 13+
```

UUIDv4 = random. UUIDv7 (PG 17+ via extension) = time-ordered, better for index locality.

## Other useful

| Type | Use for |
|---|---|
| `BYTEA` | Raw bytes |
| `INET` / `CIDR` | IP addresses |
| `MACADDR` | MAC addresses |
| `MONEY` | **Don't.** Locale-dependent. Use `NUMERIC` instead. |
| `BIT(n)` / `BIT VARYING` | Bit strings |
| `TSVECTOR` | Full-text search |
| `XML` | XML data |
| Range types: `INT4RANGE`, `TSRANGE`, etc. | Ranges (e.g., booking windows) |

## NULL

```sql
WHERE col IS NULL
WHERE col IS NOT NULL
COALESCE(col, 'default')                -- first non-null
NULLIF(a, b)                            -- NULL if a = b, else a
```

`col = NULL` is always NULL (never true). Use `IS NULL`.

`NOT IN (subquery)` returns nothing if the subquery contains NULL. Use `NOT EXISTS`.
