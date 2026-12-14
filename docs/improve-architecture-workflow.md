# Improve-architecture workflow: how to use it

From "this code fights us" to an approved, behavior-preserving refactor plan. This flow changes no code; you execute the plan with `/implement-feature`.

## Before you start
- The repo has meaningful git history (the survey ranks areas by how often they change).
- Clean working tree.

## Steps

**1. Run `/improve-architecture [area]`**
Expect: an execution brief. With no area it looks at the whole repo; pass a path (`src/billing`) to focus. `--since 3.months` changes the history window (default 6 months).

**2. Read the hot spots**
Expect: the areas that changed most, with churn counts and which files keep changing together. Code nobody touches isn't worth refactoring, so this is the starting list. Existing ADRs in `docs/adr/` are respected.

**3. Read the survey**
Expect: researcher agents inspect the top areas in parallel and report friction with `path:line` evidence:
- shotgun surgery (one change touches many files)
- shallow pass-through modules
- layers leaking into each other
- tests reaching into internals
- duplicated business rules
- clusters of bug fixes

**4. Pick a candidate**
Expect a ranked list: **Strong**, **Worth exploring**, **Speculative**. Each comes with evidence, a proposed direction, leverage, risk, and size. Pick one, or stop here if none is worth it; that's a valid outcome.

**5. Pick a design**
Expect: at least three genuinely different interface designs for the chosen area (smallest interface, most flexible, easiest for the common case, ports and adapters…), compared on depth, locality, and where the seam sits, with a recommendation. Pick one or ask for a hybrid. If the decision is hard to reverse, you'll be offered a short ADR.

**6. Approve the refactor spec**
Expect: a short interview (most decisions are made), then `docs/features/<slug>/spec.md` with `Type: refactor`. Check that its non-goals include **no behavior change**.

**7. Approve the stories**
Expect them ordered **expand → migrate → contract**:
- add the new structure next to the old
- move callers over in batches
- remove the old structure last

If the area has weak test coverage, the first story adds **characterization tests** that pin current behavior. Every story keeps all existing tests green.

**8. Execute**
Run `/implement-feature <slug>`. It picks up at the story phase and runs each story with the full test and review panel, one commit per story.

**9. Finally, confirm**
- `git log --oneline`: one commit per story, in expand → migrate → contract order.
- No existing test was changed to make a story pass (only new tests added, or old ones deleted with your approval).
- The old structure is gone after the contract stories.
- `docs/adr/` has the decision, if you accepted the ADR.
