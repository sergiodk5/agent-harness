# Feedback loops

A loop is **tight** when it's fast, deterministic, and asserts the exact symptom. Try these in roughly this order:

1. **Failing test** at whatever seam reaches the bug: unit, integration, or end-to-end.
2. **HTTP script** (`curl`, httpie) against a running dev server.
3. **CLI invocation** with a fixture input, diffing stdout against a known-good snapshot.
4. **Headless browser script** that drives the UI and asserts on DOM, console, or network.
5. **Replay a captured trace**: save a real request, payload, or event log to disk and replay it through the code path in isolation.
6. **Throwaway harness**: a minimal subset of the system (one service, faked dependencies) that hits the bug path with a single call.
7. **Property / fuzz loop**: for "sometimes wrong output", run 1000 random inputs and look for the failure mode.
8. **Bisection harness**: when the bug appeared between two known states (commit, dataset, version), script "set up state X, check" so `git bisect run <script>` can drive it.
9. **Differential loop**: run the same input through the old and new version (or two configs) and diff the outputs.
10. **Human in the loop**, last resort: when a person must click, drive them with `scripts/hitl-loop.template.sh` (copy it, edit the steps). Captured answers come back as `KEY=VALUE` lines.

## Tighten it
- **Faster**: cache setup, skip unrelated initialization, narrow the scope.
- **Sharper**: assert the specific symptom, not "didn't crash".
- **Deterministic**: pin time, seed randomness, isolate the filesystem, freeze the network.

A 30-second flaky loop is barely better than none; a 2-second deterministic one is a debugging superpower.

## Non-deterministic bugs
Aim for a **higher reproduction rate**, not a clean repro: loop the trigger 100×, parallelize, add load, narrow timing windows, inject delays. A 50% repro is debuggable; 1% isn't, so keep raising it.

## Performance regressions
Logs are usually the wrong tool. Build a baseline measurement first (a timing harness, a profiler, a query plan), then bisect against it. Measure first, fix second.
