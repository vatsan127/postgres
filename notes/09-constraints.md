# 09 — Constraints

Constraints are rules the database enforces. They keep bad data out — far more reliably than application-level checks, because every code path eventually hits the same DB.

## Where validation should live

Two layers:

1. **Application validation** — friendly error messages, fast feedback, complex business logic.
2. **Database constraints** — non-negotiable invariants. Last line of defense.

Both. Application validation alone is not enough — bugs, race conditions, and ad-hoc SQL bypass it.

## NOT NULL

```sql
username VARCHAR(40) NOT NULL
```

Forbids NULL in this column. Without it, NULL is allowed by default.

A NULL is not 0, not '', not false — it's "unknown." Most app code doesn't expect NULL. If a column should always have a value, mark it `NOT NULL`.

## DEFAULT

A value to insert when none is given.

```sql
created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
status     VARCHAR(20) NOT NULL DEFAULT 'pending'
```

The default applies on INSERT only when the column is omitted (or explicitly set to `DEFAULT`). Existing rows aren't touched.

## UNIQUE

No two rows can have the same value in this column.

```sql
email VARCHAR(120) NOT NULL UNIQUE
```

Multi-column UNIQUE — values are unique as a combination:

```sql
UNIQUE (follower_id, followee_id)
```

This is what makes our `follows` table reject duplicate follow rows.

NULLs are special: by default, multiple NULLs are allowed (NULLs are considered distinct). Use `UNIQUE NULLS NOT DISTINCT` (PG 15+) if you want at most one NULL.

## PRIMARY KEY

`PRIMARY KEY` = `NOT NULL` + `UNIQUE` + automatically indexed + designated as the table's identity. One per table.

```sql
id SERIAL PRIMARY KEY
```

## FOREIGN KEY

Covered in `notes/03-foreign-keys.md`. The other reference-integrity constraint.

## CHECK

Arbitrary boolean condition that must be true for every row.

```sql
price NUMERIC NOT NULL CHECK (price >= 0)
quantity INTEGER NOT NULL CHECK (quantity > 0)

-- Multi-column:
CONSTRAINT no_self_follow CHECK (follower_id <> followee_id)
```

CHECK constraints can reference any column **on the same row**. They cannot reference other tables (that's what FKs are for) and cannot run subqueries.

## When to use which

| Need | Constraint |
|---|---|
| Column must always have a value | `NOT NULL` |
| Column has a sensible default | `DEFAULT` |
| Each value can only appear once | `UNIQUE` |
| Combination of columns must be unique | `UNIQUE (a, b)` |
| Identity column for the table | `PRIMARY KEY` |
| Value must reference an existing row in another table | `REFERENCES` (FK) |
| Value must satisfy a rule | `CHECK (...)` |

## Adding constraints later

```sql
ALTER TABLE users ADD CONSTRAINT users_email_unique UNIQUE (email);
ALTER TABLE products ADD CONSTRAINT chk_positive_price CHECK (price >= 0);
ALTER TABLE products DROP CONSTRAINT chk_positive_price;
```

Adding a constraint to a table with existing data scans the whole table to verify. On a big table, that's a long lock. Postgres has `NOT VALID` for FKs and CHECKs — adds the constraint without scanning, then `VALIDATE CONSTRAINT` checks new rows immediately and old rows in the background.

## Constraint names

Always name your constraints (`CONSTRAINT my_name UNIQUE (...)`). Auto-generated names are ugly and machine-dependent, which makes migrations and error messages painful.
