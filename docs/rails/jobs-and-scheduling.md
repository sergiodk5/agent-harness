# Rails: jobs and scheduling

Extends [../jobs-and-scheduling.md](../jobs-and-scheduling.md).

- **Pass IDs (or GlobalID) to `perform`**, load the record inside, and exit early if it's gone.
- **Make jobs idempotent with status guards** (`return if record.completed? || record.running?`). Lock only for financial or critical operations.
- **Enqueue after commit**: `after_commit` or `ActiveRecord.after_all_transactions_commit`, or enqueue outside the transaction. A job can run before the transaction that created its record commits.
- **Choose queues by urgency** (critical / default / low) and keep the set small.
- **Declare retry behavior explicitly** (`retry_on` transient errors with backoff, `discard_on` permanent ones) and use only options your backend supports. Check the docs before adding options such as `timeout`.
- **Prevent duplicate enqueues** with a uniqueness mechanism (e.g. `sidekiq-unique-jobs`, Sidekiq Enterprise `unique_for`, or `good_job` concurrency controls).
- **Set timeouts on every external call inside a job.** A hung call blocks a worker.
- **Checklist per job:** retry semantics, duplicate delivery, external-failure handling, tenant scoping.
