# Design it twice

Your first interface idea is rarely the best. Generate several radically different ones in parallel, then compare.

## 1. Frame the problem
Write a short explanation for the user:
- the constraints any interface must satisfy
- the dependencies involved and their category (see `deepening.md`)
- a rough sketch that makes the constraints concrete (an illustration, not a proposal)

Show it, then go straight to step 2; the user reads while the designs are produced.

## 2. Produce 3+ designs
If you can spawn subagents, launch them in parallel, one per design; otherwise produce the designs yourself, one after another. Give each a technical brief (file paths, coupling, dependency categories, what sits behind the seam, the vocabulary from the skill and any `CONTEXT.md` terms) and a different constraint:
1. Minimize the interface: 1–3 entry points, maximum leverage each.
2. Maximize flexibility: many use cases and extension points.
3. Optimize for the most common caller: make the default case trivial.
4. (If relevant) Ports & adapters for cross-seam dependencies.

Each design returns:
1. The interface: types and methods, plus invariants, ordering, and error modes
2. A usage example from a caller's side
3. What the implementation hides
4. Dependency strategy and adapters
5. Trade-offs: where leverage is high and where it's thin

## 3. Compare and recommend
Present the designs one at a time, then compare them on **depth**, **locality**, and **seam placement**. End with an opinionated recommendation, or a hybrid if elements combine well. The user wants a strong read, not a menu.
