---
name: model-domain
description: Builds and sharpens the project's domain language and records decisions, maintaining a CONTEXT.md glossary and one-paragraph ADRs in docs/adr/. Use when discussing or defining domain terminology, when terms are ambiguous or overloaded, when writing or editing CONTEXT.md, or when recording an architecture decision.
---

# Model domain

Actively build the project's domain model while designing: challenge terms, invent edge-case scenarios, and write the glossary and decisions down as they crystallise. (Merely *reading* `CONTEXT.md` for vocabulary is a habit, not this skill.)

## Where things live
- Single context (most repos): `CONTEXT.md` at the root, decisions in `docs/adr/`.
- Multiple contexts: a root `CONTEXT-MAP.md` lists each context's `CONTEXT.md` and how they relate; context-specific ADRs live next to them, system-wide ones in `docs/adr/`. When unsure which context a topic belongs to, ask.
- Create files lazily: `CONTEXT.md` when the first term is resolved, `docs/adr/` when the first ADR is needed.

Formats: [reference/context-format.md](reference/context-format.md) for the glossary, [reference/adr-format.md](reference/adr-format.md) for ADRs.

## During the session
- **Challenge against the glossary.** When a term conflicts with `CONTEXT.md`, say so immediately: "The glossary defines *cancellation* as X, but you seem to mean Y. Which is it?"
- **Sharpen fuzzy language.** Propose one precise term for a vague or overloaded one: "By *account*, do you mean the Customer or the User?"
- **Probe with scenarios.** Invent concrete edge cases that force precision about where one concept ends and another begins.
- **Cross-check the code.** When the user states how something works, verify it; surface contradictions ("the code cancels whole Orders, but you said partial cancellation exists").
- **Update `CONTEXT.md` inline** as each term is resolved, not in a batch at the end. It is a glossary only: definitions of domain terms, no implementation details, specs, or notes.

## ADRs: offer sparingly
Offer an ADR only when all three hold:
1. **Hard to reverse**: changing your mind later has a real cost.
2. **Surprising without context**: a future reader would ask "why did they do it this way?"
3. **A real trade-off**: there were genuine alternatives and one was chosen for specific reasons.

Otherwise skip it. Write the ADR only after the user agrees.

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
