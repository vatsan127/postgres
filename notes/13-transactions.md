# 13 — Transactions

## The classic example

Transfer $50 from Alyson's account to Gia's:

```sql
UPDATE accounts SET balance = balance - 50 WHERE name = 'Alyson';
UPDATE accounts SET balance = balance + 50 WHERE name = 'Gia';
```

Run as two separate statements, what happens if the server crashes between them? Alyson loses $50; Gia never gets it. Money disappears.

A **transaction** groups multiple statements so they either *all* commit or *all* roll back. There's no halfway state visible to anyone else.

## BEGIN / COMMIT / ROLLBACK

```sql
BEGIN;
    UPDATE accounts SET balance = balance - 50 WHERE name = 'Alyson';
    UPDATE accounts SET balance = balance + 50 WHERE name = 'Gia';
COMMIT;
```

Or, if anything went wrong:

```sql
BEGIN;
    UPDATE accounts SET balance = balance - 50 WHERE name = 'Alyson';
    -- something looked wrong:
ROLLBACK;
```

`ROLLBACK` discards every change since `BEGIN`. The DB returns to the state it was in before.

## The mental model: a private workspace

When you run `BEGIN`, Postgres gives your connection a **private workspace** — a copy of the data you can mutate freely without other connections seeing your changes.

```
   Connection #1                Postgres
       │                            │
       │  BEGIN                     │
       ├───────────────────────────►│
       │                       ┌────┴────────────┐
       │                       │ private         │
       │                       │ workspace #1    │
       │                       └────────────────-┘
       │                            │
       │  UPDATE...                 │
       ├───────────────────────────►│ (changes go in workspace, not main pool)
       │                            │
       │  COMMIT                    │     ┌──────────────────┐
       ├───────────────────────────►│  ──►│ Main data pool   │
       │                            │     │ (now updated)    │
       │                            │     └──────────────────┘
```

- `COMMIT` merges your workspace back into the main data pool.
- `ROLLBACK` discards your workspace.
- Crashes / lost connections automatically rollback.

Other connections only see the data once you COMMIT.

## ACID

Transactions provide:

| Letter | Property | Meaning |
|---|---|---|
| **A** | Atomicity | All statements succeed, or none do. No halfway. |
| **C** | Consistency | The DB moves from one valid state to another. (Constraints enforced.) |
| **I** | Isolation | Other transactions don't see your half-done work. |
| **D** | Durability | Once COMMIT returns, the change survives a crash. |

## Aborted state — must rollback

If a statement *errors* inside a transaction, the transaction enters an **aborted** state. Postgres refuses any further statement until you ROLLBACK:

```sql
BEGIN;
    UPDATE ... ;
    SELECT * FROM nonexistent_table;   -- errors, transaction aborts
    UPDATE ... ;                       -- ERROR: current transaction is aborted
ROLLBACK;
```

The fix: ROLLBACK, then start a fresh BEGIN. (Other databases retry-from-error; Postgres makes you choose.)

## Real-world example: posting on Instagram

Walking through it:

1. User uploads a photo with caption `"@Ryann41 #dolore"`.
2. Server uploads the image to object storage.
3. Server parses the caption, finds a mention and a hashtag.
4. Server checks: does user `Ryann41` exist? Does hashtag `dolore` exist?
5. Server inserts: a new `post`, then a `caption_tag` linking the post to user `Ryann41`, then a `hashtags_posts` linking the post to hashtag `dolore`.

Without a transaction: if step 4 finds Ryann41 valid but step 5 fails (or Ryann41 gets deleted between checking and inserting), the DB ends up with dangling references.

**Wrap steps 4 and 5 in one transaction.** If anything fails — Ryann41 vanishes, a constraint trips, the connection drops — the whole post is undone.

## Isolation levels

Postgres supports four levels (per-transaction setting):

| Level | What can other transactions see? |
|---|---|
| Read uncommitted | Same as Read committed in PG (PG doesn't actually do dirty reads) |
| **Read committed** (default) | Each statement sees a fresh snapshot. Two statements in the same transaction can see different data if other transactions committed between them. |
| Repeatable read | Snapshot fixed at the start of the transaction. Same query returns same results. |
| Serializable | As if transactions ran one at a time. Highest correctness, may abort with `serialization_failure` — your code must retry. |

Default is fine for most apps. Reach for `SERIALIZABLE` when you need rock-solid invariants under concurrency (financial ledgers, inventory).

## Practical tips

- **Keep transactions short.** Long transactions block VACUUM (see concept 02), hold locks, and increase deadlock risk.
- **Don't do user interaction inside a transaction.** No "wait for the user to confirm" while a transaction is open.
- **Use `SAVEPOINT` for partial rollbacks** within a long transaction:
  ```sql
  BEGIN;
      ...
      SAVEPOINT before_risky;
      ...risky stuff...
      ROLLBACK TO SAVEPOINT before_risky;   -- undo only the risky part
      ...
  COMMIT;
  ```
- **Crash = automatic rollback.** Your data is safe if your app dies mid-transaction; just rerun.
