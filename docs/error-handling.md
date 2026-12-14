# Error handling

## Classify and throw
- **Classify errors by cause**, with one app error type per class, each extending the language's base error:
  - **User error**: invalid input, forbidden action, business-rule violation. Respond with 4xx and continue.
  - **Operational error**: transient and expected (network failure, DB timeout). Handle it gracefully, retry where safe.
  - **Bug** (unexpected error): a failed invariant or an unhandled case. Report it; if process state is uncertain, restart.
- **Never throw strings or bare generic errors.** Attach structured context (IDs) to the error so it lands in logs automatically.
- **Validate input at the boundary and fail fast** with a schema library. Run expensive cross-field or DB-backed checks only after the basic field rules pass.

## Handle centrally
- **Use one central handler** for every entry point (API, cron, queue consumer). It logs, emits metrics, and decides whether to crash. Don't scatter this logic across middlewares. It must also cover errors the framework raises before your code runs (request parsing, routing, content negotiation); most frameworks have a hook for them.
- **Keep the "report vs render" policy in one consistent place**, either on the error class or in the central handler, matching the project's pattern.
- **Mark expected errors as not-reportable on the class**, so the policy stays visible.
- **Never swallow async failures.** Every async operation's failure must reach a handler.
- **On an unknown error, exit gracefully**: flush logs, close connections, exit non-zero, and let the platform restart you.
- **Don't let bad input crash the process.** An attacker who finds a crashing input can use it as a DoS.

## Respond
- **Tell clients what they can act on, and nothing about your internals**: a stable code, a short message, and a reference ID. Stack traces, queries, and messages from other services stay in the server log.
- **Force JSON errors for API routes**, whatever the Accept header, if that is the API contract.
- **Document the errors your API returns** (OpenAPI, GraphQL schema).

## Report and log
- **Use a structured logger**, never raw print statements: log levels, JSON output to stdout, and a correlation/request ID on every line.
- **Throttle or sample high-volume error reports** per integration or tenant, so one failing dependency doesn't flood error tracking.
- **Deduplicate reports** of the same error instance passing through multiple layers.
- **Test the error paths**, including the global handlers.
