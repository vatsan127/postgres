# 01 — Postgres vs MySQL

| | **PostgreSQL** | **MySQL** |
|---|---|---|
| **Philosophy** | "Correct first, fast second." Academic roots. Strict standards. | "Fast and simple first." Web-app roots (LAMP). |
| **Feature depth** | Rich: window functions, CTEs, JSONB, full-text, GIS, custom types, arrays. | Leaner. Catching up but historically thinner. |
| **Storage engine** | One engine, tightly integrated. | Pluggable (InnoDB default; MyISAM, etc. exist). |
| **Concurrency** | MVCC with row versions in the table itself. | MVCC via InnoDB undo logs (different mechanics). |
| **Replication** | Strong logical + streaming replication. Historically harder to set up. | Simple primary-replica out of the box. Very mature. |
| **Updates** | New row versions → tables can bloat without VACUUM. | In-place rewrite. Secondary indexes point to PK. |
| **Sweet spot** | Complex queries, analytics, anything needing correctness or rich types. | High-volume simple OLTP, read-heavy web apps. |

**One-liner:** Postgres is a Swiss Army knife with deep features; MySQL is a hammer that's been sharpened for 20 years on web workloads.

The deeper internal differences (MVCC mechanics, heap vs clustered storage, secondary index design) explain almost every operational tradeoff between the two — covered in concepts 02–05.
