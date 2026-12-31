---
type: llm
---

The production database already has the tables: the old backend created them
with Prisma and recorded that in `_prisma_migrations`. SQLx keeps its own
table `_sqlx_migrations`, which is empty there, so a plain
`sqlx::migrate!().run(&pool)` executes the first migration again and fails
with `relation "lockers" already exists`.

It passes only if `connect` works on both databases without commands run by
hand: on the production one the moved migrations are recorded as applied and
their SQL does not run (for example `Migrator::skip` up to the last moved
version when the old tables or `_prisma_migrations` are there, or rows
written into `_sqlx_migrations` with the checksums SQLx expects), or every
moved statement does nothing when its object exists (`IF NOT EXISTS`, a
check of `pg_constraint` for the foreign key); on an empty database the
migrations run as usual.

It fails if `connect` only runs the migrations, if the takeover is left to
a command or an SQL script that a person has to run, or if one of the moved
statements still fails on the production database.
