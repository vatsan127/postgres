# Concepts — read in order

Theory and comparisons. The first seven build on each other (storage internals → indexes → real-world case study). The eighth is a SQL-construct addendum.

| # | Title | What you'll learn |
|---|---|---|
| 01 | [Postgres vs MySQL](01-postgres-vs-mysql.md) | The high-level differences in philosophy, features, and operational character. |
| 02 | [MVCC in Postgres](02-mvcc-in-postgres.md) | Why readers and writers don't block each other; xmin/xmax; VACUUM; HOT updates. |
| 03 | [Heap, blocks, tuples](03-heap-blocks-tuples.md) | The physical storage layer — 8KB pages, ctid, TOAST, why bloat happens. |
| 04 | [Secondary indexes](04-secondary-indexes.md) | What they really are, and why people incorrectly say "Postgres has no secondary indexes." |
| 05 | [Index-organized tables](05-index-organized-tables.md) | InnoDB-style clustered tables vs PG heap tables; why your PK choice matters more in MySQL. |
| 06 | [Uber: Postgres → MySQL](06-uber-postgres-to-mysql.md) | The 2016 case study, and what it does and doesn't tell you. |
| 07 | [When to pick which](07-when-to-pick-which.md) | A decision heuristic for new projects in 2026. |
| 08 | [Subqueries & correlated subqueries](08-subqueries-and-correlated.md) | Scalar/row/table forms, EXISTS, performance gotchas. |
