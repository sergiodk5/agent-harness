# Maintaining agent-harness

Only in the agent-harness repo (never installed into projects). Read before changing skills, agents, hooks, rules, scripts, or tests.

## Skills
Canonical in `.agents/skills/` (read by Codex and other agents), symlinked into `.claude/skills/` for Claude Code.
- `create-skill`: scaffold and validate a new skill.
- `review-code`: review changes against `docs/` and rules.
- `infer-conventions`: detect conventions and record them as rules.
- `write-spec`, `break-down`, `implement-story`, `implement-feature`: the feature workflow.
- `review-standards`: the shared review contract, preloaded by every reviewer.
- `fix-bug`, `fix-ci`, `plan-change`, `resolve-conflicts`, `grill-plan`, `model-domain`, `design-module`.
- User-invoked only (`/name`): `infer-conventions`, `implement-feature`, `fix-issue`, `improve-architecture`, `adopt-harness`.

## Agents (`.claude/agents/`)
Reviewers (preload `review-standards`): `spec-`, `code-`, `test-reviewer` (baseline); `security-`, `performance-`, `product-`, `migration-`, `ui-reviewer` (conditional); `approver` (final gate). Workers: `implementer`, `story-runner` (one story under `--auto`), `test-runner`, `researcher`, `docs-writer`, `doc-explorer`.

## Editing
- Edit skills in `.agents/skills/`, never through the symlinks; after adding or removing one, run `.agents/sync-skill-links.sh`.
- Claude-only skills (depending on `context: fork`, hooks, or shell injection) are real directories in `.claude/skills/`.
- Each skill has `agents/openai.yaml` (Codex metadata; user-invoked skills set `policy.allow_implicit_invocation: false` to match `disable-model-invocation: true`), `evals/trigger-eval.json`, and an "Improving this skill" footer pointing to `.agents/improving-skills.md`.
- Skills call other skills with an explicit instruction: call the Skill tool with "name". Keep shared skills harness-neutral (see "Cross-agent skills" in `.agents/skills/create-skill/reference/authoring-guide.md`).
- Run `.agents/tests/run_all.sh` before committing and check its exit code: links, every skill's validation, the validator/stories/hook/generator/install/session-stats/dashboard/wiring tests, settings JSON, and the context budgets.
- Context budgets: always-loaded and hot-path files have size limits in `.agents/tests/test_budgets.sh`. Replace text rather than add; raising a budget is a deliberate decision.
- Measure a run: `python3 .agents/scripts/session-stats.py [REPO]`; compare runs before and after harness changes.
