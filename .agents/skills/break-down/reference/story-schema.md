# Story schema

## Layout

```
docs/features/SLUG/spec.md   PRD written by write-spec (committed)
.agents/runs/SLUG/           run state (git-ignored)
  feature.json               feature metadata, branch review rounds, approval
  stories/US-001.json        one file per story: status, evidence, review rounds, events
  reviews/                   full reviewer reports
  progress.md                append-only log; "Codebase patterns" section at the top
```

## feature.json

```json
{
  "feature": "Task priority",
  "slug": "task-priority",
  "branch": "feature/task-priority",
  "baseBranch": "main",
  "spec": "docs/features/task-priority/spec.md",
  "created": "2026-09-24"
}
```

## Story file

```json
{
  "id": "US-003",
  "title": "Show priority badge on task cards",
  "story": "As a user, I want to see task priority at a glance so that I can triage faster.",
  "dependsOn": ["US-001"],
  "frs": ["FR-4"],
  "outOfScope": ["Editing priority from the card"],
  "files": ["src/tasks/TaskCard.*", "tests/tasks/**"],
  "exemplars": ["src/tasks/StatusBadge.tsx:12"],
  "builtins": ["none: pure UI component; no framework feature beyond the existing badge"],
  "acceptanceCriteria": [
    { "id": "AC1", "text": "Given a high-priority task, when its card renders, then a red badge labelled High is shown", "evidence": null },
    { "id": "AC2", "text": "Tests cover high, medium, and low priority badges", "evidence": null },
    { "id": "AC3", "text": "Lint, typecheck, and the full test suite pass", "evidence": null }
  ],
  "risk": "medium",
  "reviewers": ["spec-reviewer", "code-reviewer", "test-reviewer", "product-reviewer"],
  "status": "todo",
  "attempts": 0,
  "notes": ""
}
```

| Field | Rules |
|---|---|
| `id` | `US-NNN`, sequential, matches the spec's story id and the filename |
| `story` | "As a …, I want … so that …" |
| `dependsOn` | ids of stories that must be `done` first; never a later-numbered story |
| `frs` | functional requirements from the spec this story satisfies (traceability) |
| `outOfScope` | the spec's non-goals relevant here, plus anything a neighbouring story owns |
| `files` | globs the implementer may create or modify, **including test files**; anything else is out of scope |
| `exemplars` | `path:line` of existing code to copy per component; `"NO EXEMPLAR: …"` when none exists (needs a human decision) |
| `acceptanceCriteria` | verifiable statements; `evidence` stays `null` until the implementer fills it and the reviewer confirms |
| `risk` | `low`, `medium`, or `high`; decides reviewer models and strictness (see `.agents/skills/implement-story/reference/review-policy.md`) |
| `reviewers` | the review panel: always `spec-reviewer`, `code-reviewer`, `test-reviewer`, plus any of `security-reviewer`, `performance-reviewer`, `product-reviewer`, `migration-reviewer` whose triggers apply |
| `status` | `todo`, `in_progress`, `implemented`, `in_review`, `changes_requested`, `done`, `blocked` |
| `attempts` | fix rounds used; the orchestrator stops at 2 |
| `notes` | why a story is `blocked`, or decisions made while implementing |

## Status ownership
- The **implementer** never edits story files. It reports evidence in its final message.
- The **main thread** (implement-story or implement-feature) sets `in_progress`, `implemented`, `in_review`, `changes_requested`, and `blocked`, and copies evidence into `acceptanceCriteria[].evidence`.
- **`done`** is set only when the independent test run is green, `stories.py scope` passes, and **every** panel reviewer returned `VERDICT: APPROVED`.

Use `.agents/skills/break-down/scripts/stories.py` for all reads and status changes, so the files stay valid.

## Mandatory acceptance criteria
Every story includes, as its final criteria:
- At least one criterion stating which behavior the new or updated **tests** cover. Tests are mandatory.
- "Lint, typecheck, and the full test suite pass" (adapt the wording to the stack's checks).
- For UI stories: a UI or end-to-end test that exercises the behavior (default). Add a manual "Verified in a browser: STEPS" criterion only when a test can't cover it; the main thread (or the user) performs that check and records its evidence.
