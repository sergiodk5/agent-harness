---
name: fix-bug
description: Fixes a bug or performance regression by first building a tight reproduction loop, then finding the root cause through ranked hypotheses, then proving the fix with a regression test that fails without it. Use when the user reports a bug, error, stack trace, failing or slow behavior, or regression, or asks to debug, diagnose, or investigate why something breaks.
argument-hint: "[issue, error message, or description] [--diagnose-only]"
---

# Fix bug

Bug: $ARGUMENTS (if blank or an unexpanded placeholder, use the user's message)

**Root cause first.** A fix that makes the symptom disappear without explaining it is a failure.

**Diagnose-only mode** (`--diagnose-only`, used by fix-issue): run steps 1–4, then stop without changing code (remove any `[DEBUG-` instrumentation) and report:
```
Symptom: <exact symptom>
Root cause: <causal chain, path:line>
Loop: <the red-capable command> → <its current output>
Minimal repro: <smallest scenario>
Proposed fix: <the change, 1–3 lines>
Files: <paths the fix and its regression test will touch>
Test seam: <where the regression test belongs, or "no correct seam: why">
Related: <same pattern elsewhere, or "none">
```

```
Progress:
- [ ] 1. Build a feedback loop
- [ ] 2. Reproduce and minimise
- [ ] 3. Hypothesise
- [ ] 4. Instrument
- [ ] 5. Fix and prove
- [ ] 6. Clean up
```

**Redact as you go.** Commands, outputs, and captured artifacts you show replace every secret with `<REDACTED>`. Build loops against environment variables, so credentials stay in the environment. Quote only the lines of a captured artifact that carry the signal.

## 1. Build a feedback loop
This is the core of the skill: with a **tight** pass/fail signal that goes **red** on this bug, bisection, hypotheses, and instrumentation all just consume it. Spend disproportionate effort here, and be creative. [reference/feedback-loops.md](reference/feedback-loops.md) lists ten ways to build one, how to tighten it, and what to do for flaky bugs and performance regressions.

First, gather the symptom, expected behavior, stack trace or logs, environment, and when it started (recent deploys, `git log` on affected files). Search for prior art: the exact error string and key symbols in the code, closed issues and PRs (`gh search issues "ERROR TEXT" --repo OWNER/REPO`, `gh pr list --state merged --search "SYMBOL"`). Treat each hit as a lead to verify; when old docs or PRs disagree with the code, the code wins.

**Done when** you can name **one command** you have **already run** (show it and its redacted output) that is:
- **Red-capable**: drives the real bug path and asserts the user's exact symptom.
- **Deterministic**: same verdict every run (flaky bugs: a pinned, high repro rate).
- **Fast**: seconds, not minutes.
- **Agent-runnable**: unattended, or a human only through a copy of `scripts/hitl-loop.template.sh`.

Reading code to build a theory before this command exists is the failure this skill prevents. If you truly can't build a loop, stop, list what you tried, and ask the user for access to the environment that reproduces it, a redacted captured artifact (HAR, log dump, recording), or permission to add temporary instrumentation.

## 2. Reproduce and minimise
Run the loop and watch it go red. Confirm it's the failure the **user** described (a nearby failure means a wrong fix) and that it reproduces reliably. Capture the exact symptom.

Then shrink the scenario: cut inputs, callers, config, data, and steps **one at a time**, re-running after each cut.
**Done when** every remaining element is load-bearing: removing any one turns the loop green.

## 3. Hypothesise
Write **3–5 ranked, falsifiable hypotheses** before testing any: "If X is the cause, then changing Y makes the bug disappear." A hypothesis without a prediction is a vibe; sharpen or discard it. Show the ranked list to the user; they often re-rank instantly ("we deployed a change to #3 yesterday"). Continue with your ranking if they don't reply.

## 4. Instrument
Each probe tests one prediction; change one variable at a time. Prefer a debugger or REPL; otherwise add targeted logs where they distinguish hypotheses. Tag every debug log with a unique prefix such as `[DEBUG-a4f2]` so cleanup is one grep.

**Escalate after 3 failed fixes.** If three attempts haven't worked, stop: the problem is probably architectural or your model of the code is wrong. Summarize what you learned and ask the user how to proceed.

## 5. Fix and prove
1. Find a **correct seam** for the regression test: one where the test exercises the real bug pattern as it occurs at the call site. If only a too-shallow seam exists, that is itself a finding: report that the architecture prevents locking this bug down.
2. Turn the minimised repro into a failing test at that seam; watch it fail.
3. Fix the cause minimally: one change, no drive-by refactors, no defensive checks that mask the symptom. If the same pattern exists elsewhere, list it and ask before widening scope.
4. Watch the test pass. **Temporarily revert the fix and confirm the test fails**, then reapply.
5. Re-run the step 1 loop against the original, un-minimised scenario, then the surrounding tests, lint, and typecheck.

## 6. Clean up
- [ ] The original loop no longer reproduces the bug
- [ ] The regression test passes (or the missing seam is documented)
- [ ] No `[DEBUG-` tags remain (`grep -rn "\[DEBUG-" .`)
- [ ] Throwaway harnesses deleted
- [ ] The confirmed hypothesis is stated in the report and the commit message, so the next person learns

## Red flags: go back to step 1 or 3

| Thought | Reality |
|---|---|
| "Let me just try changing X and see" | That's guessing. Get a loop, then a hypothesis. |
| "I'll add a null check here" | Why is it null? Fix that. |
| "It works now, not sure why" | Then it isn't fixed. |
| "The test is flaky, I'll retry it" | Flakiness is a bug with a cause. |
| "I'll fix these three things at once" | You won't know which one mattered. |

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
