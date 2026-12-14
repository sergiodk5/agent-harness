# Outbound HTTP clients

- **Always set explicit connect and response timeouts**, sized to the calling request or job. Retries multiply the total elapsed time, so budget for them.
- **Use one dedicated client per integration** that centralizes the base URL, auth, timeouts, and headers. Don't scatter raw HTTP calls.
- **Retry only connection errors, 5xx, and 429**, with backoff and jitter, and only for idempotent requests. For POSTs, send a stable idempotency key that is reused on every attempt.
- **Many clients don't throw on 4xx/5xx.** Check the status (or opt into throwing) before reading a success payload. Handle expected alternatives explicitly (404 → `null`).
- **Never make external calls inside an open DB transaction.** Locks are held for the network round trip, and a rollback can't undo the call.
- **Move calls that can take more than a few seconds into a background job.**
- **Run independent requests concurrently**, but check each response's status individually.
- **Rate-limit calls that share a third-party quota** through one shared, named limiter across processes.
- **Never build request URLs from user input without an allowlist.** See the outbound-requests section of `security.md`.
- **Test through fakes**: block unmatched outbound HTTP in tests and fake exact endpoints, including timeouts and error statuses. See `testing.md`.
