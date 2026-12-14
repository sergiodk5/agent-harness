# Rails: error handling

Extends [../error-handling.md](../error-handling.md).

- **Use the standard exceptions where they fit**: `ActiveRecord::RecordNotFound` (→ 404), `ActiveRecord::RecordInvalid` / `ActionController::ParameterMissing` (→ 422/400), `ArgumentError` for programmer errors. Add a small app error hierarchy only for domain failures the standard ones can't express.
- **Map exceptions to responses once**, in `rescue_from` on the base controller (or a concern). Subclasses don't rescue.
- **Report through `Rails.error.report` / `Rails.error.handle`** (or your tracker's SDK) with context, so reporting stays consistent and testable.
- **Use structured logging**: tagged or JSON logs with a request ID (`config.log_tags = [:request_id]`), IDs rather than objects, and no PII.
- **Configure `config.filter_parameters`** for tokens, passwords, and secrets so they never reach logs.
