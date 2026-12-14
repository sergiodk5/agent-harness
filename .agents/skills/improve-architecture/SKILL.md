---
name: improve-architecture
description: Survey where the codebase resists change, pick one improvement, design it twice, and turn it into behavior-preserving refactor stories ready for /implement-feature.
argument-hint: "[area or path] [--since 6.months]"
disable-model-invocation: true
---

# Improve architecture

Scope: $ARGUMENTS (if blank or an unexpanded placeholder: the whole repository; `--since` sets the history window, default 6 months)

Find the refactor with the most leverage, agree its design, and hand off a validated story plan. This skill changes no code; execution happens in `/implement-feature`.

## Execution brief
| Phase | Skill / agent | Deliverable | Gate |
|---|---|---|---|
| 1 Hot spots | git history | ranked list of high-churn areas | |
| 2 Survey | researcher agents (parallel) | friction evidence per area | |
| 3 Candidates | you | Strong / Worth exploring / Speculative | you pick one |
| 4 Design | design-module (design it twice), model-domain | chosen interface + ADR offer | you pick a design |
| 5 Plan | write-spec, break-down | refactor spec + expand–migrate–contract stories | you approve |

## 1. Hot spots
Architecture debt that nobody touches costs nothing; focus where change happens.
```bash
git log --since="6 months ago" --name-only --format= -- <scope> | grep -v '^$' | sort | uniq -c | sort -rn | head -40
```
Group files into areas (module or folder). Rank by churn, and note size (`wc -l`) and how many files change together (`git log --format=%H --name-only` co-change). Skip generated files, lockfiles, and migrations. Read `CONTEXT.md` and ADRs in `docs/adr/`: don't re-litigate a recorded decision unless the friction is real and current.

## 2. Survey
For the top 3–5 areas, dispatch `researcher` agents **in parallel in one message** (or survey them yourself), each asked to find evidence of friction, citing `path:line`:
- **Shotgun surgery**: one kind of change repeatedly touches many files (co-change data).
- **Shallow modules**: interfaces nearly as complex as their implementation; pass-through layers that fail the deletion test.
- **Leaking layers**: transport, persistence, or framework details inside domain logic.
- **Test friction**: tests mocking internals or reaching past interfaces; logic with no test seam at all.
- **Duplicated rules**: the same business rule implemented in several places.
- **Recent bug clusters**: `git log --grep="fix" --since=… -- AREA`.

## 3. Candidates
Present each candidate as:
```
[Strong | Worth exploring | Speculative] AREA: the problem in one sentence
  Evidence: path:line, churn N commits, co-change M files, bugs K
  Proposed direction: e.g. "deepen X behind one interface", "move rule Y into Z"
  Leverage: what gets easier; Risk: what could break; Size: S/M/L
```
**Strong** needs evidence from at least two kinds (e.g. churn + shotgun surgery). Ask the user which candidate to pursue; stop if none is worth it. That's a valid outcome.

## 4. Design
Call the Skill tool with "design-module" and use its design-it-twice process for the chosen candidate: at least three radically different interfaces, compared on depth, locality, and seam placement, ending in a recommendation. The user picks (or asks for a hybrid).

If the decision is hard to reverse, surprising, and a real trade-off, call the Skill tool with "model-domain" to offer an ADR.

## 5. Plan
1. Call the Skill tool with "write-spec" with the chosen design as input. The spec is `Type: refactor`: goals are the leverage gained; the non-goals must include "no behavior change"; stories follow expand → migrate → contract. The interview can be short, since most decisions are already made.
2. Call the Skill tool with "break-down". Refactor ordering applies: characterization tests first when coverage is weak, and every story keeps the system green.
3. **Done when** the stories are approved. Tell the user to run `/implement-feature SLUG` to execute them.

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
