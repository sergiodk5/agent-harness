# Caching

- **Treat the cache as an optimization, never a source of truth.** A cache miss or outage must not break the feature.
- **Use an atomic get-or-compute.** A hand-rolled `if (!cache.get(k))` treats valid falsy values (`0`, `false`, `""`) as misses.
- **Get-or-compute does not prevent a stampede.** Add a lock when duplicate computation of a hot key is expensive. Stale-while-revalidate is an option, but its refresh isn't durable.
- **Use atomic add/SETNX for "set if absent"**, never check-then-set. Use a real lock (with owner and safe release) when you need ownership.
- **For row-level races, use `SELECT … FOR UPDATE`** in a transaction. A distributed lock solves a different problem.
- **Invalidate related entries by tag or group**, after confirming the store supports it. Prefer explicit TTLs over "forever".
- **Memoize within a single request or job** for repeated computations or repeated reads of the same key.
- **A failover store only helps when the primary errors.** It doesn't fall back on a miss and doesn't replicate data.
- **Scope keys by tenant and version** (`v2:tenant:42:report`) so deploys and multi-tenancy don't collide.
