# SQL syntax cheatsheet

Templates you'll reach for constantly.

## SELECT

```sql
SELECT col1, col2, expr AS alias
FROM table_name
WHERE condition
GROUP BY col1
HAVING agg_condition
ORDER BY col1 DESC, col2 ASC
LIMIT n OFFSET m;
```

Evaluation order: `FROM → WHERE → GROUP BY → HAVING → SELECT → ORDER BY → LIMIT`.

## INSERT

```sql
INSERT INTO table_name (col1, col2)
VALUES (v1, v2);

-- Multiple rows
INSERT INTO t (a, b) VALUES (1, 2), (3, 4), (5, 6);

-- From a query
INSERT INTO archive (id, data)
SELECT id, data FROM live WHERE created_at < NOW() - INTERVAL '1 year';

-- Return generated columns
INSERT INTO users (username, email) VALUES (...) RETURNING id, created_at;

-- Upsert
INSERT INTO users (id, email) VALUES (1, 'a@b.com')
ON CONFLICT (id) DO UPDATE SET email = EXCLUDED.email;

INSERT INTO users (id, email) VALUES (1, 'a@b.com')
ON CONFLICT DO NOTHING;
```

## UPDATE

```sql
UPDATE table_name SET col1 = v1, col2 = v2 WHERE cond;

-- Update from a join
UPDATE posts p SET user_id = u.id
FROM users u
WHERE p.legacy_username = u.username;

-- Increment / decrement
UPDATE accounts SET balance = balance - 50 WHERE id = 1;

-- Always include WHERE — without it, every row is updated.
```

## DELETE

```sql
DELETE FROM table_name WHERE cond;
DELETE FROM table_name WHERE id IN (SELECT ...);

-- Without WHERE = all rows. Almost never what you want.
TRUNCATE table_name;     -- faster than DELETE for "everything"
```

## JOIN

```sql
SELECT ... FROM a INNER JOIN b ON a.id = b.a_id;
SELECT ... FROM a LEFT  JOIN b ON a.id = b.a_id;   -- keep all of a
SELECT ... FROM a RIGHT JOIN b ON a.id = b.a_id;   -- keep all of b
SELECT ... FROM a FULL  JOIN b ON a.id = b.a_id;   -- keep both
SELECT ... FROM a CROSS JOIN b;                     -- cartesian
```

## CREATE TABLE

```sql
CREATE TABLE t (
    id          SERIAL PRIMARY KEY,
    name        VARCHAR(100) NOT NULL,
    email       VARCHAR(120) NOT NULL UNIQUE,
    age         INTEGER CHECK (age >= 0),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    parent_id   INTEGER REFERENCES other_table(id) ON DELETE CASCADE
);
```

## ALTER TABLE

```sql
ALTER TABLE t ADD COLUMN status VARCHAR(20) NOT NULL DEFAULT 'active';
ALTER TABLE t DROP COLUMN status;
ALTER TABLE t RENAME COLUMN old TO new;
ALTER TABLE t RENAME TO new_name;

ALTER TABLE t ALTER COLUMN c SET NOT NULL;
ALTER TABLE t ALTER COLUMN c DROP NOT NULL;
ALTER TABLE t ALTER COLUMN c SET DEFAULT '...';
ALTER TABLE t ALTER COLUMN c TYPE INTEGER USING c::INTEGER;

ALTER TABLE t ADD CONSTRAINT name CHECK (...);
ALTER TABLE t ADD CONSTRAINT fk FOREIGN KEY (a_id) REFERENCES a(id);
ALTER TABLE t DROP CONSTRAINT name;
```

## Indexes

```sql
CREATE INDEX idx_t_col ON t (col);
CREATE INDEX idx_t_a_b ON t (a, b);                    -- composite
CREATE UNIQUE INDEX uniq_t_x ON t (x);
CREATE INDEX idx_t_lower_email ON t (lower(email));    -- expression
CREATE INDEX idx_t_active ON t (id) WHERE active;      -- partial
CREATE INDEX CONCURRENTLY idx_name ON t (col);         -- doesn't lock writes

DROP INDEX idx_name;
DROP INDEX CONCURRENTLY idx_name;

-- Index types
CREATE INDEX ON t USING hash (col);   -- equality only
CREATE INDEX ON t USING gin (col);    -- arrays, jsonb, full-text
CREATE INDEX ON t USING gist (col);   -- geometry, ranges
CREATE INDEX ON t USING brin (col);   -- huge naturally-ordered tables
```

## Transactions

```sql
BEGIN;
    -- statements
COMMIT;

BEGIN;
    -- statements
ROLLBACK;

BEGIN;
    SAVEPOINT s1;
    -- ...
    ROLLBACK TO SAVEPOINT s1;
    -- ...
COMMIT;

SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
```

## CTE (WITH)

```sql
WITH popular AS (
    SELECT post_id, COUNT(*) AS c FROM likes GROUP BY post_id HAVING COUNT(*) > 10
)
SELECT p.*, popular.c
FROM posts p JOIN popular ON popular.post_id = p.id;

-- Recursive
WITH RECURSIVE tree AS (
    SELECT id, parent_id, 1 AS depth FROM categories WHERE parent_id IS NULL
    UNION ALL
    SELECT c.id, c.parent_id, t.depth + 1
    FROM categories c JOIN tree t ON c.parent_id = t.id
)
SELECT * FROM tree;
```

## Window functions

```sql
SELECT
    user_id,
    created_at,
    content,
    ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY created_at DESC) AS rn,
    RANK()       OVER (PARTITION BY user_id ORDER BY likes DESC) AS r,
    LAG(content) OVER (PARTITION BY user_id ORDER BY created_at) AS prev_post,
    SUM(likes)   OVER (PARTITION BY user_id) AS total_likes
FROM posts;
```

`PARTITION BY` = group within. `ORDER BY` inside `OVER` = the ordering for ranking / LAG / LEAD.
