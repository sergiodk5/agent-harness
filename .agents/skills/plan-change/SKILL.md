---
name: plan-change
description: Proposes how to implement a change as a short plan in chat (goal, how it works today, files to touch, checks, risks) and writes no code until the user approves it. Use when the user asks how to approach, suggest, sketch, or plan a change, wants options before coding, or says not to change anything yet.
argument-hint: "[what to change]"
---

# Plan change

Change: $ARGUMENTS (if blank or an unexpanded placeholder, use the user's message)

The deliverable is a decision, not code. Until the user approves, leave the repository and its environment exactly as you found them.

## 1. Learn how it works today
- Trace the behavior from its entry point to the code that decides it. Note each `path:line` you rely on.
- Find the exemplar a new file would copy (see `.claude/rules/guardrails.md`: exemplar first).
- Read what already constrains the answer: matching `docs/` topics and `.claude/rules/`, `CONTEXT.md` terms, ADRs in `docs/adr/`, and the commits that last shaped these lines.
- When the shape of an interface or where a seam belongs is in question, call the Skill tool with "design-module" for its vocabulary and design-it-twice process.

## 2. Write the plan

```markdown
**Goal:** <the outcome, in one sentence the user can disagree with>

**Today:** <how it works now, with path:line>

**Plan:** <the approach; if there was a close second, why it lost>

| File | Change | Copies |
|---|---|---|
| `path/to/file.ext` | <intent> | |
| `path/to/new_file.ext` (new) | <intent> | `path/to/exemplar.ext:LINE` |

**Proof:** <the tests that will show it works, and what they assert>

**Could go wrong:** <data, compatibility, performance, rollout; "nothing notable" is an answer>

**Needs your decision:** <open choices, or "none">
```

Describe intent, not code. Include a snippet only when words would be less clear.

## 3. Settle and start
If **Needs your decision** isn't empty, call the Skill tool with "grill-plan" to settle the choices, then update the plan. A question or a comment is not approval: start only when the user clearly tells you to. Follow the agreed plan, and stop to say so if the code forces a different one.

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
