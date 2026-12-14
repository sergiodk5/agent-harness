# Feature workflow: how to use it

From an idea to reviewed, tested, committed code, one story at a time. You approve the plan; agents build and check it.

## Before you start
- Fill in the **Commands** section of `AGENTS.md` (test, lint, typecheck). The agents run exactly those.
- Check the **Generators** list in `AGENTS.md`: files the project CLI can create (controllers, models, migrations…) are always generated with it, never hand-written. A hook blocks hand-written ones; add missing generators to `.claude/generators.json`.
- Start from a clean working tree.
- Optional: `.agents/tests/run_all.sh` should print "All checks passed" (it verifies the workflow's own wiring).

## Steps

**1. Run `/implement-feature <your idea>`**
Expect: it says which phase it starts at and prints an execution brief (phases, agents, gates). Add `--auto` if you don't want to be asked after every story.

**2. Answer the interview**
Expect: **one question at a time**, each with lettered options and a recommended answer. Reply with a letter, "as recommended", your own answer, or a question back. Say "all as recommended" to accept the rest, or "batch them" for rounds of up to 4. It looks up facts in the code itself; it only asks you for decisions, including **how critical** the feature is and which extra reviewers it needs (product, security, performance). At the end it lists every decision; confirm or change them.

**3. Approve the spec**
Expect: `docs/features/<slug>/spec.md` with user stories (US-001…), acceptance criteria, requirements, non-goals, assumptions, and a review profile. Check the **non-goals** and **assumptions** closely: they fence what gets built. Say "approve" or ask for changes.

**4. Approve the stories**
Expect: a list of stories with their status, risk (low/medium/high), extra reviewers, and dependencies, plus any `NO EXEMPLAR` warnings (places with no existing pattern to copy). Adjust risk or reviewers now if you like ("make US-004 high risk", "add product review to all UI stories"), then approve.

**5. Watch the first story**
Expect, per story:
- a plan line: story, risk, implementer model, review panel
- the implementer writes tests first, then code, only inside the story's files
- an independent test run
- the reviewer panel in parallel: spec, code, and test reviewers always; security, performance, and product reviewers when needed
- up to 2 fix rounds, then a commit `feat(US-00N): title`. Fix round 1 resumes the same implementer (it keeps its context); fix round 2 starts a fresh Opus implementer (fresh eyes, stronger model). At the cap, a test-only or few-line fix is a mini-round re-checked only by the reviewer who asked for it.

At the end of each story you get a one-screen summary with test counts, verdicts, deferred findings, and the commit hash.

**6. After each story, choose**
`continue`, `pause`, or `adjust` (edit remaining stories or reviewers). To keep the session's context (and cost) small, type `/clear` and then `/implement-feature SLUG` at a pause: it picks up at the next story. With `--auto` it keeps going on its own, running each story in a `story-runner` agent, and stops only for decisions it needs from you. Full review reports are in `.agents/runs/SLUG/reviews/`.

**7. If it stops, read why**
Expect one of:
- **STORY_GAP**: the story itself was ambiguous or incomplete. Approve the proposed story edit.
- **Blocked**: the implementer needed something outside the plan, or 2 fix rounds weren't enough. Decide: widen the story, split it, or fix by hand.
- **Critical finding**: security or data-loss issue. Decide how to proceed.
Then run `/implement-feature <slug>` again; it resumes where it stopped.

**8. Change review needs any time**
Just say it: "this is payments, be paranoid", "skip performance for admin pages". Expect the affected stories' risk and reviewers to be updated and confirmed.

**9. Finish**
Expect: a whole-branch review by the full panel (it also re-rates every finding deferred during the stories), doc updates (README, docs, changelog) for you to approve as one `docs(…)` commit, proposals to move learnings into `AGENTS.md` or project rule files (`.claude/rules/project-*.md`; the harness-managed rule files stay untouched so updates keep applying), a final report, and an offer to push and open a draft PR with a ready description. Nothing is pushed without your yes.

**10. Finally, confirm**
- `git log --oneline`: one commit per story.
- `python3 .agents/skills/break-down/scripts/stories.py list .agents/runs/<slug>`: every story `done`.
- `.agents/runs/<slug>/progress.md`: what changed per story, test counts, deferred findings, learnings.
- The deferred findings list is either fixed or consciously accepted.

## Related flows
- **Bugs** ([fix-issue-workflow.md](fix-issue-workflow.md)): `/fix-issue <issue number | url | description>`: diagnosis (approve the root cause) → one story with a regression test → the same test and review panel → one commit.
- **Refactors** ([improve-architecture-workflow.md](improve-architecture-workflow.md)): `/improve-architecture [area]`: pick from ranked friction candidates, choose among alternative designs, approve behavior-preserving stories, then run `/implement-feature <slug>`.
- **New repo** ([adopt-harness-workflow.md](adopt-harness-workflow.md)): from this repo, `/adopt-harness <path to other repo>` installs everything there, merges with what exists, and fills in its `AGENTS.md`.

## Running phases on their own
Each phase is also a skill you can use directly:
- `write-spec`: idea → approved spec
- `break-down`: spec → story files
- `implement-story`: one story (`US-003` or `next`)
- `review-code`: review any diff, branch, or PR

## Where things are
| What | Where |
|---|---|
| Live dashboard | `python3 .agents/scripts/dashboard.py` |
| Spec (committed) | `docs/features/<slug>/spec.md` |
| Stories, reviews, progress (git-ignored run state) | `.agents/runs/<slug>/` |
| Story helper (check, list, next, status, review) | `.agents/skills/break-down/scripts/stories.py` |
| Review and model policy | `.agents/skills/implement-story/reference/review-policy.md` |
| Shared review bar | `.agents/skills/review-standards/SKILL.md` |
| Agents | `.claude/agents/` |
