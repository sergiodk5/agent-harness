---
name: grill-plan
description: Stress-tests a plan, design, or decision by interviewing the user one question at a time (or in small rounds on request) until every open decision is settled, recommending an answer for each and looking up facts itself, then confirms the full decision list. Use when the user wants to be grilled, wants to pressure-test their thinking, or a plan still has open decisions before implementation.
argument-hint: "[plan, decision, or idea] [--rounds]"
---

# Grill plan

Topic: $ARGUMENTS (if blank or an unexpanded placeholder, use the plan or idea in the conversation)

Interview the user until you reach a shared understanding. Map the topic as a **design tree**: every decision branches into the decisions that depend on it. The **frontier** is every decision whose prerequisites are already settled.

## One question at a time (default)
Ask **one** question per message, then wait for the answer. If the harness has a multiple-choice question tool, use it: the lettered options become its options, recommended first, and everything the user needs to decide goes inside the question, since text printed before it can scroll out of view. Otherwise use this text format, short enough to read at a glance:

```
**Decision 3: <title>**  (2 settled, ~4 to go)
<one or two lines of context: why it matters, what you found in the code>
  A. <option>
  B. <option>
  C. <option>
Recommended: B, <one-line reason>
```

- **Order**: pick the most consequential open question on the frontier first: the one whose answer changes the most other decisions or is hardest to reverse. Leave cosmetic choices for last.
- The user can answer with a letter, "as recommended", their own answer, or a question back. Discuss before moving on if they ask.
- "**All as recommended**" (or "rest as recommended") accepts your recommendation for every remaining decision; go straight to the summary.
- Each answer can reshape the tree: recompute the frontier before the next question, and drop questions the answer made irrelevant.

## Rounds (on request)
When the user asks for rounds (`--rounds`, "batch them", "ask several at once"), ask the frontier in rounds of **at most 4** questions, most consequential first, same format, separated by `---`. Letter the options so a round can be answered in one line ("1A, 2 as recommended, 3: something else"). Switch back to one at a time whenever the user asks.

## What not to ask
- **Facts**: look them up (below).
- **Settled decisions**: anything the user already decided, the project already records (`AGENTS.md`, rules, ADRs, consistent code), or the framework settles by an official default. Use it and list it under "Defaults applied" in the summary; the user can still override it there.
- Ask only where there's a genuine choice: the framework has no default, offers several equally official options (e.g. which ORM), or the project's needs differ from the default.
- **When the framework has a default that doesn't meet the requirements, still show it**: make it one of the options, marked `(framework default)`, and say in one line which requirement it fails (e.g. "Rails default: `errors` hash on 422 plus `{status, error}` for exceptions; two shapes, and debug pages in development"). Build the recommendation on the default where you can (wrap or extend it rather than replace it). Never drop the default silently.

## Facts vs decisions
Finding **facts** is your job: when a question needs something from the codebase, docs, or tools, look it up (dispatch a subagent if you can) instead of asking. **Decisions** are the user's: put each one to them and wait.

## Done: confirm the decisions
**Done when** the frontier is empty: every branch visited, nothing silently assumed. Then show every decision as one numbered list and ask the user to confirm or change any of them:

```
Decisions
1. Persistence: in memory behind a repository interface (recommended)
2. Validation: zod with a ZodValidationPipe (your choice; departs from the framework default ValidationPipe + class-validator: <reason>)
3. …
Defaults applied: <framework or project defaults used instead of asking, e.g. "validation: NestJS ValidationPipe + class-validator (framework default)">
Assumed without asking: <small choices you made, each with a one-line reason>

Confirm, or tell me which to change.
```
The confirmation is its own stop: wait for the user's reply even when every answer matched your recommendation, and never fold it into a later approval. Act on the decisions only after the user confirms. A change reopens the affected branch: ask any questions it unsettles, then show the list again.

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
