---
name: design-module
description: Shared vocabulary and principles for designing deep modules (small interface, lots of behavior, clean seam, testable through the interface), plus a design-it-twice process for comparing alternative interfaces. Use when designing or reshaping a module's interface, deciding where a seam goes, finding deepening opportunities, making code more testable, or when another skill needs this vocabulary.
---

# Design module

Design **deep modules**: a lot of behavior behind a small interface, placed at a clean seam, testable through that interface. The payoff is leverage for callers, locality for maintainers, and testability for everyone.

## Vocabulary
Use these terms consistently; that consistency is the point.
- **Module**: anything with an interface and an implementation, at any scale: function, class, package, or a slice across tiers.
- **Interface**: everything a caller must know to use the module correctly: signature, invariants, ordering constraints, error modes, required configuration, performance characteristics. Wider than the type-level signature.
- **Implementation**: the code inside a module.
- **Depth**: leverage at the interface, i.e. how much behavior a caller (or test) gets per unit of interface learned. **Deep** = large behavior, small interface. **Shallow** = interface nearly as complex as the implementation.
- **Seam**: a place where behavior can be altered without editing that place; where a module's interface lives. Placing the seam is its own decision.
- **Adapter**: a concrete thing that satisfies an interface at a seam (a Postgres repository, an in-memory fake).
- **Leverage**: what callers get from depth: one implementation pays back across N call sites and M tests.
- **Locality**: what maintainers get from depth: change, bugs, and knowledge concentrate in one place.

## Principles
- **Depth is a property of the interface.** A deep module can be built from small internal parts with **internal seams** its own tests use; they just aren't exposed.
- **The deletion test.** Imagine deleting the module. If complexity vanishes, it was a pass-through. If it reappears across N callers, it earns its keep.
- **The interface is the test surface.** Callers and tests cross the same seam. Needing to test past the interface means the module is the wrong shape.
- **One adapter is a hypothetical seam; two adapters make a real one.** Introduce a seam only when something actually varies across it (typically production + test).
- **Designing an interface, ask:** can I reduce the number of entry points, simplify the parameters, hide more inside?
- **For testability:** accept dependencies instead of constructing them inside; return results instead of mutating arguments or producing side effects; keep the surface small.

## Going deeper
- Deepening a cluster of shallow modules given what it depends on (dependency categories, seam discipline, replace-don't-layer testing): [reference/deepening.md](reference/deepening.md).
- Comparing radically different interfaces for one module before committing: [reference/design-it-twice.md](reference/design-it-twice.md).

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
