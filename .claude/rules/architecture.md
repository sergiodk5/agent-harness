# Architecture

- Organize by business component (`orders/`, `users/`), not by technical role at the top level.
- Keep 3 layers per component: entry points (HTTP/queue/CLI) → domain logic → data access. Transport objects (request/response) never reach the domain layer.
- Modules expose one public entry point; don't import another module's internals.
- No side effects at import/load time (no DB/network calls outside functions).
- Config: read from env, validated at startup with defaults; secrets never in code or committed config.
- Stay stateless: sessions, cache, uploads go to external stores.
- Framework and existing codebase conventions come first (see `guardrails.md`); apply these within them.

Details: `docs/architecture.md`, `docs/production.md`. If `docs/<stack>/` exists for this project's stack, follow it too.
