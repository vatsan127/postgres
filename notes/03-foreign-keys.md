# 03 — Foreign keys

## What an FK does

A foreign key column **references** the primary key of another table. The DB enforces:
- You can't insert a row whose FK points at a non-existent record (referential integrity).
- You can't delete a referenced row without telling the DB what to do with the dependents.

Without an FK, nothing stops you from inserting `photos.user_id = 999` when no user 999 exists. With one, the insert fails.

## Three insert scenarios

| Scenario | Outcome |
|---|---|
| Insert photo referencing an existing user | Works |
| Insert photo with `user_id = NULL` | Works (NULL means "no relationship"; only blocked by `NOT NULL`) |
| Insert photo referencing a non-existent user | **Error** (FK violation) |

## ON DELETE behaviour

When you delete a user that still has photos, what should happen to the photos?

| Option | Behaviour |
|---|---|
| `ON DELETE NO ACTION` (default) | Throw an error. Same as RESTRICT in most cases. |
| `ON DELETE RESTRICT` | Throw an error. |
| `ON DELETE CASCADE` | Delete the photos too. |
| `ON DELETE SET NULL` | Set the photos' `user_id` to NULL. |
| `ON DELETE SET DEFAULT` | Set to the column default, if one is defined. |

## Choosing an option

- **`CASCADE`** — when the dependent row only makes sense in the context of its parent. A comment has no meaning without its post. Likes have no meaning without their user.
- **`SET NULL`** — when you want to keep historical records but lose the link. Orders should survive a user deletion.
- **`RESTRICT` / `NO ACTION`** — when the relationship is so important that deletion should be blocked entirely. Forces explicit cleanup.

In our sample schema (`db/schema.sql`), `posts → users`, `comments → users/posts`, and `likes → users/posts` all use `ON DELETE CASCADE` because none of those records make sense without their parent.

## SQL syntax

```sql
CREATE TABLE photos (
    id SERIAL PRIMARY KEY,
    url VARCHAR(200) NOT NULL,
    user_id INTEGER REFERENCES users(id) ON DELETE CASCADE
);
```

Add an FK to an existing table:

```sql
ALTER TABLE photos
    ADD CONSTRAINT fk_photos_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE;
```

## A note on indexing FKs

Postgres **does not automatically index foreign-key columns.** If you'll filter or join on the FK (you almost always will), add an index yourself:

```sql
CREATE INDEX idx_photos_user_id ON photos(user_id);
```

Without it, joining `users` to `photos` will seq-scan `photos` for every user row.
