---
paths:
  - "**/migrations/**"
  - "**/migrate/**"
  - "db/**"
  - "database/**"
  - "**/schema.*"
  - "**/*.sql"
  - "prisma/**"
---

# Database and migrations

- Never edit a migration that has run in a shared environment; add a new one.
- Assume millions of rows and dirty legacy data: batch (100–500), guard nulls/parsing, log-and-skip bad rows.
- Expand–contract: add nullable → deploy dual-state code → backfill in chunks → add constraint; drop old columns one release later.
- Backfills are idempotent, restartable, and separate from DDL; no app models/entities inside migrations.
- `down` genuinely restores the prior state, or the migration is explicitly irreversible with a reason.
- Default NOT NULL; FKs with explicit `ON DELETE`; narrowest semantic types; index only for real query patterns.
- Watch for long locks/table rewrites on hot tables; use online/concurrent variants.
- Queries: no N+1 (batch-load relations), stable `ORDER BY` with a unique tie-breaker, chunk large sets.

Details: `docs/database.md`.
