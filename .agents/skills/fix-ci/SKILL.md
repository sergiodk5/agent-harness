---
name: fix-ci
description: Gets a red pipeline green for the right reason: sorts every failing CI check on a branch or pull request by cause, then fixes the cause. Use when CI is red, checks fail on a PR, or the user asks to make the pipeline or PR checks pass. Requires the gh CLI for PR/run logs.
argument-hint: "[pr-number | run-id]"
allowed-tools: Bash(gh pr checks *) Bash(gh pr view *) Bash(gh run view *) Bash(gh run list *) Bash(git log *) Bash(git diff *) Bash(git status *)
---

# Fix CI

Target: $ARGUMENTS (if blank or an unexpanded placeholder, use the user's message; none = the current branch's PR)

## Prerequisites
- `gh`, authenticated. Without it, work from job logs the user provides.

## 1. Collect failures
```bash
gh pr checks <pr>                         # which checks failed
gh run list --branch "$(git branch --show-current)" --limit 5
gh run view <run-id> --log-failed         # only the failing steps' logs
```
Read the PR description and linked issue to understand the intended behavior.

## 2. Classify each failure before editing

| Type | Meaning | Action |
|---|---|---|
| **A. Requirements changed** | The test encodes old, now-intended-to-change behavior | Update the test and say which requirement changed |
| **B. Implementation bug** | The code is wrong | Fix the code; for anything non-trivial, call the Skill tool with "fix-bug" |
| **C. Test is wrong** | Bad assertion, brittle selector, order dependence | Fix the test |
| **D. Infra/flaky** | The job died for a reason the change can't influence: runner lost, registry down, timeout before the first test | One re-run is evidence, two is gambling. Failed again → treat it as real, or report it with the log lines |
| **E. Lint/type/format** | Static checks | Fix at the source; no new suppressions or baseline entries without a stated reason |
| **F. CI config** | The workflow itself: a required check that never runs, missing secrets, permissions | See below; fix the workflow, not the code |

CI-config causes worth checking before touching code:
- **A required check that never reports**: did a `paths:` filter skip its workflow? `docs/ci.md` shows the fix, one final job that always runs.
- **Red only for Dependabot**: it can't read normal Actions secrets.
- **No checks on a bot's push**: pushes made with `GITHUB_TOKEN` don't start workflows.
- **Nothing happens in the merge queue**: the workflow doesn't run on `merge_group`.
- **Cancelled after exactly the time limit**: find the step that hung, then set a sensible `timeout-minutes`.

**A red test is right until you can name the requirement that changed** (type A) or the mistake in the test (type C). Never weaken an assertion, skip a test, or loosen a gate just to go green.

## 3. Fix and verify locally
1. Reproduce each failure locally with the narrowest command (single test file/case, single lint target).
2. Fix, then rerun that narrow command until it passes.
3. Run the broader suite, lint, and typecheck as a regression check.

## 4. Report
Per failure: check name, type (A–F), cause, fix, and local verification result. Commit with a message describing the actual change (not "fix CI"). Ask before pushing.

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
