---
name: write-spec
description: Turns an idea for a new feature or project into an approved spec (PRD) with user stories, verifiable acceptance criteria, functional requirements, and non-goals, by interviewing the user first. Use when the user wants to build, add, or start a feature or project and it needs defining, asks for a PRD, spec, requirements, or user stories, or says "I want to build…".
argument-hint: "[idea or feature description]"
---

# Write spec

Idea: $ARGUMENTS (if blank or an unexpanded placeholder, use the user's message)

Produce `docs/features/SLUG/spec.md`, approved by the user. **Write no code in this skill.**

```
Progress:
- [ ] 1. Size the work
- [ ] 2. Gather context
- [ ] 3. Interview
- [ ] 4. Write the spec
- [ ] 5. Approval
```

## 1. Size the work
Classify it and say which you chose:
- **Spike** (one-sentence change, or throwaway exploration): no spec. Recommend doing it directly, or call the Skill tool with "plan-change". Stop here.
- **Bounded** (1–5 stories, fits existing patterns): a short spec.
- **Architectural** (new module, data model, integration, or cross-cutting change): full spec, plus design work in step 3.
When unsure, pick the heavier option; you can only move up during the session.

## 2. Gather context
Look before asking. Identify the framework and its version, and what it already settles (its official way to validate, handle errors, configure, persist, test). Those are defaults, not questions: see *Precedence* in `.claude/rules/guardrails.md`. Read the `docs/<stack>/` topics for the feature's area too; where one lists defaults to settle (e.g. `docs/rails/json-api.md`), settle each in the spec. Read the relevant code, `AGENTS.md`, `CONTEXT.md` and ADRs in `docs/adr/` if present, and any linked issue or doc. Note what already exists, what would be new, and the nearest existing feature to model this one on. Facts you can find yourself are never questions for the user.

**Baseline the checks.** Run the project's lint, typecheck, and test commands once (from `AGENTS.md`; the `test-runner` agent can do it) and note the result. Every story will require these to pass, so a check that is already red must be settled in the spec:
- **Fix it first** (default when small): the first story gets a criterion "the existing <failure> is fixed", with the failure named.
- **Or record a baseline**: list the existing failures under Design notes and word the criterion "no new lint/typecheck/test failures beyond the recorded baseline".
Ask the user which, as one of the interview decisions. Never leave "all checks pass" in the stories while a check is known to fail.

## 3. Interview
Call the Skill tool with "grill-plan" to settle the open decisions in rounds. Cover, in roughly this order: the problem and goal, target users, core actions, scope and non-goals, success criteria, data and integrations, edge cases, anything that changes the size of the work, and the **review profile**: how critical this feature is, and which reviewers beyond the baseline it needs (product, security, performance) or never needs. Recommend answers based on what you learned ("user-facing flows → product review recommended"). grill-plan asks one question at a time with lettered options and a recommendation (rounds of up to 4 if the user asks), and ends with the full decision list for the user to confirm.
- For bounded work, 3–5 questions total is usually enough.
- When new domain terms appear or existing ones are used loosely, call the Skill tool with "model-domain".
- For architectural work, when an interface or seam is in question, call the Skill tool with "design-module".
**Done when** no decision that changes the stories is left open. Remaining small choices become Assumptions.

## 4. Write the spec
Pick a short kebab-case SLUG and write `docs/features/SLUG/spec.md` using [reference/spec-template.md](reference/spec-template.md). Follow its story rules exactly: vertical slices, dependency order, checkable criteria, and a tests criterion in every story.

Self-check before showing it:
- [ ] Every functional requirement is covered by at least one story
- [ ] Every story is describable in 2–3 sentences
- [ ] No criterion is vague ("works", "handles errors", "good UX")
- [ ] Non-goals fence off the tempting extensions
- [ ] Open questions is empty; guesses are listed under Assumptions
- [ ] The review profile is filled in
- [ ] Every decision that extends or rejects a framework default is recorded under Framework defaults (section 6) with the requirement behind it
- [ ] Design notes name behavior, not a hand-written mechanism, unless the library's docs show it has no built-in for it
- [ ] Every assumption about how the framework or a library behaves was checked (docs, source, or a probe) or is marked unverified
- [ ] Checks are green at baseline, or the spec fixes or records each existing failure; nothing in Assumptions contradicts a criterion

## 5. Approval
Show a summary: stories (id + title), non-goals, assumptions, review profile. Ask the user to approve or change it. On approval, set `Status: approved (DATE)`. Then offer the next step: call the Skill tool with "break-down" for this spec.

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
