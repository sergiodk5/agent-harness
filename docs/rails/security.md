# Rails: security

Extends [../security.md](../security.md).

- **Scope every lookup through the owner or tenant**: `current_account.projects.find(params[:id])`, never `Project.find(params[:id])`. Missing scoping is a critical finding.
- **Jobs and services that receive a tenant or user ID verify ownership**; they don't trust the caller.
- **Use explicit strong params**, and never pass `params.permit!` or raw `params` to `new`/`update`.
- **Never interpolate into SQL** (`where("name = '#{x}'")`); use hash conditions, placeholders, `sanitize_sql_like`, and allowlisted `order` columns.
- **Never pass user input to `system`, backticks, `Open3`, `send`/`public_send`, `constantize`, or file paths** without an allowlist.
- **Output**: rely on ERB auto-escaping. Treat `html_safe`/`raw` as a review finding unless the content is sanitized (`sanitize` with an explicit allowlist).
- **Credentials** live in `config/credentials` or env, never in code. Configure `filter_parameters`.
- **Run Brakeman and `bundle audit`** in CI.
- **Keep CSRF protection on** for session-authenticated controllers. API controllers use token auth and `ActionController::API`.
