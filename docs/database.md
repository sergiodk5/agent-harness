# Database

## Contents
- Queries and performance
- Schema design
- Migrations: safety
- Migrations: performance at scale
- Migrations: multiple database engines
- Migrations: conventions and tests

## Queries and performance
- **Avoid N+1 queries.** Batch-load relations before iterating, including inside serializers, jobs, and templates. Make lazy loading throw in dev/test so N+1 fails loudly.
- **Keep the keys the ORM needs** when selecting a subset of columns: the PK and the FKs on both sides of a relation.
- **Use aggregates or subqueries** instead of loading a whole relation to count it or read one value ("latest login"). Combine several counts into one query with conditional aggregates.
- **Stream or chunk large result sets.** Use keyset (by-ID) pagination when the loop modifies rows that affect the filter, because offset chunking skips or duplicates rows.
- **Always `ORDER BY` with a unique tie-breaker** (`created_at DESC, id DESC`) so pagination is stable.
- **Index for measured query patterns.**
  - Composite column order must serve the filter plus the sort; verify with `EXPLAIN`.
  - Each index adds work to inserts and updates, so drop the ones no query uses.
  - Check for auto-created FK indexes before adding a duplicate.
- **Joining a has-many table for sorting duplicates parent rows.** Use a correlated subquery or pre-aggregate instead.
- **Bulk update/delete skips per-row hooks and events.** Use it only when those hooks aren't needed.
- **Enforce ownership inside the query**, not by comparing after fetching. Use global/default scopes only for universal constraints (tenancy, soft delete); hidden filters confuse admin views, reports, and jobs.
- **Keep queries out of templates and views.**
- **Enforce invariants with the DB.** Validation against mutable state (stock, uniqueness) races with the write; use constraints, atomic updates, or transactions. For row-level races, use `SELECT … FOR UPDATE`.

## Schema design
- **A column has to earn its place.** Name the query that will read it. If the value can be derived cheaply from what you already store, derive it.
- **Let the type state the meaning**:
  - quantities in numeric types, and money in exact decimals or integer cents, never floating point
  - identifiers in the engine's UUID or integer type
  - moments in a timestamp type with a time zone
  - free text in `text`, unless a length limit is a real rule
  - JSON only for data you read and write as a whole
- **Default to NOT NULL.** Every reference column gets an FK with an explicit `ON DELETE`. `SET NULL` requires a nullable column.
- **Let the database reject impossible values.** A column with a fixed set of values gets a CHECK constraint or an enum type. Add a schema comment where the content isn't obvious, such as bit flags or JSON.
- **Defaults reflect a realistic initial state** (not a terminal status) and must be correct for existing rows.
- **Keep ID types consistent** across joined tables. Avoid polymorphic `(type, id)` pairs: use per-target join tables, or one FK per target with an exactly-one CHECK.
- **Indexes:**
  - A unique constraint already has an index; don't add a second one.
  - PostgreSQL doesn't index the referencing side of a foreign key for you. Add that index when you join or delete through it.
  - A partial index suits a column that is empty in most rows, or a flag where you only query the rare value.
- **The model and the real table must agree.** Run the ORM's drift check (a generated migration should come out empty) in CI.

## Migrations: safety
- **Expect old data to break today's rules**: values written before a validation existed, blanks in "required" fields, statuses nobody uses now, broken JSON. Count the exceptions before migrating, and decide what happens to each kind. Skip and log bad rows rather than stopping halfway.
- **Never edit a migration other people have run.** Their database won't run it again, so the schemas drift apart. Add a new one.
- **Change a live schema in steps that old and new code both survive** (expand, migrate, contract):
  1. Add the new column as nullable, and deploy code that writes both columns.
  2. Copy existing data across in batches.
  3. Switch reads to the new column, then add its constraints.
  4. Drop the old column in a later release, once a rollback no longer needs it.
- **Copy before you destroy.** When a migration moves or removes rows, keep the originals until you have compared counts, and abort if they differ.
- **Run big backfills as a job, outside the schema migration.** It should report progress and continue where it stopped when started again.
- **Backfill every place a value is stored**, including caches, search indexes, and summary columns.
- **Make `down` truthful.** It either restores the earlier schema, or fails with a message saying what can't be recovered. In production, prefer a new migration that fixes the problem.
- **Write migrations against tables, not app models.** Next year's model will have different fields and validations, and this file must still run.

## Migrations: performance at scale
- **Write for the production row count, not the one on your laptop.** Read and update in batches by primary key, with a commit between batches.
- **Let the database do the work**: one `UPDATE … FROM` or `INSERT … SELECT` beats fetching rows into the app and sending them back.
- **Look up the lock each statement takes** before running it on a busy table. In PostgreSQL, many `ALTER TABLE` forms block reads and writes, some also rewrite the table, and a plain `CREATE INDEX` blocks writes (`CONCURRENTLY` doesn't). Set a lock timeout so a blocked migration gives up instead of queueing everyone behind it.
- **Keep frequently read tables narrow.** Large documents go in a table of their own, and a value you search inside JSON deserves a column.
- **Know how far a delete reaches.** `ON DELETE CASCADE` runs through every related table in one transaction and holds its locks until the end. For big trees, delete the children in batches first.

## Migrations: multiple database engines
- **Test on every engine you support.** Passing on one says nothing about the others.
- **SQLite can't make every change in place**, so tools often build a new table, copy the rows, and drop the old one. With foreign keys on, that drop can delete child rows through `ON DELETE CASCADE`. Follow the procedure in SQLite's `ALTER TABLE` documentation.
- **Put engine-specific statements behind an explicit branch**, so nobody assumes they're portable.
- **Similar syntax, different effect.** SQLite's `INSERT OR REPLACE` deletes the conflicting row and inserts a new one; `ON CONFLICT DO NOTHING` keeps the old row. Also compare how engines treat `varchar` length, DDL inside transactions, and NULLs in unique constraints.
- **Name your constraints.** Generated names differ between engines, and a later migration needs the name to change or drop one.

## Migrations: conventions and tests
- **One purpose per migration**, so it can be reviewed and undone by itself.
- **Order matters**: after a rebase, check that your new migration still comes last.
- **Quote table and column names with the framework's helper** rather than by hand.
- **Integration-test every data migration:**
  - Migrate to just before it.
  - Seed dirty rows with raw SQL.
  - Run it.
  - Assert the result, then test `down` and re-running `up` (idempotency), on each supported engine.
- **Regenerate generated schema docs** rather than hand-editing them.
