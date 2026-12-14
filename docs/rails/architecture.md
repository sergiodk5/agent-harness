# Rails: architecture

Extends [../architecture.md](../architecture.md).

## Generators
- **Create migrations, models, jobs, and mailers with `bin/rails generate`.** The generator owns timestamps, class names, and file placement; you fill in the stub.
- **Configure `config.generators` and `lib/templates/`** so generated files match the repo (spec type, fixture replacement, no helpers/assets). Until then, copy the nearest existing file.

## Controllers
- **Actions stay 3–5 lines**: load (scoped), authorize, call a service, render. No business logic.
- **Use `before_action`** for authentication, loading, and ownership checks.
- **Inherit error handling from a base controller or concern.** Never repeat `rescue_from` in subclasses.
- **Render through serializers or view objects**, not hand-built hashes, with one consistent error format.
- **Permit strong params explicitly.** Never permit role, admin, tenant-ID, or `deleted_at` fields.

## Services
- **Name services by action** (`CreateAccount`), not by role (`AccountCreator`, `*Manager`, `*Handler`).
- **One public `call`**, dependencies as keyword arguments in `initialize`, `private attr_reader`s. One service does one action.
- **Extract a service** only when logic spans models, is reused, or exceeds ~5–10 lines. Otherwise keep it in the model or controller.
- **Prefer existing concerns, query objects, serializers, and validators** over new abstractions.

## Models
- **Validations live in models**, so `ActiveRecord::RecordInvalid` flows to one central handler.
- **Keep business workflows out of callbacks.** Callbacks are for data integrity on the record itself (normalization, derived columns), not for sending emails or calling APIs.
- **Add predicate methods (`pending?`) and named scopes** for common states and queries. Freeze enum-like constants and use them in `inclusion:` validations (or use `enum`).
- **In `case` over states, end with `else raise ArgumentError, "Unexpected …"`.** Never return `nil` silently.
- **Give every `has_many`/`has_one` an explicit `dependent:` option.**
