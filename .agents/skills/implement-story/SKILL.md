---
name: implement-story
description: Implements one story from .agents/runs/SLUG/stories/ end to end (fresh implementer, independent test run, a strict parallel reviewer panel sized to the story's risk, bounded fix rounds) and commits it only after it passes. Use when the user asks to implement, build, or work on a specific story (e.g. US-003) or the next story of a broken-down feature.
argument-hint: "[SLUG] [US-NNN | next]"
---

# Implement story

Target: $ARGUMENTS (if blank or an unexpanded placeholder, take the feature and story from the user's message; "next" or no id = the next runnable story)

The story file is the contract. The **orchestrator** (you: the main session, or a `story-runner` agent under `implement-feature --auto`) owns status, git, and `progress.md`, and never edits code (every change goes through the implementer); subagents do the work and report. Reviewer selection, models, and verdict rules: [reference/review-policy.md](reference/review-policy.md).

Below, `$S` is shorthand for `.agents/skills/break-down/scripts/stories.py` and `$F` for `.agents/runs/SLUG` (the git-ignored run state; the spec is `docs/features/SLUG/spec.md`). They are not shell variables: write the full paths in every command.

## 0. Preconditions
- `python3 $S check $F` passes. Resolve the story id: `python3 $S next $F` when none was given. `BLOCKED`/`NONE` → report and stop.
- The story's `dependsOn` are all `done`, and its status is `todo` or `changes_requested`. An interrupted story (`in_progress`, `implemented`, `in_review`) → `python3 $S resume $F ID` first.
- The branch from `feature.json` is checked out (create it from `baseBranch` if it doesn't exist); with a `WORKTREE`, the story's branch is checked out there instead.
- With a `WORKTREE` (parallel runs): every code, test, git, and scope command runs there (`cd WORKTREE && …`), every agent you dispatch gets `WORKTREE`, and the run state stays at `$F` in the main checkout (use its absolute path).
- The working tree is clean apart from `$F/` and `.claude/agent-memory-local/`. Otherwise ask the user how to proceed.

Before dispatching, show one table: story, risk, implementer model, reviewers with models.

## 1. Implement
`python3 $S set $F ID in_progress`. Dispatch a fresh `implementer` subagent (no `name`; keep the agent id it returns so fix round 1 can resume it), with the model for the story's risk, passing:
- `STORY`: `$F/stories/ID.json`
- `SPEC_EXCERPT`: the story's section, its FRs, and the non-goals from `spec.md`
- `PATTERNS`: the "Codebase patterns" section of `$F/progress.md`
- `PORT` and `SCREENSHOTS` (stories touching the UI): a dev-server port unique to this story (5100 + its number) and `$F/screenshots/`; pass them to `ui-reviewer` and `product-reviewer` too
- `SKILLS`: the project's skills for the story's area by name (e.g. a framework's best-practices and testing skills); pass the same list to every reviewer

Without subagent support, do the implementer's job yourself per `.claude/agents/implementer.md`.

`Status: BLOCKED` → `python3 $S set $F ID blocked --note "REASON"`, report to the user, stop.

## 2. Verify
Never rely on the implementer's claims.
1. **Scope**: `python3 $S scope $F ID`. Out-of-scope files become High findings. If a change outside `files` is genuinely needed, ask the user whether to widen `files`.
2. **Adjust the panel** to the actual diff, read as `git diff HEAD --stat` plus `git status --short` (the reviewers read the full diff themselves; keep full diffs and whole files out of this thread unless a decision needs them) (add triggered reviewers, drop untouched conditional ones, raise risk if needed) and persist it with `python3 $S review $F ID …`.
3. `python3 $S set $F ID implemented`, then `python3 $S set $F ID in_review`. **Tests and review together**: in **one message**, in the background, dispatch `test-runner` (haiku) for lint, typecheck, and the full suite, and every reviewer in `reviewers`, each with its model for the risk, passing the story path, spec excerpt, diff command (`git diff HEAD` plus untracked files), the implementer's reported test counts, and `REPORT_FILE: $F/reviews/ID-rN-REVIEWER.md` (N = review round, starting at 1). Each returns the compact form from review-standards; the returned verdict is authoritative, the report file best-effort. Never poll files or wait in shell loops. Record each verdict as it lands: `python3 $S verdict $F ID REVIEWER VERDICT MODEL` (`set … in_review` opened the round with every reviewer pending). A reviewer that returns no verdict: read its report file; if there's none, re-run that reviewer. Without subagent support, call the Skill tool with "review-code" in Story mode instead.
4. **Manual checks**: for any criterion that needs a manual check (e.g. "Verified in a browser: STEPS"), perform it yourself if you have the tools (browser automation), or ask the user to do it; record the result with `python3 $S evidence $F ID ACn "…"` before the reviewers' verdicts are aggregated.
5. **Aggregate** per the policy: merge duplicates, keep the highest severity. Red tests are a High finding.

**Done when** the tests are green, the scope check passes, and **every** reviewer returns `VERDICT: APPROVED`.

## 3. Outcomes
- **Critical security or data-loss finding**: stop and report before any fix round, even in `--auto`. Continue only on the user's decision.
- **STORY_GAP** from any reviewer: stop, even in `--auto`. Show the gap with a proposed edit to the story (and spec, if needed); apply it only after the user approves, re-run `python3 $S check $F`, then continue from step 1 or 2 as appropriate.
- **Critical/High, red tests, or scope violation** → fix round: `python3 $S set $F ID changes_requested --attempt`, then send `FINDINGS` (the compact lines, open Medium findings included, plus the report file paths for detail): fix round 1 **resumes** the implementer by its agent id; fix round 2 dispatches a **fresh opus** implementer with `FINDINGS`, the story, and the diff (also the fallback when resuming fails). Repeat step 2, re-running only the reviewers the policy's "Re-review in fix rounds" section selects (`set … in_review --only R1,R2` carries the rest). After two failed rounds: `python3 $S set $F ID blocked --note "SUMMARY"`, show the remaining findings, stop.
- **Medium only** → fix them if a fix round is happening anyway; otherwise record each as deferred with a reason in the summary and `progress.md`.
- **Low** → list only.

## 4. Complete and commit
1. Record evidence for each criterion as confirmed by `spec-reviewer` and `test-reviewer`: `python3 $S evidence $F ID AC1 "…"`, then `python3 $S set $F ID done` (it refuses if any evidence is missing).
2. Append to `$F/progress.md` under `## Log`:
   ```
   ### ID: TITLE (DATE)
   - Changed: FILES
   - Tests: COUNTS
   - Review: PANEL, fix rounds N, deferred: …
   - Learnings: …
   ```
   Promote reusable learnings into "Codebase patterns" (general and reusable only), and correct any pattern a fix round proved wrong.
3. Commit: stage the story's changed files (plus `docs/features/SLUG/spec.md` if the run edited it), and nothing else; the run folder is git-ignored. Message: follow the repo's convention (`git log --oneline -10`); default `feat(ID): TITLE`. Never push.
4. Report: story, files, test counts, panel and verdicts, deferred findings, commit hash, and the next runnable story (`python3 $S next $F`).

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
