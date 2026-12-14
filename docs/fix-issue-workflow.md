# Fix-issue workflow: how to use it

From a bug report to a reviewed, committed fix with a regression test. You approve the diagnosis; agents fix and check it.

## Before you start
- The **Commands** section of `AGENTS.md` is filled in (test, lint, typecheck).
- Clean working tree. For GitHub issues, `gh` is installed and logged in.

## Steps

**1. Run `/fix-issue <issue number | issue url | description>`**
Expect: an execution brief (intake → diagnose → story → fix → finish). For an issue, it reads the issue and its comments; for a description, it may ask for missing details (steps, expected result, environment). Add `--auto` to skip the diagnosis approval.

**2. Watch the diagnosis**
Expect: it builds a **reproduction loop** first (a failing test, script, or command that shows the bug on demand), shrinks it to the minimal case, and ranks 3–5 hypotheses. You may be shown the hypotheses; say if you know one is wrong or right ("we changed #2 yesterday").

**3. Approve the root cause**
Expect a report: symptom, root cause (`path:line`), the reproduction command and its current failing output, the proposed fix, the files involved, and where the regression test will go. Check that the root cause explains the symptom, not just a nearby failure. Say "approve" or push back.

**4. Let it create the story**
Expect: a short spec in `docs/features/fix-<slug>/spec.md` and one story in `.agents/runs/fix-<slug>/`. Its first criterion is always "a regression test fails before the fix and passes after". Risk and reviewers are set like any story; a bug in auth, payments, or data stays high risk.

**5. Watch the fix**
Expect, as for any story:
- a fresh implementer writes the regression test, shows it **failing**, then fixes the code
- an independent test run
- the review panel: spec, code, and test reviewers, plus security, performance, product, or migration reviewers when the fix touches their area
- up to 2 fix rounds, then one commit (`fix(…)` or your repo's convention)

**6. If it stops, read why**
- **No reproduction loop**: it couldn't make the bug happen on demand. Give it access to where it happens, a log, a recording, or permission to add temporary logging.
- **No correct seam**: the code's structure prevents a meaningful regression test. Decide: accept a weaker test, or run `/improve-architecture` on that area first.
- **Blocked / STORY_GAP / Critical finding**: same as in the feature workflow.

**7. Finish**
Expect: doc updates if the fix changes user-visible behavior (you approve them), a report (root cause, fix, test, verdicts, commit), and an offer to push, open a draft PR, and comment on the issue. Nothing leaves your machine without your yes.

**8. Finally, confirm**
- `git log --oneline -3`: the fix commit (plus a `docs(…)` commit if any).
- The regression test exists and is named after the bug's behavior.
- `.agents/runs/fix-<slug>/progress.md`: root cause, test counts, deferred findings.
- Any "same pattern elsewhere" the diagnosis found is either fixed on purpose or noted as a follow-up.

## Tip
For quick debugging without the full flow (no story, no panel), just describe the bug: the `fix-bug` skill handles it inline.
