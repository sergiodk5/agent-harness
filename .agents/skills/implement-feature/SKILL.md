---
name: implement-feature
description: Take a feature from idea to reviewed, committed stories: interview, spec, story breakdown, then one story at a time with independent tests and review.
argument-hint: "[idea | SLUG | next] [--auto [--parallel]] [--from spec|breakdown|stories|finish]"
disable-model-invocation: true
---

# Implement feature

Input: $ARGUMENTS (if blank or an unexpanded placeholder, use the user's message)

You orchestrate; the phase skills and agents do the work. You own every approval gate, story status change, and commit. Ask each gate with what is being approved in the question itself (the short summary), so it stays visible when the harness shows a question picker. The spec is committed at `docs/features/SLUG/spec.md`; run state (stories, reviews, progress) lives in the git-ignored `.agents/runs/SLUG/` (layout: `.agents/skills/break-down/reference/story-schema.md`).

## Entry point
Pick one and **say which** before doing anything:

| State | Start at |
|---|---|
| `next` | the first `- [ ]` item of `.agents/runs/backlog.md`: mark it `- [x] ITEM → SLUG`, then 1. Spec |
| An idea, no spec | 1. Spec |
| `spec.md` exists but isn't approved, or has open questions | 1. Spec (resume it) |
| Approved spec, no `stories/` | 2. Breakdown |
| Stories exist, some not `done` | 3. Stories (resume from `stories.py next`) |
| All stories `done` (`stories.py next` prints `NONE`) | 4. Finish |
| A story is `in_progress`, `implemented`, or `in_review` (interrupted) | 3. Stories: `stories.py resume` it first |
| A story is `blocked` | show its note; resolve with the user before continuing |

`--from PHASE` overrides the detection. `--auto` removes the pause after each story (gates 1, 2, and 4 always stay). `--parallel` (only with `--auto`) runs independent stories at the same time, each in its own worktree.

## Execution brief
Before launching anything, print a table of the phases you're about to run:

| Phase | Skill / agent | Deliverable | Gate |
|---|---|---|---|
| 1 Spec | write-spec (→ grill-plan, model-domain, design-module) | `spec.md`, approved | you approve |
| 2 Breakdown | break-down (→ researcher agents) | `stories/*.json`, validated | you approve |
| 3 Stories | implement-story × N (→ implementer, test-runner, reviewer panel); with `--auto`, one `story-runner` agent per story | one commit per story | per story, unless `--auto` |
| 4 Finish | full reviewer panel on the whole branch → approver ∥ docs-writer | decision.md, docs commit, merge | ESCALATE → you decide; APPROVE → you confirm the merge (auto under `--auto`); push/PR always yours |

Once stories exist, add a second table from `stories.py list`: per story, its risk, reviewer panel, and the models chosen per the review policy at `.agents/skills/implement-story/reference/review-policy.md`. The user can override any of it.

## 1. Spec
Call the Skill tool with "write-spec". **Gate:** the user approves the spec.

## 2. Breakdown
Call the Skill tool with "break-down". **Gate:** the user approves the stories.

## 3. Stories
Repeat until `python3 .agents/skills/break-down/scripts/stories.py next .agents/runs/SLUG` prints `NONE` (all done). `STALLED`/`BLOCKED` output means a story needs attention: resume or resolve it; never go to Finish while any story isn't `done`:
1. Without `--auto`: call the Skill tool with "implement-story" for the next story. With `--auto`: dispatch a `story-runner` agent (no `name`; resume it by the agent id it returns) with `FEATURE_DIR` and the story id, so each story's reports stay out of this session (without subagent support, call implement-story as above). A `NEEDS DECISION` return → ask the user, then resume that runner with the answer (send it a message; if it can't be resumed, dispatch a new one, which resumes from the story files). Check each return against `stories.py list`: if the runner's claim and the story's status disagree, or no report arrived, rebuild the summary from the story file, `reviews/`, and `progress.md`.
2. Show a one-screen summary: story, files, test counts, verdict, every finding (compact lines; deferred ones marked), commit.
3. Without `--auto`: ask **continue / pause / adjust the remaining stories**, and mention that `/clear` then `/implement-feature SLUG` continues with a fresh context (all state is in the story files and `progress.md`). With `--auto`: continue unless a stop condition fires.

