# 06 — Uber: Postgres → MySQL (case study)

The famous 2016 Uber engineering blog post. The headline reasons, in plain terms — and what the post does and doesn't actually tell you.

## The four complaints

### 1. Write amplification from MVCC

Updating one column on a wide row with many indexes meant rewriting *every* index entry — because every Postgres index points at `ctid` (physical row location), and a new tuple's `ctid` differs from the old. At Uber's write volume, this was painful.

(See concept 02 for MVCC and 03 for `ctid`.)

### 2. Replication shipped physical changes, not logical ones

Postgres streaming replication sent disk-block-level WAL records:
- Replicas had to be the exact same Postgres version.
- Any corruption in WAL propagated to every replica.
- Bandwidth was much higher than MySQL's row-based logical replication.

**Outdated.** Postgres 10 (2017, the year *after* the post) added logical replication. The complaint is largely moot for modern Postgres.

### 3. Connection model

Postgres uses **one OS process per connection** — expensive at thousands of connections. MySQL uses threads. Uber needed pgbouncer as an extra moving part.

Still partly true today, though Postgres 14+ improved this and pgbouncer/pgcat is just standard practice now.

### 4. Upgrade pain

Major-version Postgres upgrades historically required dump/restore or `pg_upgrade` with downtime. MySQL's logical replication made rolling upgrades easier. Postgres has improved (logical replication can now drive zero-downtime upgrades), but the operational story is still more involved than MySQL's.

## The honest caveats

The post is controversial in the Postgres community. Worth knowing:

- **Uber's workload was extreme:** huge tables, many indexes, very high write volume, sharded across many nodes. Most apps don't hit these limits.
- **Several specific complaints are addressed in newer Postgres versions** (logical replication, parallel queries, improved connection scaling, in-place upgrades).
- **Uber was also moving to a sharded, schemaless layer on top of MySQL** — the choice was as much about that architecture as about MySQL itself.

## Takeaway for a learner

The post is a great case study in **why storage internals matter at scale**, not a verdict that Postgres is worse. For 99% of apps, Postgres's feature richness and correctness story still wins.

Read it for the lesson on how MVCC + heap pointers can become a write-amplification problem at extreme scale — and then notice how few projects ever reach that scale.
