# AGENTS.md

Instructions for AI coding agents (Claude Code, Codex, Cursor, OpenCode, …) working in this repository. `CLAUDE.md` imports this file; keep all shared guidance here.

## Project
<!-- Fill in when adopting agent-harness in a project: one paragraph on what the app is. -->
- Stack: TODO (e.g. TypeScript + Node, PHP + Laravel, Ruby on Rails)

## Commands
<!-- Fill in. Prefer project scripts over raw tool invocations. -->
- Install: `TODO`
- Dev server: `TODO`
- Test (all / single file): `TODO` / `TODO <path>`
- Lint + format: `TODO` (also enforced by pre-commit hooks)
- Typecheck / static analysis: `TODO`
- Browser checks (UI stories): `playwright-cli` (`@playwright/cli`; ask before installing)
- Worktree setup (for `--parallel`): `TODO` (install dependencies, a separate database and test database, a separate port)
- Env for agents: `TODO` (agents read `.env` from `.env.example` when it holds only local dev values; otherwise `.env` reads are denied and agents pass values inline, e.g. `DATABASE_URL=… <cmd>`)

Generators (the project's CLI creates these files; creating them by hand is blocked, see `.claude/rules/generators.md`):
<!-- Fill in from the CLI's help, e.g. `npx nest generate --help`, `php artisan list make`, `bin/rails generate --help`. -->
- Per file (required): TODO
- Scaffolds (optional, whole resource): TODO

Agent tips:
- Redirect long-running output to a log and read the tail: `<build cmd> > build.log 2>&1; tail -n 30 build.log`.
- Run the narrowest tests that cover a change first; run the full suite before finishing (or ask the user to).

## Standards
- **Rules:** `.claude/rules/*.md` are binding; files with `paths:` frontmatter apply only to matching files. Claude Code loads them automatically; other agents read the matching files before editing.
- **Best practices:** `docs/` and `docs/<stack>/`; read the relevant topic before non-trivial work.
- **Domain:** terms in `CONTEXT.md`, decisions in `docs/adr/`.
- **Project rules:** never edit harness-managed rule files (listed in `.agents/harness-manifest.json`); project rules go in `.claude/rules/project-<area>.md`, or in the framework tooling's own rules mechanism when it has one (e.g. Laravel Boost's `.ai/rules`).
- **Monorepos:** package guidance in `<package>/AGENTS.md` (plus a `CLAUDE.md` containing `@AGENTS.md`).

## Feature workflow
`/implement-feature <idea | slug | next> [--auto [--parallel]]` runs spec → stories → implementation → finish; guide: `docs/feature-workflow.md` (also `docs/fix-issue-workflow.md`, `docs/improve-architecture-workflow.md`, `docs/adopt-harness-workflow.md`).
1. `write-spec`: interview, then `docs/features/SLUG/spec.md` (committed). **You approve.**
2. `break-down`: stories in `.agents/runs/SLUG/` (git-ignored run state). **You approve.**
3. `implement-story` per story: implementer, tests and the reviewer panel, at most 2 fix rounds, one commit.
4. Finish: whole-branch review, then `approver` and `docs-writer`; follow-ups go to `.agents/runs/backlog.md`.

Only a story's orchestrator changes its status (via `.agents/skills/break-down/scripts/stories.py`) or commits; `done` needs evidence for every criterion. Never push without asking. Watch a run: `python3 .agents/scripts/dashboard.py`.

## Skills and agents
Skills live in `.agents/skills/` (symlinked into `.claude/skills/`), agents in `.claude/agents/`; each describes when it's used. User-invoked only: `infer-conventions`, `implement-feature`, `fix-issue`, `improve-architecture`, `adopt-harness`. If `.agents/MAINTAINING.md` exists (the agent-harness repo only), read it before changing skills, agents, hooks, rules, or tests.

## Framework tooling
If the framework ships its own agent guidelines (e.g. Laravel Boost writes a `<laravel-boost-guidelines>` block into this file), keep project content **outside** the generated block so regeneration doesn't erase it. Framework guidelines take precedence for framework-specific APIs.
