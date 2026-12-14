# Deepening

How to merge a cluster of shallow modules into one deep module safely. Classify each dependency first; the category decides how the deepened module is tested across its seam.

## Dependency categories
1. **In-process**: pure computation, in-memory state, no I/O. Always deepenable: merge and test through the new interface directly. No adapter.
2. **Local-substitutable**: dependencies with a local stand-in (an in-memory or embedded database, an in-memory filesystem). Deepenable if the stand-in exists; tests run against the stand-in. The seam stays internal; no port at the external interface.
3. **Remote but owned** (ports & adapters): your own services across a network. Define a **port** at the seam; the deep module owns the logic and the transport is an injected adapter: HTTP/gRPC/queue in production, in-memory in tests.
4. **True external**: third-party services you don't control (payments, email, SMS). The module takes them as an injected port; tests use a fake adapter.

## Seam discipline
- Add a port only when at least two adapters are justified (production + test). A single-adapter seam is just indirection.
- Keep internal seams internal: don't expose them through the interface just because tests use them.

## Testing: replace, don't layer
- Once tests exist at the deepened module's interface, the old unit tests on the shallow parts are waste: propose deleting them, and delete only after the user agrees.
- Assert observable outcomes through the interface, never internal state.
- Tests must survive internal refactors. A test that changes when the implementation changes is testing past the interface.
