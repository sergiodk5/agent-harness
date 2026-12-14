# Security

## Contents
- Code
- Input, injection, and output
- Outbound requests (SSRF)
- Sandboxing untrusted code
- Authentication and access control
- Secrets and credentials
- Transport and edge
- Dependencies and supply chain
- Runtime
- Public repositories

## Code
- **Run security lint rules** in the editor and CI.
- **Never evaluate dynamic code** (`eval`-like constructs, string-built functions).
- **Never load modules or files from paths built from user input.**
- **Avoid shelling out.** If you must, pass an argument array with no shell expansion, and validate every input.
- **Beware ReDoS** (catastrophic-backtracking regexes). Use vetted validators or check patterns with a safe-regex tool.

## Input, injection, and output
- **Validate every request body at runtime against a schema** and fail fast. Type annotations alone validate nothing.
- **Check what the framework does with a missing validator.** Some silently pass `undefined` instead of failing.
- **Prevent over-posting**: allowlist the assignable fields and pick them from validated data. Never pass the raw body to create or update.
- **Bind values as parameters**; string interpolation is not parameterization. Identifiers (sort column, direction, table) can't be bound, so map them through an allowlist.
- **Escape output for its context** (HTML, URL, JS, CSS). Emit raw HTML only after sanitizing for that exact context, and embed server data in JS with a safe encoder.
- **Data doesn't become safe by being stored.** Names, comments, imported files, webhook payloads, and text from an AI model all need escaping when shown, also to signed-in users.
- **Use a maintained HTML sanitizer with a short allowlist.** Each tag or attribute you add is new attack surface, so add it with a test that tries to abuse it.
- **Check the scheme of links users provide** by parsing the URL and accepting `https:` (and `http:` if needed). This stops `javascript:` links.
- **Validate redirect targets** against an allowlist.
- **Uploads**:
  - Validate the content-sniffed type, size, and dimensions, not just the extension.
  - Generate server-side filenames.
  - Store outside public and executable paths.
  - Serve user bytes with `Content-Disposition: attachment`, or re-encode images.
- **Limit payload size** at the edge or in the framework.
- **Protect PII**: minimize it, encrypt it, and keep it out of logs.

## Outbound requests (SSRF)
- **Prefer not to accept URLs at all.** Take an ID or an enum from the caller and build the URL yourself.
- **If you must accept one, allowlist the scheme, host, and port**, using the same URL parser the HTTP client uses. Two parsers that disagree about a URL are a bypass.
- **Check the address, not only the name.** Resolve the host and refuse private, loopback, and link-local ranges for both IPv4 and IPv6 (cloud metadata services live there).
- **Turn off automatic redirects**, or run the full check again on each one. The same goes for any URL found in a response, such as a "next page" link.
- **Attach credentials per host.** A token configured for one host must never follow a request to another.
- **Put the check in the one HTTP client everybody uses**, so a new feature can't forget it. Include endpoints that come from settings, such as an identity provider's token URL.
- **Never disable TLS certificate validation.**
- Background: [OWASP SSRF prevention](https://cheatsheetseries.owasp.org/cheatsheets/Server_Side_Request_Forgery_Prevention_Cheat_Sheet.html).

## Sandboxing untrusted code
- **Isolate with the operating system**: a container, a separate process with its own user, or a virtual machine. Running code in another language context is not isolation; Node's documentation says this about its own `vm` module.
- **Plan for the day it fails.** Give the sandbox no secrets, no internal network, and limits on CPU, memory, and time, so a breakout gains little.
- **Pass plain data across the boundary** (serialized, then parsed), never live objects or functions.
- **Guard against prototype pollution**: store user-chosen keys in a `Map` or an object without a prototype, and convert a key to a string before comparing it with a blocklist.

## Authentication and access control
- **Authenticated is not authorized.** Every protected route needs an explicit permission gate; any opt-out (public, API-key) must be declared and commented.
- **Validation checks the shape of input, not permission.** Authorize every protected action explicitly.
- **Check twice, for different things.** The route checks the role ("may this user edit invoices?"); the query checks the record ("is this invoice theirs?") by filtering on the owner or tenant. Either check alone leaves a hole.
- **Send every entry point through the same ownership check**: web, public API, jobs, and admin tools. A handler that queries the store directly skips it.
- **Deny by default and grant the minimum.** A missing or unknown scope means no access, and read access never implies write access.
- **Let a test list every route** and fail on any that declares neither a permission nor an intentional "public".
- **Cross-tenant access returns 404, not 403.** A 403 confirms the resource exists.
- **Tokens and sessions:**
  - Validate JWT signature and expiry.
  - Make issued tokens revocable (blocklist).
  - Set cookies `HttpOnly`, `Secure`, and `SameSite`.
  - Use OAuth with PKCE and strict redirect checks.
- **Rate-limit login, reset, verification, and expensive endpoints** with a composite key (account + IP). IP alone groups users on shared networks; account alone enables targeted lockout.
- **Webhooks have no session, so verify the sender's signature** (HMAC) before reading the body, and exempt only those routes from CSRF protection. A token mismatch elsewhere is a bug to fix, not a reason for another exemption.
- **Adding a permission is a change in several places**: the role definitions, custom-role settings, and the screens that show them.

## Secrets and credentials
- **Keep secrets out of code, config files, build args, logs, error messages, and API responses.** Use a secret manager or environment variables, and pre-commit hooks that catch leaks.
- **Errors from other services can carry tokens, URLs, or whole requests.** Log the details server-side with secrets removed, and give the client a generic message with a reference ID.
- **One key, one job.** Encryption, signing, and authentication each get their own key (NIST guidance), so you can rotate or lose one without touching the rest.
- **Encrypt recoverable secrets at rest** and hide them from serialization. Encrypted columns can't be queried.
- **Hash passwords with bcrypt, scrypt, or argon2**; compare secrets in constant time; generate tokens with a CSPRNG.
- **Resolve credentials by ID plus an ownership filter**, never by name alone.
- **Use MFA on every account in the delivery chain** (VCS, registries, cloud).

## Transport and edge
- **Use TLS everywhere.** Set security headers (CSP, HSTS, X-Frame-Options); don't loosen CSP or iframe sandboxing on views with user content.
- **Rate-limit at the edge** (load balancer, WAF, proxy).
- **Don't reveal your stack**: framework headers, default session cookie names, error internals.

## Dependencies and supply chain
- **Scan dependencies in CI** and triage findings for exploitability. Flag outdated or deprecated packages.
- **Ignoring a scanner finding is a security decision.** Record who accepted it, why, and when to look again.
- **Quarantine brand-new package versions** (e.g. a minimum release age of a few days in the package manager) to dodge compromised releases.
- **Allowlist packages that may run install scripts**, with a reason for each; block the rest.
- **Run a secret scanner** (gitleaks or similar) in pre-commit and CI. Every allowlist entry carries a comment explaining why.
- **Keep real credentials out of docs, READMEs, and example env files**, even untracked ones that may be committed later.
- **Publish only an allowlist of files** so secrets never reach a public registry.
- **Publish a `security.txt`** (production) or `SECURITY.md` (open source).

## Runtime
- **Run as a non-root user.**
- **Don't let invalid input crash the process**, and alert on every crash.

## Public repositories
- **Keep a vulnerability private until the fix is released.** Public branches, commits, and tests should describe the new behavior and leave out how to exploit the old one. Use the host's private advisory feature for the details.
- **Never name customers** in code, tests, fixtures, commits, or PRs. Use neutral descriptions and placeholders (`Acme Corp`).
