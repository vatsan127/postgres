# 04 — Joins

Worked example: `users`, `photos`, `comments`.

## Why joins exist

The more tables you have, the more interesting questions you can answer. Aggregations alone reduce many rows to one value. Joins **merge rows from different related tables** into a single result.

Rule of thumb: if a question involves data from multiple resources (`comments + their authors`, `photos + their commenters`), use a join.

## The basic shape

```sql
SELECT photos.url, comments.contents
FROM photos
JOIN comments ON comments.photo_id = photos.id;
```

- `FROM` names the left table.
- `JOIN` adds the right table.
- `ON` is the join condition — usually `right.fk = left.id`.

## The four join types

Setup: `photos` has a row whose `user_id` doesn't match any user, and one user has no photos.

| Join | Includes |
|---|---|
| `INNER JOIN` (or just `JOIN`) | Rows with a match on **both sides** |
| `LEFT JOIN` (= `LEFT OUTER JOIN`) | All rows from the left, with NULLs where the right has no match |
| `RIGHT JOIN` | All rows from the right, with NULLs where the left has no match |
| `FULL JOIN` | All rows from both — NULLs where either side has no match |

Visual:

```
photos        users
  P1 → u2       u1
  P2 → u3       u2
  P3 → u1       u3
  P4 → NULL     u4 (no photos)

INNER:  P1+u2, P2+u3, P3+u1                       (no nulls anywhere)
LEFT:   P1+u2, P2+u3, P3+u1, P4+NULL              (keeps the orphaned photo)
RIGHT:  P1+u2, P2+u3, P3+u1,        NULL+u4       (keeps the photoless user)
FULL:   P1+u2, P2+u3, P3+u1, P4+NULL, NULL+u4     (keeps both)
```

## Order matters between FROM and JOIN

For LEFT/RIGHT joins, the table order changes the result:

```sql
SELECT url, username FROM photos LEFT JOIN users ON users.id = photos.user_id;
-- All photos, including the one with NULL user_id

SELECT url, username FROM users LEFT JOIN photos ON photos.user_id = users.id;
-- All users, including the photoless one
```

A LEFT JOIN and a RIGHT JOIN are mirror images of each other. Many people stick to LEFT JOIN and just reorder tables.

## Disambiguating columns

When two tables have a column with the same name (`id`, `user_id`), you must qualify:

```sql
SELECT photos.id, users.id, ...
FROM photos JOIN users ON users.id = photos.user_id;
```

`AS` lets you alias tables for shorter names:

```sql
SELECT p.id, u.id
FROM photos AS p
JOIN users AS u ON u.id = p.user_id;
```

## Three-table joins

Chain JOINs to bring more tables in. To list each comment's text, the URL of the photo it was on, and the username of the commenter:

```sql
SELECT c.contents, p.url, u.username
FROM comments c
JOIN photos p ON p.id = c.photo_id
JOIN users  u ON u.id = c.user_id;
```

## Real example: "find users who commented on their own photos"

```sql
SELECT p.url, c.contents
FROM comments c
JOIN photos p ON p.id = c.photo_id
WHERE c.user_id = p.user_id;
```

The trick: same table-relationship can be filtered with a WHERE that references both joined tables.
