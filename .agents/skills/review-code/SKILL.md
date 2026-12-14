---
name: review-code
description: Reviews code changes (uncommitted diff, a branch, a PR, or a path) against the project's best practices in docs/ and .claude/rules/, reporting findings by severity with file:line and concrete fixes. Use when the user asks to review code, changes, a diff, a branch, or a PR, or to check work against best practices before committing. Stack-agnostic (TypeScript, Laravel, Rails, …).
argument-hint: "[pr-number | branch | path] [--base REF]"
allowed-tools: Bash(git diff *) Bash(git status *) Bash(git log *) Bash(git show *) Bash(git ls-files *) Bash(git merge-base *) Bash(git rev-parse *) Bash(git symbolic-ref *) Bash(gh pr diff *) Bash(gh pr view *) Bash(python3 .agents/skills/break-down/scripts/stories.py *)
---

# Review code

Target: $ARGUMENTS (if blank or an unexpanded placeholder, use the target from the user's message; none = uncommitted changes)

Read-only: report findings; do NOT edit files unless the user asks afterwards.

## Prerequisites
- `git` for diffs. If the directory is not a git repo, review the given path's files directly (ask for a path if none was given).
- `gh` only for PR numbers/URLs. If missing or unauthenticated, ask for the branch name or a pasted diff.

## 1. Resolve the target

| Argument | Command |
|---|---|
| empty | `git status --short` + `git diff HEAD`. If clean, diff the current branch vs the default branch |
| PR number or URL | `gh pr diff <n> --repo OWNER/REPO` (+ `gh pr view` for the description and existing review comments; take `OWNER/REPO` from the URL, and always pass `--repo` so gh doesn't guess from a fork's remote) |
| branch name | `git diff <default>...<branch>` |
| file or directory path | read the files in full |

Base: `--base REF` when given (the feature workflow passes its `baseBranch`); otherwise the default branch: `git symbolic-ref --short refs/remotes/origin/HEAD` minus the `origin/` prefix; else `gh repo view --json defaultBranchRef -q .defaultBranchRef.name`; else whichever of `main` or `master` exists locally (`git branch --list main master`); else ask (use `upstream` instead of `origin` when a fork has one); never assume `main`. Diff from `git merge-base <remote>/<default> HEAD` when a remote exists, else `git merge-base <default> HEAD` (local-only repos). Changed files = committed + staged + unstaged + **untracked** (`git ls-files --others --exclude-standard`); read untracked files in full. If nothing to review, say so and stop. Validate the ref here (`git rev-parse --verify <ref>`) and confirm the diff is non-empty, so a bad ref fails now rather than inside parallel subagents.

**Spec source** (for the Spec axis), first match wins: a story file (`.agents/runs/SLUG/stories/US-NNN.json`) passed by the caller, which switches on **Story mode** (below); the PR body and the issues it links (`Closes #45`, tracker URLs); issue references in commit messages; a plan/spec path the user passed; a spec file under `docs/`, `specs/`, or `.scratch/` matching the branch or feature; the approved `plan-change` plan in this conversation. If none exists, ask once; if there is none, skip the Spec axis and say so.

## 2. Load the relevant standards

1. Detect the stack from root files:
   - `package.json` / `tsconfig.json` → `docs/node/`
   - `composer.json` / `artisan` → `docs/laravel/`
   - `Gemfile` / `config/application.rb` → `docs/rails/`
2. Map changed files to topics and read only those, general file first, then the stack file if it exists:

| Changed files | Topics |
|---|---|
| Any source code | `architecture`, `error-handling`, `security`, `code-style` |
| Tests (`*.test.*`, `*.spec.*`, `*_spec.*`, `*Test.*`, `tests/`, `spec/`) | `testing` |
| Migrations, schema, queries, ORM models | `database` |
| Jobs, queues, workers, scheduled tasks | `jobs-and-scheduling` |
| Cache reads/writes, locks | `caching` |
| Outbound API/HTTP calls, SDK clients | `http-clients` |
| Components, views, styles, client state | `frontend` |
| `Dockerfile*`, compose files, `.dockerignore` | `docker` |
| CI workflows, lint/test config, baselines/allowlists | `ci` |
| Config, deploy, logging, dependency manifests | `production` |
| Hot paths, loops, I/O-heavy code | `performance` |

   Path pattern: `docs/<topic>.md`, `docs/<stack>/<topic>.md`.
3. Apply the smell baseline in [reference/smells.md](reference/smells.md) on top: always "possible X", Low/Medium only, and repo standards override it.
4. Also apply `.claude/rules/*.md` and `AGENTS.md`. Project conventions override the generic docs; framework conventions (Laravel, Rails) override generic structure advice.

## 3. Review

**Context first.** Before judging lines, read why the change exists (PR description, commits, linked issue), then look at how the project already solves similar problems and where such code lives.

**Consistency first.** The codebase's established pattern beats the generic docs. Flag a deviation from an existing pattern; don't flag code for following one, even if `docs/` prefers another. For each *new* file, check that it follows a nearby exemplar of the same kind; a new pattern introduced without discussion is a Medium finding.

**The bar for a finding.** Call the Skill tool with "review-standards" (other agents: read `.agents/skills/review-standards/SKILL.md`) and apply it: evidence you verified, confidence gate, severity scale, what never to report. On top of it:
- Old code doing the same wrong thing doesn't make it acceptable; it only lowers severity.
- Treat any newly added lint-disable, baseline/allowlist entry, or weakened check as a finding unless it carries a documented reason.
- **Removals:** when code is deleted or renamed, search for orphaned references: callers, imports, tests, routes, config keys, translation keys, fixtures, docs.
- **API boundaries:** when a request/response contract changes, check both sides agree (method, path, field names and casing, pagination, error shape) and that clients are updated or compatible.

**Check, in this order:** architecture fit → unnecessary complexity → bugs and regressions → security edge cases (authz, malformed input, injection) → error paths → missing tests for new decisions → code quality. Report naming/style last, and only when it matters.

**Severity:** the review-standards scale (Critical/High block; Medium fix or defer with a reason; Low listed only).

**Spec axis.** Check the change against the spec source: (a) requirements that are missing or partial; (b) behavior in the diff that wasn't asked for (scope creep); (c) requirements that look implemented but wrong. Quote the spec line for each finding. Keep this axis separate: a change can follow every standard and still build the wrong thing, or the reverse.

**Story mode** (spec source is a story file). The story is the contract:
- Every acceptance criterion gets `PASS` or `FAIL` with evidence you checked yourself: a test name and `path:line`, or a command you ran and its counts. The implementer's report is a lead, not proof.
- **Tests are mandatory:** each behavioral criterion is covered by a test that would fail without the change (not tautological, not asserting implementation details). Missing tests → FAIL.
- **Scope:** run `python3 .agents/skills/break-down/scripts/stories.py scope .agents/runs/SLUG US-NNN`; out-of-scope files and anything listed in `outOfScope` are High findings.
- **The story itself:** ambiguous or unverifiable criteria, required behavior with no criterion, or contradictions are reported as STORY_GAP (review-standards), not as code findings.
- End with the review-standards verdict block (`VERDICT: APPROVED | CHANGES_REQUESTED`, counts, Checked / Not checked). `APPROVED` needs every criterion PASS, no Critical/High, no Spec missing/looks-wrong, and no story gaps.

**Specialist reviewers (optional).** If you can spawn subagents, run the Spec axis as its own subagent (pass the diff command, commit list, and spec text, and ask for findings under 400 words), and launch the agents below that exist in `.claude/agents/`, all **in parallel, in one message**, passing the target and the list of changed files:
- `security-reviewer`: when the diff touches auth, permissions, owner/tenant scoping, input handling, queries, file/shell access, outbound URLs, secrets, or rendering of user content.
- `performance-reviewer`: when it touches queries, loops over collections, serializers, jobs, caching, or outbound calls.

When the user asks for a strict or thorough review, also launch the baseline panel agents `spec-reviewer`, `code-reviewer`, and `test-reviewer` (and `product-reviewer` for user-facing changes); they apply the shared bar in the `review-standards` skill. Skip specialists for docs-, tests-, or config-only changes. If subagents aren't available, apply those checks yourself using `docs/security.md` and `docs/performance.md`. Merge their findings into your report, deduplicated, and tag each with its source (`[security]`, `[performance]`).

## 4. Report

Use this format:

```markdown
## Review: <target> (<N files>, stack: <stack|generic>)

### Critical
1. `path/to/file.ext:42`: <problem in one sentence>
   - Practice: <rule> (`docs/<topic>.md`)
   - Fix: <concrete change, with a short snippet if helpful>

### High
…

### Medium
…

### Low
…

### Spec
- Missing: <requirement> (spec: "<quoted line>")
- Not asked for: <behavior> at `path:line`
- Looks wrong: <requirement> at `path:line` (spec: "<quoted line>")

**Verdict:** <ready to commit | fix Critical/High first | needs rework> (Story mode: `APPROVED` | `CHANGES_REQUESTED`, plus a per-criterion PASS/FAIL list). <one-line summary>
```

Omit empty severity sections. Report Spec findings only in the `### Spec` section, never re-ranked against the severity sections; the verdict names the worst issue within each axis. Always end with a **Passes:** line listing what actually ran (e.g. `Passes: standards (architecture, security, testing), security-reviewer, performance-reviewer: skipped (docs only)`), so a skipped pass never looks like a clean one, and say whether specialist passes were independent subagents or your own review. If there are no findings, say so. End by offering to apply the fixes.

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
