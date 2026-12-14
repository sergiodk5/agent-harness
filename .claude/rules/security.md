# Security

- Parameterized queries / ORM only; never build queries with string concatenation. Allowlist dynamic identifiers (sort/filter columns).
- Authenticated ≠ authorized: every protected action has an explicit permission check, and queries also filter by owner/tenant.
- Allowlist assignable fields from validated input; never pass a raw request body to create/update.
- Outbound URLs from users/config: allowlist-check every hop (redirects, pagination), parse with a URL parser, never send credentials to unchecked hosts.
- Validate every request payload against a schema; limit payload size.
- Escape output for its context (HTML/JS/CSS); validate redirect targets against an allowlist.
- Never evaluate dynamic code or load files/modules from user-supplied paths.
- Avoid shelling out; if required, pass an argument array (no shell) and validate inputs.
- Passwords: bcrypt/scrypt/argon2. Secrets compared in constant time; tokens from a CSPRNG.
- Secrets come from env/secret manager, never code, config files, logs, or build args.
- Don't leak stack details (framework headers, default session cookie names, error internals).

Details: `docs/security.md`.
