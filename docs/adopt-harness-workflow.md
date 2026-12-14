# Adopt-harness workflow: how to use it

Install agent-harness (skills, agents, rules, hooks, docs, settings) into another repository, or update an existing install, without overwriting that project's own files.

## Before you start
- Open Claude Code **in the agent-harness repo** (the source).
- The target repo has a clean working tree.
- `jq` and `python3` are installed.

## Steps

**1. Run `/adopt-harness <path to target repo>`**
Expect: a preflight check (git repo, clean tree, tools), then a new branch in the target: `chore/adopt-agent-harness`. Add `--update` to refresh an existing install, or `--stack node|rails|none` to override stack detection.

**2. Review the plan**
Expect a dry run: the detected stack, how many files are new or unchanged, and every line that needs attention:
- **CONFLICT**: the target already has a different version of a file. It is left untouched.
- **STAGED**: the target has its own `AGENTS.md`/`CLAUDE.md`; the harness version is written next to it as `*.harness.md`.
- **MERGED / APPENDED**: `.claude/settings.json` and `.gitignore` get the harness entries added; nothing of yours is removed.
Approve to continue.

**3. Let it install**
Expect: files copied, then skills linked for Claude Code (`.claude/skills/`).

**4. Resolve what it couldn't merge**
Expect it to walk you through each case:
- `AGENTS.md`: your content stays; missing harness sections are added. Framework-generated blocks (e.g. Laravel Boost) are kept intact.
- `CLAUDE.md`: ends up starting with `@AGENTS.md`, so both Claude Code and Codex read the same instructions.
- Conflicts in `docs/` or `.claude/rules/`: your version wins; you're asked whether to adopt anything from the harness version.

**5. Confirm the project details**
Expect `AGENTS.md` filled in from what's really in the repo: project summary, stack, and commands (install, dev, test, lint, typecheck) taken from its scripts, Makefile, or framework CLI, with cheap ones actually run to verify. Anything it couldn't find is marked TODO. Correct anything wrong.

**6. Verify and commit**
Expect: `.agents/tests/run_all.sh` run inside the target, printing "All checks passed", then an offer to commit `chore: adopt agent-harness`. It never pushes.

**7. Next, in the target repo**
- Run `/infer-conventions` to record that project's own conventions as rules.
- Follow `docs/feature-workflow.md` to build the first feature.

**8. Finally, confirm**
- In the target: `.agents/`, `.claude/agents/`, `.claude/hooks/`, `.claude/rules/`, `docs/` exist, and `.claude/skills/` holds symlinks.
- No `*.harness.md` files are left over.
- `AGENTS.md` has real commands (no TODOs you can fill).
- `git -C <target> log --oneline -1` shows the adopt commit on its branch.

## Updating later
When agent-harness improves, run `/adopt-harness <path> --update`, or the script directly (`python3 <harness>/.agents/skills/adopt-harness/scripts/install.py <path> --update`, then `.agents/sync-skill-links.sh` in the target). It refreshes harness-owned files (skills, agents, hooks, and the `docs/*-workflow.md` guides), **and** any rule or doc you haven't edited since it was installed. Files you did edit are never overwritten; they show as `CONFLICT` (or `KEPT` for an adopted `AGENTS.md`/`CLAUDE.md`) so you can compare them with the harness versions. Without `--update`, untouched files with a newer harness version show as `OUTDATED`.

How it knows: `.agents/harness-manifest.json` in your repo records a checksum of every file the harness wrote; commit it. For installs made before the manifest existed, a file counts as untouched when it matches any past harness version in git history.
