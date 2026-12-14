---
name: adopt-harness
description: Install or update agent-harness (skills, agents, rules, hooks, docs, settings) in another repository, then tailor AGENTS.md to that project and verify the setup.
argument-hint: "TARGET_PATH [--update] [--stack node|rails|none]"
disable-model-invocation: true
---

# Adopt harness

Target: $ARGUMENTS (if blank or an unexpanded placeholder, ask for the target repository path)

Installs agent-harness into TARGET without overwriting the project's own files, then adapts it. The mechanics live in `.agents/skills/adopt-harness/scripts/install.py` (run it; read its docstring for the file categories).

## 1. Preflight
- TARGET is the root of a git repository with a clean working tree. Otherwise ask how to proceed.
- Create a branch in TARGET: `git -C TARGET checkout -b chore/adopt-agent-harness`.
- `jq` and `python3` are installed (the hook and scripts need them).

## 2. Plan
```bash
python3 .agents/skills/adopt-harness/scripts/install.py TARGET --dry-run   # add --update to refresh an existing install
```
Show the plan: the detected stack(s), counts, every CONFLICT, OUTDATED, and STAGED line. OUTDATED files are untouched since install and will be refreshed by `--update`; CONFLICT files were edited locally. **Gate:** the user approves. A conflicting file is left alone; you'll merge it in step 4.

## 3. Install
Run the same command without `--dry-run`, then `cd TARGET && .agents/sync-skill-links.sh`.

## 4. Merge what the script couldn't
- **AGENTS.md staged** (`AGENTS.harness.md`): merge into the project's `AGENTS.md`, keeping the harness sections outside any framework-generated block (e.g. `<laravel-boost-guidelines>`) so regenerating it doesn't erase them. Keep all project content; add the harness sections that are missing (Commands, Standards, Feature workflow, Skills, Agents, Framework tooling). Keep any framework-generated block (e.g. `<laravel-boost-guidelines>`) intact, with harness content outside it. Delete `AGENTS.harness.md`.
- **CLAUDE.md staged**: make sure the project's `CLAUDE.md` starts with `@AGENTS.md`; move project-wide guidance from `CLAUDE.md` into `AGENTS.md` if the user agrees, so Codex sees it too. Delete `CLAUDE.harness.md`.
- **FRAMEWORK** lines: the framework's tooling owns a skill with that name (e.g. Laravel Boost, `boost.json`); theirs is used and the harness copy isn't installed. Mention it to the user.
- **CONFLICT in `docs/` or `.claude/rules/`** (edited locally since install): the project's version wins. Show the difference and ask whether to adopt any harness guidance into it.
- **CONFLICT in harness-owned files** (skills, agents, hooks) without `--update`: the target has local edits. Show the diff; offer to re-run with `--update` or keep the local version.

## 5. Tailor to the project
Fill in `AGENTS.md` from what's actually there (don't guess):
- **Project**: one paragraph from the README.
- **Stack**: from manifests (`package.json`, `composer.json`, `Gemfile`, `go.mod`, `pyproject.toml`).
- **Browser checks**: if the project has a UI, offer to install `playwright-cli` (`npm i -g @playwright/cli`); only with the user's yes.
- **Worktree setup**: the commands a fresh checkout needs to run tests in isolation (install dependencies; copy, don't symlink, PHP `vendor/`; a separate database and test database; a separate port); write them in `AGENTS.md` Commands.
- **Env for agents**: where commands get their dev values (e.g. `DATABASE_URL`). Ask the user whether the project's `.env` files hold only local development values (production secrets live on the server or in a secret manager). If yes, remove the `.env` deny rules from `.claude/settings.json` and document that agents read `.env`, created from `.env.example` (worktrees copy it too). If not, keep the deny rules and list the non-secret values agents pass inline (`DATABASE_URL=… <cmd>`).
- **Generators**: run the project CLI's help (`npx nest generate --help`, `php artisan list make`, `bin/rails generate --help`, …) and list what it generates under Generators in `AGENTS.md`: per-file generators (required) separately from scaffolds that emit a whole resource (optional). If it offers generators that `.claude/hooks/generators.json` doesn't cover, add them to the project's `.claude/generators.json` so the hook enforces them too.
- **Commands**: install, dev, test (all and single file), lint/format, typecheck, taken from package scripts, `composer.json` scripts, `Makefile`, `bin/`, or the framework CLI. Verify each by running the cheap ones (e.g. lint). Mark anything you couldn't find as TODO.

Show the filled-in sections and adjust them with the user.

## 6. Verify and hand off
1. Run `.agents/tests/run_all.sh` in TARGET; it must print "All checks passed".
2. Show `git -C TARGET status --short` and offer to commit (`chore: adopt agent-harness`), including `.agents/harness-manifest.json`: it records what the harness installed so future updates can tell untouched files from local edits. Never push.
3. Tell the user the next steps in that repo: run `/infer-conventions` to record the project's own conventions as rules, and see `docs/feature-workflow.md` to build the first feature.

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
