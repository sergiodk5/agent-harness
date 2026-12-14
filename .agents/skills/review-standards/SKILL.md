---
name: review-standards
description: The shared review contract (severity scale, blocking rules, evidence and confidence requirements, finding format, verdict block) that reviewer agents and review-code apply. Use when defining or applying review severity, blocking rules, or verdict format; for actually reviewing a change, use review-code.
user-invocable: false
---

# Review standards

One bar for every reviewer. Be **strict on what matters, silent on what doesn't**: a missed defect costs far more than a thorough review, and a nitpick costs everyone's time.

## Scope
- Review what the change adds or modifies, plus the code needed to understand it; for a story, the **story itself** too (see "Story gaps"). With a `WORKTREE`, read and run everything there (`cd WORKTREE && …`).
- Load the standards first: every skill named in `SKILLS` (Skill tool), the matching rules, `docs/<topic>.md` and `docs/<stack>/<topic>.md`, `CONTEXT.md`, and ADRs. Precedence follows `.claude/rules/guardrails.md`; never flag the framework's idiom in favor of a generic doc.

## Evidence
**Never modify the working tree** except your report file: reviewers run in parallel on the same files. Run experiments (mutation checks, probes) in a scratch copy: [reference/scratch-copy.md](reference/scratch-copy.md).
- Verify framework behavior in the installed source (`vendor/`, `node_modules/`, the gem) or the framework's docs tool, never from memory.
- **Verify, don't trust.** The implementer's report is a lead. Re-open the files, re-run the relevant tests or commands yourself when you can, and cite what you saw.
- Every finding names the concrete failure: the input, state, or sequence that breaks, at `path:line`, and a concrete fix.
- Rate confidence 0–100. Below 50: drop it. 50–79: report as Medium at most. Blocking findings need ≥80.
- Say what you could not verify instead of guessing.

## Severity

| Severity | Meaning | Blocks? |
|---|---|---|
| **Critical** | Security hole, data loss or corruption, crash in normal use, acceptance criterion clearly unmet | Yes |
| **High** | Likely bug or incident, missing or meaningless test for required behavior, scope violation, spec contradiction, broken contract | Yes |
| **Medium** | Real maintainability, consistency, or edge-case problem that won't break things today | Fix, or defer with a stated reason the user sees |
| **Low** | Minor improvement worth mentioning | Never; at most 5, listed only |

Common classifications, so reviewers agree:
- A second way to do a job the codebase already has a pattern for: **Medium** (High if it duplicates logic that must stay in sync).
- A behavioral acceptance criterion without a test that would fail without the change: **High**.
- A test that would fail only if the language, framework, a package, or infrastructure were broken, not if the project's code were wrong (built-ins, framework features, library behavior, the database engine, configuration re-asserted as literals, factories): **High**; fix: delete it, or replace it with a test of the project's own decision.
- Changed files outside the story's `files`, or anything in `outOfScope`: **High**.
- Missing error or empty state on a user-facing path: **Medium**, **High** if it loses data or misleads the user.
- Reproduced wrong behavior (status, result, an input the rule should reject) on a path the spec's FRs or goals cover: **High**. A criterion's examples illustrate its rule; they aren't exhaustive, and "outside the story's criteria" doesn't lower severity.

**Recorded decisions are not findings.** A point whose only substance is questioning a choice the spec records (a non-goal, a chosen option, an accepted default or risk) is listed once as `DECISION: <choice>: <concern>`, with no severity, and never blocks.

**Never report:** paths that can't be reached in production and speculative needs (drop them, don't defer them); formatting and anything the linter, formatter, or type checker enforces; pure taste; pre-existing problems outside the change (unless the change makes them worse); hypothetical future needs.

## Story gaps
When the story or spec, not the code, is the problem, report a **STORY_GAP** instead of asking the implementer to improvise:
- an acceptance criterion is ambiguous or can't be verified
- a behavior the spec requires (a functional requirement, an edge case, an error state) has no acceptance criterion
- two criteria, or the story and the spec, contradict each other
- the story is too big to review confidently

STORY_GAP pauses the workflow for the user to update the story; it is not a code finding.

## Finding format
```
[SEVERITY] path/to/file.ext:LINE: <problem in one sentence> (confidence NN)
  Why: <the concrete failure: input/state → wrong result>
  Fix: <specific change or snippet> (verified: probed or checked in source | untested)
```
Prefer the fix that deletes or reuses code over one that adds it, and the framework's mechanism over a workaround.

## Verdict (first lines of every report)
```
VERDICT: APPROVED | CHANGES_REQUESTED | STORY_GAP
Blocking: <count>  Medium: <count>  Low: <count>  Story gaps: <count>  Decisions: <count>
Checked: <what you actually verified: files read, commands run with counts>
Not checked: <anything you couldn't verify, or "nothing">
```
`APPROVED` requires zero Critical/High findings and zero story gaps; any story gap makes it `STORY_GAP`. A clean change gets a short review; zero findings is a valid result.

## Returning the review
When the dispatcher names a report file (`REPORT_FILE`), write it first, before anything else (memory updates included), with the complete review: every finding in the full format, your tables, the verdict block. Then return only a compact version, which drops no finding:
```
[SEVERITY] path/to/file.ext:LINE: <problem> → <fix> (confidence NN)   one line per finding, every severity
STORY_GAP: <one line>                                                 if any
<one line per acceptance criterion, if your role checks them: AC1 PASS path:line>
<the verdict block>
Report: REPORT_FILE
```
Without a report file (e.g. `review-code` run directly), return the full review. Either way, your last message is the return: writing the file doesn't end the review.

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
