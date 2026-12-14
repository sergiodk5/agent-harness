---
name: fix-issue
description: Take a bug from report to reviewed, committed fix: diagnose the root cause, turn it into one story with a regression test, then implement, test, and review it with the full panel.
argument-hint: "[issue-number | issue-url | description] [--auto]"
disable-model-invocation: true
---

# Fix issue

Input: $ARGUMENTS (if blank or an unexpanded placeholder, use the user's message)

A bug gets the same strictness as a feature, without the spec interview. You orchestrate: diagnosis comes from `fix-bug`, execution from `implement-story`. You own the gates and commits. `--auto` skips the diagnosis approval; stop conditions still apply.

## Execution brief
Print before starting:

| Phase | Skill / agent | Deliverable | Gate |
|---|---|---|---|
| 1 Intake | gh (if an issue) | the report, reproduction details | |
| 2 Diagnose | fix-bug `--diagnose-only` | root cause + red loop | you approve (unless `--auto`) |
| 3 Story | stories.py | spec in `docs/features/fix-SLUG/`, one story in `.agents/runs/fix-SLUG/` | |
| 4 Fix | implement-story (implementer, test-runner, reviewer panel) | one commit | |
| 5 Finish | docs-writer (if user-facing) | report, PR offer | you approve push/PR |

## 1. Intake
- Issue number or URL: `gh issue view N --repo OWNER/REPO --comments`. Otherwise use the description.
- Collect: symptom, expected behavior, steps, environment, version, and when it started.
- Pick a SLUG: `fix-` + a short kebab-case name.

## 2. Diagnose
Call the Skill tool with "fix-bug" with `--diagnose-only` and the collected report. **Gate:** show the diagnosis (root cause, loop, proposed fix, files, test seam) and wait for approval; with `--auto`, continue unless it reported no loop or no correct seam.

No red-capable loop, or "no correct seam" → stop and discuss with the user. Don't fix what you can't prove.

## 3. Create the story
Write the spec to `docs/features/fix-SLUG/spec.md` and the run state to `.agents/runs/fix-SLUG/`:
- `spec.md`: title, `Type: fix`, the symptom, expected behavior, root cause, non-goals (unrelated cleanups; the "Related" occurrences unless the user wants them fixed here), and the review profile.
- `feature.json`: `branch` = `fix/SLUG` (or the repo's convention); `baseBranch` as in break-down.
- `progress.md` with the standard header.
- `stories/US-001.json` per `.agents/skills/break-down/reference/story-schema.md`:
  - AC1: "A regression test reproduces the bug: it fails before the fix and passes after" (name the minimal repro).
  - AC2: the expected behavior, stated verifiably.
  - AC3 onward: edge cases the diagnosis surfaced.
  - Last: "Lint, typecheck, and the full test suite pass".
  - `files` from the diagnosis, plus the test file; `exemplars` for the test from the test seam.
  - `risk` and `reviewers` per `.agents/skills/implement-story/reference/review-policy.md`. A bug in a high-risk area stays high.

Validate: `python3 .agents/skills/break-down/scripts/stories.py check .agents/runs/fix-SLUG`.

## 4. Fix
Call the Skill tool with "implement-story" for `fix-SLUG US-001`. It creates the branch, implements test-first, verifies, runs the panel, and commits. `spec-reviewer` also confirms the regression test would fail without the fix (the implementer must show it red first).

If the fix reveals more work (the "Related" occurrences, a design problem), don't widen this story. Propose follow-up stories or an `/improve-architecture` run.

## 5. Finish
1. If the fix changes user-visible behavior or documented facts, dispatch `docs-writer` and commit its approved changes as `docs(fix-SLUG): …`.
2. Report: root cause, fix, regression test, verdicts, commit.
3. Offer to push and open a draft PR (linking the issue with `Fixes #N` only if the fix fully resolves it). Offer to comment on the issue. **Only on the user's go-ahead.**

## Stop conditions (also in `--auto`)
- no red-capable loop, or no correct seam for the regression test
- the story ends `blocked`, or a reviewer reports a STORY_GAP
- a Critical security or data-loss finding
- the fix needs files outside its scope and widening changes the plan

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
