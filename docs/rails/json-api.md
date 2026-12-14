# JSON APIs in Rails

Rails defaults that surprise a JSON-only API. When a spec says "JSON only" or "every error has one shape", settle each item below in the spec (record it under *Framework defaults*) instead of discovering it in review. Behavior checked on Rails 8.1; verify against the installed version.

## Checklist for the spec

| Topic | Rails default | Decide |
|---|---|---|
| Base controller | `ActionController::Base` checks CSRF tokens, so token-less JSON POSTs fail | API controllers inherit `ActionController::API` (or an API base class that does) |
| Parameter wrapping | `ActionController::API` wraps a root-less JSON body into the resource key (`{"title":…}` becomes `params[:task]`) | Keep it, or `wrap_parameters false` if a missing root key must be an error |
| `params.expect` | An empty or missing key raises `ParameterMissing` (400), and any scalar type passes | Whether `{"task": {}}` is 400 or 422; type-check values you need as strings |
| Response format | Negotiated from `Accept` and the URL extension; a create without `Accept: application/json` can save the record and then fail to render (500) | Force JSON (`defaults: { format: :json }` on routes or `request.format = :json`), and constrain `.xml`-style extensions |
| Request bodies | Form-encoded and multipart bodies are accepted, and `Rack::MethodOverride` honors `_method` | Whether writes require `Content-Type: application/json` (a form body lets a cross-site HTML form write without a CORS preflight) |
| Errors raised before the controller | Invalid encoding, invalid `Content-Type`/`Accept`, and routing errors never reach `rescue_from`: `PublicExceptions` renders `{status, error}`, and development shows debug pages | Route them through `config.exceptions_app` to a controller that renders your error shape; don't override `process_action` or other internals |
| Unknown paths and methods | Routing error (404), or the HTML/JSON default page | A catch-all route last in the API namespace, and whether wrong methods get 404 or 405 |
| 405 / 406 | Mapped by `rescue_responses`, rendered in the default shape | Whether they use your error shape and codes |
| Body size | No app-level limit; the server (Puma) rejects oversized bodies with its own response | A limit, and accepting that the server's rejection bypasses your error shape |

Errors that happen above Rails (the server rejecting a body, a malformed proxy header) can't use your shape at all; list them as accepted exceptions in the spec or an ADR.

## Generators for API code
- Controllers without views: `bin/rails generate controller api/v1/tasks --skip-template-engine --no-helper --skip-routes` (list actions only if you want the stub methods).
- JSON views: the `jbuilder` scaffold emits a bare array plus `url` keys. If your API wraps responses (`{"tasks": [...]}`), write the views by hand from a shared partial; scaffolds are optional (see `.claude/rules/generators.md`).
