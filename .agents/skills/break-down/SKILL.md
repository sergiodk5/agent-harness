---
name: break-down
description: Converts an approved feature spec into small, dependency-ordered story files (.agents/runs/SLUG/stories/US-NNN.json) with file scopes, exemplars, and verifiable acceptance criteria, so each story can be implemented and verified in isolation. Use after a spec is approved, or when the user asks to break a spec, PRD, or plan into stories, tasks, or tickets.
argument-hint: "[feature slug or spec path]"
---

# Break down

Spec: $ARGUMENTS (if blank or an unexpanded placeholder: the spec discussed in the conversation, else the most recent `docs/features/*/spec.md`)

Produce `feature.json` and one JSON file per story under `.agents/runs/SLUG/` (git-ignored run state; only the spec is committed), validated and approved. Format and field rules: [reference/story-schema.md](reference/story-schema.md).

## 1. Check the spec
- `Status:` must be `approved` and **Open questions** must be empty. If the spec's check baseline lists existing failures, carry them into the stories as written there (a fix criterion in the first story, or the "no new failures" wording). Otherwise stop and offer to call the Skill tool with "write-spec" to finish it.
- Read the whole spec: stories, functional requirements, non-goals, assumptions, design notes.

## 2. Research
For the components the stories need, find exemplars and the files to change. If you can spawn subagents, launch `researcher` agents **in parallel in one message**, one per area (e.g. data layer, backend, UI), each given the relevant stories. Otherwise do the research yourself following `.claude/agents/researcher.md`.

## 3. Write the stories
Create `.agents/runs/SLUG/feature.json` (branch: `feature/SLUG` unless the repo's convention differs; baseBranch = the default branch: `git symbolic-ref --short refs/remotes/origin/HEAD` minus the `origin/` prefix; else `gh repo view --json defaultBranchRef -q .defaultBranchRef.name`; else whichever of `main` or `master` exists locally (`git branch --list main master`); else ask; never assume `main`) and one `stories/US-NNN.json` per spec story:
- **Size**: the largest slice one fresh agent finishes well, describable in 2–3 sentences: every story pays an implementer, a test run, and a full panel, so merge small stories that share files and reviewers; split any that's too big (renumber the spec to match).
- **Order and dependencies**: data/schema → backend → UI → aggregate views; `dependsOn` only earlier stories.
- **Refactors** (`Type: refactor`): behavior must not change, so order as **expand → migrate → contract**: add the new structure alongside the old; move callers in batches sized by blast radius; remove the old structure last. Every story leaves the system working and all existing tests green. If the touched behavior has weak test coverage, the **first** story adds characterization tests at the agreed seams. Acceptance criteria state "existing tests pass unchanged" plus what moved.
- **files**: the tightest globs that cover the change **and its tests**, including everything the project's generators write or touch for it (e.g. `nest generate controller` also creates the `.spec.ts` and updates the parent `*.module.ts`; `rails generate model` adds a migration and test files). Name the generator command for each new file in the story's `notes`. Too tight and the implementer stops as out of scope; too loose and scope creep goes unnoticed.
- **exemplars**: from the research; `NO EXEMPLAR: reason` where none exists.
- **builtins** (required, checked by `stories.py check`): the framework/library features this story must use, each with its source from the research, or `none: reason`. A spec design note or story note that prescribes a hand-written mechanism a built-in covers is a conflict: propose the spec edit at the approval gate instead of copying the recipe.
- **outOfScope**: the spec's non-goals that are tempting here, plus work a neighbouring story owns ("filters: US-005").
- **Production change:** a story changes production code; test-only work belongs to the story that owns the behavior.
- **acceptanceCriteria**: from the spec, plus the mandatory ones (a tests criterion, the lint/typecheck/suite criterion, a UI test for UI stories). Each gets `"evidence": null`. Criteria cover only what the implementer can change (code, tests, generated files); notes in `progress.md`, story files, or the spec are the orchestrator's job, not criteria.
- **risk** and **reviewers**: apply the review policy at `.agents/skills/implement-story/reference/review-policy.md` (risk table, baseline plus triggered conditional reviewers) and the spec's review profile. A `critical` profile makes every story `high`.
- `status: "todo"`, `attempts: 0`.

Create `.agents/runs/SLUG/progress.md` if missing:
```markdown
# Progress: FEATURE NAME

## Codebase patterns
<!-- Reusable learnings for later stories; curated, not a log. -->

## Log
```

## 4. Validate
```bash
python3 .agents/skills/break-down/scripts/stories.py check .agents/runs/SLUG
```
Fix every ERROR and rerun until it exits 0. `check` also rewrites story files in the format `stories.py` itself writes (`FORMAT:` lines), so later status changes produce small diffs; that's expected. Resolve or justify each WARN; a "consider splitting" warning means split the story unless you can say why it must stay whole, and mention it in the approval summary either way.

## 5. Approval
Show the output of `stories.py list .agents/runs/SLUG` (status, risk, extra reviewers, dependencies), plus any **NO EXEMPLAR** items and scope decisions that need the user's call. Record each decision in the story (`"NO EXEMPLAR: approved: minimal X in Y"`) so the implementer never has to ask. Invite changes to risk or reviewers; apply them with `stories.py review`. Ask the user to approve or adjust. **Done when** the user approves the stories. Then offer: tell the user to run `/implement-feature SLUG` to execute them, or call the Skill tool with "implement-story" for a single story.

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
