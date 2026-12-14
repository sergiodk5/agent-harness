# Rails: database

Extends [../database.md](../database.md).

## ActiveRecord
- **Prevent N+1** with `includes`/`preload`/`eager_load`. Enable `strict_loading` (or the Bullet gem) in development and test so lazy loads fail loudly.
- **Use `find_each`/`in_batches`** for large sets, never `.all.each`.
- **Use `pluck`/`select`** when you need only columns, and `exists?` rather than `present?` on relations.
- **Use counter caches or `count` subqueries** instead of loading associations to count them.
- **Prefer `create!`/`update!`** with uniform rescue over `create` + `persisted?` checks.
- **Use `find_by!` or scoped `find`** so a missing record raises `RecordNotFound` (→ 404) instead of nil-checking in controllers.
- **Use `with_lock`** (and re-check inside the lock) only where a race can corrupt data. Use `upsert_all`/`insert_all` for idempotent bulk writes; they skip validations and callbacks.
- **Never interpolate into SQL.** Use `where(col: value)`, placeholders, and `sanitize_sql_like` for `LIKE`.

## Migrations
- **Generate them**: `bin/rails generate migration AddXToY`. Never hand-write the file or invent a timestamp.
- **One table per migration**, so each can be rolled back independently.
- **Make every migration reversible.** Use `up`/`down` when `change` can't be inverted, and raise `ActiveRecord::IrreversibleMigration` with a reason when it truly can't be.
- **Don't reference app models in migrations.** Define a minimal inline model class or use SQL.
- **On large tables:**
  - Add indexes with `algorithm: :concurrently` and `disable_ddl_transaction!` (PostgreSQL), in their own migration.
  - Consider `strong_migrations` to catch unsafe operations.
- **New required columns**: add nullable, backfill in batches (a separate job or task), then `change_column_null`. State `null:` explicitly on every column.
- **Use `t.references … foreign_key: true`** with an explicit `on_delete:` when the default doesn't fit. Name composite indexes explicitly.
- **Commit only your schema changes.** Don't commit a `schema.rb`/`structure.sql` dump of unrelated drift from your local DB.
