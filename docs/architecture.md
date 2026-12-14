# Architecture

## Consistency first
- **The codebase's existing pattern is the convention**, even when it's suboptimal. Inconsistency is worse. Everything below is a default for when no pattern exists yet.
- **Don't introduce a second way to do the same job.** Prefer framework features and existing abstractions over new helpers or dependencies.

## Structure
- **Structure by business component, not technical role.** Top-level folders are domains (`orders/`, `users/`), each with its own API, logic, and logical data store. A monorepo is fine.
- **Layer each component in 3 tiers:** entry points (HTTP, queue, CLI) → domain logic → data access. Transport objects never leak into the domain layer.
- **Keep controllers and handlers thin**: parse input, authorize, validate, call one operation, respond. Don't repeat validation already done at the boundary.
- **Extract shared utilities into packages**, each with its own manifest and public entry point.
- **Set one public entry point per module.** Consumers import the module root, never deep internal files.
- **No side effects at import time.** Network/DB calls belong inside functions invoked explicitly.

## Abstractions
- **Prefer deep modules**: a small interface hiding a lot of behavior, at a seam you can test through. The `design-module` skill has the vocabulary (depth, seam, adapter, deletion test) and a design-it-twice process.
- **Extract an action/use-case class only** when it makes the operation reusable or independently testable, not to satisfy a line limit.
- **Put interfaces only at real system boundaries** (payments, notifications, external APIs), and only when testability or swappability justifies them.
- **Inject dependencies explicitly**: constructor for long-lived dependencies, method parameter for per-call ones. Avoid service-locator lookups.
- **Custom verbs ("publish", "approve") can become their own sub-resource** when that gives them a clean authorization, validation, and middleware boundary.
- **Enforce nested-resource ownership at lookup** (child scoped to parent), and still authorize separately.
- **Use global/default query scopes only for universal constraints** (tenancy, soft delete). Everything else is an explicit, named scope.
- **Load expensive dependencies only where they're used.** A large library or native binary imported at the top costs startup time and memory in every process, including those that never call it.

## Context and state
- **Propagate request-scoped context** (tenant ID, request ID) through a context mechanism that also flows into logs and background jobs. Keep secrets out of it.
- **Stay stateless.** Sessions, cache, and uploads live in external stores.

## Configuration
- **Configuration is hierarchical, typed, validated, and environment-aware**:
  - Env vars are read only in the config layer; app code reads typed config (env may not be loaded when config is cached).
  - Secrets are never committed.
  - Every key has a default, and invalid config fails at startup.
- **Check the environment through the app's environment API**, not by string-comparing a raw env var.

## Choices
- **Choose the framework deliberately.** Compare the options against team style, app size, and component autonomy.
- **Use static types, but keep them simple.** Type signatures and data shapes; reach for advanced type features only when needed.
