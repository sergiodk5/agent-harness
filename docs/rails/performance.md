# Rails: performance

Extends [../performance.md](../performance.md).

- **Eager-load associations used in loops**, serializers, and views; batch-load instead of calling `find` inside loops.
- **Limit and paginate every user-facing collection** and every batch load in jobs.
- **Filter and sort in the database**, not in Ruby (`where`/`order`, not `select { }`/`sort_by`).
- **Give every `Rails.cache` entry an `expires_in`**; cache IDs or small values, not large objects; use `race_condition_ttl` for hot keys.
- **Move slow work out of the request cycle**: mail with `deliver_later`, external calls and reports in jobs.
- **Rate findings by how often the path runs × its cost.** Skip micro-optimizations and boot-time code.