**With `--parallel`:** take a batch from `stories.py parallel .agents/runs/SLUG` (ready, non-overlapping `files`, up to 3). For each story: `git worktree add .claude/worktrees/SLUG-ID -b SLUG-ID FEATURE_BRANCH`, run the project's worktree setup (`AGENTS.md` Commands), then dispatch the batch's `story-runner`s in one message, each with its `WORKTREE`. As each returns done, merge it in the main checkout on the feature branch (`git merge --no-ff --no-edit SLUG-ID`: git's default message passes commit-message hooks; then `git worktree remove` and `git branch -d`); a conflict → call the Skill tool with "resolve-conflicts", and stop for the user if it can't be resolved. After a batch merges, run the full suite on the feature branch (red → a fix round on the branch), then take the next batch.

If the remaining stories change (the user adjusts, or a story reveals new work), update the story files, re-run `stories.py check`, and show the change before continuing. A story created mid-run (from a STORY_GAP or the branch review) meets the same bar as planned ones: one concern per story, its spec section written in the same commit, its framework-behavior assumptions verified as in write-spec's self-check, and a `spec-reviewer` pass on the story file itself (criteria verifiable, consistent with the FRs and done stories) before it is implemented.

**Harness updated mid-run.** If agent-harness files change while a feature is in flight (an `install.py --update`):
- Commit the harness files on their own (`chore: update agent-harness`) before the next story step, so they never mix with story changes. `stories.py scope` ignores harness-installed files.
- Apply changed rules to **remaining** stories only after showing the user what changes; a story already in review finishes under the rules it started with unless the user says otherwise.

**Review changes on the fly.** When the user changes review needs ("be paranoid, it's payments"), apply it to the remaining stories with `stories.py review .agents/runs/SLUG ID --add/--remove NAME --risk LEVEL` and record it in the spec's review profile; the baseline reviewers stay. When a diff reveals a sensitive area the plan missed, raise risk or add reviewers for later stories that touch it.

## 4. Finish
1. **Whole-branch review.** Collect every deferred Medium from `progress.md` (with story and reviewer) and give each item to the reviewer whose area it is, plus `spec-reviewer`, to **re-rate** in the context of the whole branch: a deferral can turn out to be a blocker once the stories combine. Open the round with `stories.py branch .agents/runs/SLUG REVIEWER…`, record each verdict as it lands with `stories.py verdict .agents/runs/SLUG branch REVIEWER VERDICT`, and launch in parallel, on `git diff BASE...HEAD` with the whole spec as the source and `REPORT_FILE: .agents/runs/SLUG/reviews/branch-rN-REVIEWER.md`: `spec-reviewer` (every FR and story delivered, nothing from the non-goals shipped, cross-story consistency), `code-reviewer`, `test-reviewer`, plus every conditional reviewer used by any story. Use the models for the highest risk among the stories. Any blocker or STORY_GAP → discuss with the user before fixing (the fix becomes a new story or a follow-up). For `DECISION:` items the recommended option is keeping the decision. Branch fix rounds log to `progress.md` like stories. Only Critical, High, or STORY_GAP starts another round; Mediums follow the review policy, and a fix of a few lines is a fix round on the branch, re-checked by the reviewers whose area it touches, not a new story. After fix stories land, run the panel again as round N+1 on the whole branch, choosing reviewers as for a fix round (review policy), until no blockers remain; after two rounds, ask the user before another. Without subagent support, call the Skill tool with "review-code" on the branch with `--base BASE` instead.
2. **Approve and document, in parallel.** Once the branch review has no blockers, dispatch in **one message** the `approver` (run folder, spec, branch, base, the branch reports; it judges the code as committed now) and `docs-writer` (`FEATURE_DIR`, the branch diff; it writes files, you commit them after the decision). Record the decision: `stories.py approval .agents/runs/SLUG APPROVE|ESCALATE GRADE`. Commit the doc changes as `docs(SLUG): …` (interactive: after the user approves them); keep the PR description draft.
3. **Follow-ups.** List what the run skipped, from evidence only: deferred Mediums, `DECISION:` items with a cost, accepted risks, the implementers' out-of-scope needs, the approver's non-blocking findings, and non-goals the interview set aside. Give each its source, why it was skipped, and a size (S/M/L). The user picks which to keep; append those to `.agents/runs/backlog.md` (create it if missing) as `- [ ] ITEM (SOURCE; SIZE)`, and put the rest in the PR description.
4. Consolidate `progress.md`: propose moving durable "Codebase patterns" into `AGENTS.md` or **project-owned** rule files (`.claude/rules/project-<area>.md`, or the framework tooling's own rules mechanism when it has one; never edit harness-managed rule files, see *Project rules* in `AGENTS.md`), and offer ADRs for hard-to-reverse decisions made along the way. Apply only what the user approves.
5. Report: stories done, commits, total test counts, deferred findings, anything left for a manual check.
6. **Merge.** `ESCALATE` → stop and show `decision.md`'s "For you", in every mode. `APPROVE` → interactive: show the grade and ask to merge; `--auto`: merge locally (`git checkout BASE && git merge --no-ff --no-edit BRANCH` on a clean checkout, otherwise ask), then delete the feature branch. Never push: with a remote, offer push and a draft PR with the docs-writer's description.

## Stop conditions (also in `--auto`)
Stop, report, and wait for the user when:
- a story ends `blocked` (implementer blocked, or 2 fix rounds exhausted)
- any reviewer reports a STORY_GAP
- a Critical security or data-loss finding (High findings go through the normal fix rounds)
- a story needs files outside its scope and widening it changes the plan
- `stories.py check` fails after an update
- a required agent or skill is unavailable (say which one)
- the next action is irreversible or outward-facing (push, deploy, data migration on shared data)

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
