# psql cheatsheet

Backslash commands work only inside psql. Most start with `\`.

## Connecting

```
psql                               # connect to current OS user, db = same name
psql -U postgres                   # specific user
psql -h localhost -U me -d mydb    # full
psql "postgresql://me@localhost/mydb"
```

`\q` — quit.

## Listing things

| Command | Shows |
|---|---|
| `\l` | databases |
| `\c dbname` | switch to a database |
| `\dn` | schemas |
| `\dt` | tables in current schema |
| `\dt+` | tables with size info |
| `\dt schema.*` | tables in a specific schema |
| `\dv` | views |
| `\dm` | materialized views |
| `\di` | indexes |
| `\df` | functions |
| `\dx` | installed extensions |
| `\du` | roles/users |
| `\d table_name` | structure of a table |
| `\d+ table_name` | structure with sizes, comments |

## Exploring

| Command | Effect |
|---|---|
| `\timing on` | print time taken for each query |
| `\x on` | expanded display (one column per line — great for wide rows) |
| `\x auto` | expanded only when needed |
| `\pset null '∅'` | display NULL as something visible |
| `\set HISTFILE ~/.psql_history- :DBNAME` | per-DB history files |

## Running scripts

```
\i path/to/file.sql       # run a script
\i db/schema.sql

\o output.txt             # redirect output to a file
SELECT ...;
\o                        # stop redirecting

\copy users TO 'users.csv' CSV HEADER     # client-side CSV export
\copy users FROM 'users.csv' CSV HEADER   # client-side CSV import
```

(`COPY` without backslash is server-side and needs file access on the server.)

## Variables

```
\set v 42
SELECT * FROM posts WHERE id = :v;       # interpolates
SELECT * FROM users WHERE name = :'name'; # quoted string
```

## Editing

```
\e                # open last query in $EDITOR
\ef function_name # edit a function
\ev view_name     # edit a view
```

## Performance

```
EXPLAIN <query>;
EXPLAIN ANALYZE <query>;
EXPLAIN (ANALYZE, BUFFERS) <query>;
EXPLAIN (ANALYZE, FORMAT JSON) <query>;
```

## Common one-liners

```sql
-- Sizes
SELECT pg_size_pretty(pg_database_size(current_database()));
SELECT relname, pg_size_pretty(pg_total_relation_size(oid))
FROM pg_class WHERE relkind = 'r' ORDER BY pg_total_relation_size(oid) DESC LIMIT 10;

-- Active connections
SELECT pid, usename, datname, state, query
FROM pg_stat_activity WHERE state <> 'idle';

-- Kill a runaway query
SELECT pg_cancel_backend(pid);   -- gentle
SELECT pg_terminate_backend(pid); -- hard

-- Locks held
SELECT * FROM pg_locks JOIN pg_stat_activity USING (pid) WHERE NOT granted;

-- Index usage (find unused indexes)
SELECT schemaname, relname, indexrelname, idx_scan
FROM pg_stat_user_indexes ORDER BY idx_scan ASC;

-- Slowest statements (needs pg_stat_statements extension)
SELECT query, calls, total_exec_time, mean_exec_time
FROM pg_stat_statements ORDER BY total_exec_time DESC LIMIT 20;
```

## Help

```
\?            # backslash command help
\h            # SQL syntax help
\h SELECT     # help for SELECT
```
