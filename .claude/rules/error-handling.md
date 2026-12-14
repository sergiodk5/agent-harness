# Error handling and logging

- Throw/raise one app error type with a code and an `isCatastrophic`-style flag, built on the framework's exception mechanism when it has one (e.g. extend NestJS `HttpException`, Laravel/Rails exceptions), otherwise on the language's base error. Never throw strings.
- Classify by cause: user error (bad input, forbidden, business rule → 4xx), operational (transient network/DB → handle, retry if safe), bug (failed invariant → report; restart if state is uncertain).
- Route all errors through one central handler shared by every entry point; don't duplicate handling per route.
- Validate input at the boundary with a schema library; fail fast.
- Never return stack traces or internal error objects to clients.
- Every async failure must reach a handler; nothing is silently swallowed.
- Use a structured logger (not print/console), log to stdout, include a request/correlation ID.

Details: `docs/error-handling.md`.
