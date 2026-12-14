# Review and model policy

How implement-story and implement-feature pick reviewers and models for each story. Tight on risky work, cheap on trivial work.

## Contents
- Risk levels
- Reviewer panel
- Adjusting on the fly
- Models per agent
- Aggregating verdicts
- Re-review in fix rounds

## Risk levels
Every story has a `risk`, set by break-down and shown to the user for approval:

| Risk | When |
|---|---|
| **high** | auth/permissions, payments/billing, personal data, data migrations or backfills, public API or contract changes, security-sensitive input, shared core code with many callers, anything the spec's review profile marks critical |
| **medium** | normal feature work: new endpoints, services, UI with logic, background jobs, queries |
| **low** | copy/text, styling, config, docs, small UI without logic, isolated internal helpers |

A new API matches both rows: the story that defines its contract (shapes, errors, status codes) is high; endpoints added within that contract are medium.

Risk can be **raised** on the fly when the actual diff touches high-risk areas. It is never lowered silently; say so and ask.

## Reviewer panel
Every story gets the **baseline**, always:
- `spec-reviewer`: acceptance criteria met, intent not just letter, and story gaps
- `code-reviewer`: architecture, consistency with exemplars, standards, smells, error handling
- `test-reviewer`: tests exist, are meaningful, and cover behavior, edge cases, and failure paths

Add **conditional** reviewers when a trigger applies:

| Reviewer | Triggers |
|---|---|
| `security-reviewer` | authn/authz, owner or tenant scoping, user input handling, queries built from input, file/shell access, outbound URLs, secrets, rendering user content, dependency changes |
| `performance-reviewer` | queries or ORM changes, loops over collections, serializers, background jobs, caching, outbound calls, hot request paths, large-data migrations |
| `product-reviewer` | user-facing behavior: UI, flows, copy, emails/notifications, error messages, public API ergonomics; or the spec's review profile asks for product review |
| `ui-reviewer` | views, components, templates, or styles changed (looks at the running app in a browser) |
| `migration-reviewer` | migrations, schema files, ORM model field changes, backfills, bulk data scripts; a migration also raises the story's risk to at least medium |

The spec's **Review profile** (from write-spec) sets feature-wide preferences, e.g. "product review on every UI story", "performance is critical", "security review everything". These override the triggers.

## Adjusting on the fly
After the implementer finishes, compare the planned panel with the actual diff:
- **Add** a conditional reviewer when its triggers appear in the diff, even if it wasn't planned.
- **Drop** a planned conditional reviewer only when the diff clearly doesn't touch its area; note the drop in the story summary.
- **Never drop** the baseline.
- Persist the change: `python3 .agents/skills/break-down/scripts/stories.py review .agents/runs/SLUG ID --add NAME` (or `--remove NAME`, `--risk LEVEL`).
- If the user tells you, at any point, to add or remove a reviewer or change strictness, update the affected stories the same way and confirm.

## Models per agent
Pass the model on each dispatch (per-call model override). Harnesses without model selection ignore this.

| Agent | low | medium | high | Notes |
|---|---|---|---|---|
| `implementer` | sonnet | sonnet | opus | fix round 1: same implementer resumed; fix round 2: fresh opus |
| `approver` (Finish, once per feature) | opus | opus | opus | |
| `spec-reviewer` | sonnet | sonnet | opus | |
| `code-reviewer` | sonnet | sonnet | opus | |
| `test-reviewer` | sonnet | sonnet | opus | |
| `security-reviewer` | sonnet | opus | opus | never haiku |
| `performance-reviewer` | sonnet | sonnet | opus | |
| `product-reviewer` | sonnet | sonnet | opus | |
| `ui-reviewer` | sonnet | sonnet | opus | |
| `migration-reviewer` | sonnet | opus | opus | never haiku |
| `test-runner` | haiku | haiku | haiku | only runs commands |
| `researcher` | sonnet | sonnet | sonnet | haiku for trivial lookups |

State the chosen models in the per-story plan so the user can override them.

## Aggregating verdicts
Launch the whole panel **in parallel in one message**. Parallel reviewers share the working tree, so they never modify it; experiments (e.g. mutation checks) run in a scratch copy, per review-standards. Each reviewer gets: the story file path, the spec excerpt (story section, related FRs, non-goals), the diff command (`git diff HEAD` plus untracked files), and the test-runner's output.

The story passes only when:
- the test-runner reports green lint, typecheck, and tests
- **every** reviewer returns `VERDICT: APPROVED`
- `stories.py scope` passes

Then:
- **Critical/High** from any reviewer → fix round.
- **STORY_GAP** from any reviewer → stop, even in `--auto`. Show the gap and propose a story/spec edit; continue only after the user approves it.
- **At the 2-round cap**, a test-only or few-line fix is a mini-round re-checked only by the reviewer who asked for it, not an escalation.
- **Medium** → fix it in the same fix round if one is happening anyway; otherwise record it as deferred with a reason in the story summary and `progress.md`. A fix of a few lines is made now, whatever its severity; a deferral whose reason is "outside this story's files" becomes a proposed follow-up story now, not a note.
- **Low** → fix it in the story if a few lines do it; otherwise list it once in the summary and final report. Lows are not passed to later rounds or the branch review.
- Duplicates across reviewers → merge, keep the highest severity, credit each reviewer.
- Before deferring anything, check each finding against the story's criteria and FRs: one that shows a criterion or FR isn't met is at least High, whatever the reviewer rated it (reviewers rate through their own lens).
- Conflicting fixes for the same finding → the orchestrator picks one from the stack's facts (check them, don't guess), records why in the story summary, and tells the user.

## Re-review in fix rounds
After a fix round, re-run only the reviewers that can be affected:
- **Always**: the baseline trio (`spec-reviewer`, `code-reviewer`, `test-reviewer`). Every fix can break criteria, structure, or tests.
- **Every reviewer that returned CHANGES_REQUESTED** in the previous round, to confirm its blockers are resolved.
- **A conditional reviewer that approved** only when the fix touches its area (its triggers above): e.g. a fix that changes input handling brings `security-reviewer` back; a test-only fix doesn't.

Record which reviewers were skipped in the round and why ("security: approved R1, R2 delta test-only") in the story summary and `progress.md`. The final pass before `done` needs a current `APPROVED` from every reviewer that ran in any round: a skipped reviewer's earlier approval counts only if nothing in its area changed since.

