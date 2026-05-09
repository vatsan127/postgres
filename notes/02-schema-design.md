# 02 — Schema design

Worked example: photo-sharing app (`users`, `photos`, `comments`, `likes`).

## Why many tables?

SQL databases are **relational**. Different types of records relate to each other. Storing different types in different tables lets you write flexible queries — and you don't know all the queries you'll need when you first design the app.

Almost no real database has only one table.

## Database design process

1. **What kind of thing are we storing?** → table name (plural, snake_case: `users`, `photos`).
2. **What properties does it have?** → columns.
3. **What type of data does each property hold?** → column types (`INTEGER`, `VARCHAR(50)`, `TIMESTAMP`, etc.).
4. **How does it relate to other things?** → foreign keys.

Common features (auth, comments, upvotes, likes) have conventional table names. You're rarely the first person to build them — pattern-match.

## The four relationships

| | Direction | Example |
|---|---|---|
| **One-to-many** | A user has many photos | one user → many photos |
| **Many-to-one** | A photo has one user | many photos → one user |
| **One-to-one** | A country has one capital | rare in practice |
| **Many-to-many** | Students ↔ classes | needs a junction table |

One-to-many and many-to-one are the same relationship described from opposite sides.

More examples of one-to-many / many-to-one:

| has many | has one |
|---|---|
| Boat → crew members | crew member → boat |
| School → students | student → school |
| Company → employees | employee → company |

## Where the foreign key goes

**The "many" side gets the foreign key column.** A photo has one user, so `photos` gets `user_id`. A comment has one photo and one user, so `comments` gets both `photo_id` and `user_id`.

```
photos                      users
  id                          id
  url                         username
  user_id  ──────────────►    email
```

## Many-to-many uses a junction table

Two FKs, no other columns required (though you can add metadata like `created_at`):

```
users ↔ users (follows):
  follows
    follower_id  → users.id
    followee_id  → users.id

users ↔ posts (likes):
  likes
    user_id  → users.id
    post_id  → posts.id
```

## One-to-one is rare and weird

Looks like a one-to-many where the "many" side has a UNIQUE constraint on the FK. Most things you'd model as one-to-one (`user → driver_license`, `country → capital`) can also live as columns on one of the two tables. Use a separate table only when there's a real reason (optional record, security boundary, very different lifecycles).

## Primary keys

- Every row in every table has one primary key.
- No two rows in the same table share a PK value.
- 99% of the time called `id`.
- Either `INTEGER` (with a sequence — `SERIAL` / `BIGSERIAL`) or `UUID`.
- Will never change.

## Foreign keys

- A row only has an FK if it belongs to another record.
- Many rows in the same table can share an FK value (the "many" side).
- Named like `xyz_id` (e.g., `user_id`, `photo_id`).
- Equal to the primary key of the referenced row.
- Will change if the relationship changes.

## Worked schema (photo-sharing)

```
users
  id, username, email

photos
  id, url, user_id → users.id          -- photo has one user

comments
  id, contents, user_id → users.id,    -- comment has one user
                photo_id → photos.id   -- comment has one photo

likes
  user_id  → users.id                  -- many-to-many
  post_id  → posts.id
```

This pattern — users own posts/photos; comments and likes attach to both users and posts — is the same shape as Twitter, Reddit, Hacker News, Instagram. Worth internalizing.
