# Spec template

Write for a reader who is a capable engineer or agent with **no** context from this conversation: explicit, unambiguous, numbered.

```markdown
# FEATURE NAME

Status: draft | approved (YYYY-MM-DD)
Type: feature | refactor | fix
Size: bounded | architectural

## 1. Overview
The problem, who has it, and what this feature does about it. 2–4 sentences.

## 2. Goals
- Specific, measurable outcomes.

## 3. User stories
### US-001: TITLE
As a ROLE, I want CAPABILITY so that BENEFIT.

Acceptance criteria:
- AC1: Given CONTEXT, when ACTION, then OUTCOME.
- AC2: Tests cover BEHAVIORS.
- AC3: Lint, typecheck, and the full test suite pass.

### US-002: …

## 4. Functional requirements
- FR-1: The system must …
- FR-2: …

## 5. Non-goals
- What this feature will NOT do. Each line is a fence the implementer must not cross.
- Accepted risks: known consequences of the user's choices (e.g. "unbounded list: accepted"), so reviewers treat them as decided.

## 6. Design and technical notes (optional, except Framework defaults)
- Constraints, integrations, data changes, UI references, relevant ADRs, domain terms from CONTEXT.md.
- Seams under test: the public interfaces the tests will go through (agreed with the user).
- Framework defaults: every decision the framework has a default for, as `DECISION: DEFAULT — used`, or `— extended: HOW`, or `— rejected: REQUIREMENT IT FAILS`. Write "none" only when no decision touched a framework default. Reviewers treat a departure from a framework default that isn't recorded here (or in an ADR or project rule) as a finding.
- Check baseline: lint / typecheck / tests results before this feature ("all green", or each existing failure and whether a story fixes it).

## 7. Success metrics
- How we'll know it worked after release. Don't hard-code story counts ("all five stories"): stories get added later; say "all stories".

## 8. Assumptions
- Things decided without asking the user, each with a one-line reason. The user can overturn any.

## 9. Review profile
- Gated areas this feature changes, approved with the spec: dependencies, migrations, config/env, CI or build, public API, instruction files (each with what changes, or "none").
- Criticality: normal | critical (critical raises every story's risk to high)
- Always add: product-reviewer | security-reviewer | performance-reviewer | migration-reviewer (any that apply feature-wide, with a reason)
- Never needed: (conditional reviewers the user ruled out, with a reason)
- Notes: e.g. "copy must be reviewed", "performance budget: p95 < 200ms"

## 10. Open questions
- Must be empty before the spec is approved.
```

## Story rules
- One story = one vertical slice a single agent can finish in one fresh context: describable in 2–3 sentences, typically a handful of files. "Build the dashboard" is too big; split it into schema, queries, components, filters.
- Order stories so none depends on a later one: data/schema → backend logic → UI → aggregate views.
- Acceptance criteria are checkable. "Works correctly", "good UX", or "handles edge cases" are not; "shows a confirmation dialog before deleting" is.
- Criteria describe what the project decides, never what the language, framework, packages, or infrastructure already guarantee (e.g. "requests are routed to the controller", "the password is hashed with bcrypt", "the id auto-increments", "the table has these column types"). For schema, "the migration matches the model (drift check)" is enough. Name the behavior and its boundaries, not every input variant or the assertion code that checks it, and cover each variant in one story.
- Every story has a criterion naming what the tests cover, and ends with the lint/typecheck/test criterion. UI stories add a UI or end-to-end test for the behavior; a manual "verified in a browser" criterion (with steps) only where a test can't cover it.
- Each functional requirement is covered by at least one story.
