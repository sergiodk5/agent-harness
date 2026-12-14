# Background jobs, queues, and scheduling

## Jobs and queues
- **Make jobs idempotent.** A worker can die after doing its side effects but before acknowledging, so the job will run again.
- **Keep the timeouts ordered:** worker timeout < job max runtime < queue visibility/reservation timeout (with margin). Otherwise a second worker picks up a job that is still running.
- **Retry transient failures with increasing backoff.** Never retry permanent failures such as validation or business-rule violations.
- **Rate-limit releases may count as attempts.** Size the attempts, or use a time-based deadline, to cover the intended retry window.
- **Dispatch-time uniqueness locks only deduplicate enqueues.** They don't replace idempotent processing or DB unique constraints, and they need a shared lock-capable store.
- **Dispatch after commit.** Jobs, events, mail, and notifications that depend on DB data must be sent after the transaction commits, and dropped on rollback.
- **A batch of jobs is not a transaction.** Completed jobs aren't rolled back, so opt into partial-failure handling explicitly.
- **Use the terminal-failure hook only to update state or alert.** Don't log again. It may run on a fresh instance without in-memory state.
- **Share one named rate limiter** across jobs that hit the same third-party quota.
- **Queue slow external calls** (mail, notifications, webhooks) unless the caller needs immediate delivery or failure feedback. Route work with different latency needs to separate queues.
- **In-process "after response" deferral** is only for light work that needs no retry or durability.
- **Carry request context into jobs**: tenant ID and correlation ID, so logs connect across the async boundary.

## Scheduled tasks
- **Add overlap locks to tasks with variable duration.** The lock TTL is not a timeout: too short allows overlap, too long leaves stale locks.
- **On multi-node deployments, run each task on one node** via a shared atomic lock with a distinct identity per task.
- **Schedulers don't kill overrunning tasks.** Bound the work inside the task (finite chunks, deadline checks) or use OS/process limits.
- **Restricting a task to an environment is an operational safeguard**, not access control.
- **Run large backfills as observable, restartable jobs or commands**, not inside schema migrations. See `database.md`.
- **Use the scheduler's cron semantics.** Hand-rolled `setInterval`/sleep loops drift, don't survive restarts, and run on every replica.
