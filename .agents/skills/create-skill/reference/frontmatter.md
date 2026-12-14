# SKILL.md frontmatter and substitutions

## Contents
- Rules
- Fields
- String substitutions
- Dynamic context injection
- Common combinations
- Portability

## Rules
- `---` MUST be line 1, or no frontmatter is parsed.
- `description` + `when_to_use` combined ≤ 1,536 chars in Claude Code; the Agent Skills spec caps `description` at 1,024. Stay ≤ 1,024.
- `name`: ≤ 64 chars, `[a-z0-9-]`, no `claude`/`anthropic`, no XML tags. The **directory name** is the slash command.
- Booleans accept `true/false/yes/no/on/off/1/0`.
- An unquoted value containing ` #` is cut off at the `#` (YAML comment). Use `description: >-` for text with `#`, `: `, or quotes.
- `$0`–`$9` are substituted **everywhere** in SKILL.md, including code blocks: `awk '{print $1}'` silently breaks. Use `awk -v`, named variables, or escape as `\$1`.
- Uploading to claude.ai: angle-bracket placeholders can be refused as tags, so write `PLACEHOLDER` rather than `<placeholder>`.

## Fields

| Field | Purpose |
|---|---|
| `name` | Display name (defaults to directory name) |
| `description` | What it does + when to use. Drives auto-invocation |
| `when_to_use` | Extra trigger context appended to description |
| `argument-hint` | Autocomplete hint, e.g. `<issue-number>` |
| `arguments` | Named positionals: `[component, from, to]` → `$component`, `$from`, `$to` |
| `disable-model-invocation` | `true` = user-only; description hidden from Claude |
| `user-invocable` | `false` = Claude-only; hidden from `/` menu |
| `allowed-tools` | Pre-approved tools for this turn: `Read Grep Bash(git add *)` |
| `disallowed-tools` | Tools removed while skill is active |
| `model` | Model override (`haiku`, `sonnet`, `opus`, `inherit`) |
| `effort` | `low` · `medium` · `high` · `xhigh` · `max` |
| `context` | `fork` = run in an isolated subagent (no conversation history) |
| `agent` | Subagent for `fork`: `Explore`, `Plan`, `general-purpose`, or a custom agent |
| `background` | With `fork`: `false` waits for the result in the current turn |
| `paths` | Globs; auto-load only when matching files are in play |
| `hooks` | Hooks active after invocation (same format as agent hooks) |
| `shell` | `bash` (default) or `powershell` for `!` commands |
| `metadata`, `license`, `compatibility` | Informational; ignored by Claude Code |

## String substitutions

| Token | Value |
|---|---|
| `$ARGUMENTS` | Full argument string |
| `$0`, `$1`, `$ARGUMENTS[N]` | Positional args (0-based; quote multi-word args) |
| `$name` | Named arg from `arguments` |
| `${CLAUDE_SKILL_DIR}` | This skill's directory: use for bundled scripts |
| `${CLAUDE_PROJECT_DIR}` | Project root |
| `${CLAUDE_SESSION_ID}` | Session id |
| `${CLAUDE_EFFORT}` | Current effort level |

- If no placeholder is used, Claude Code appends `ARGUMENTS: <input>` automatically.
- Escape a literal dollar before a placeholder with a backslash: `\$1.00`.

## Dynamic context injection

Inline: `` !`git status --short` `` (the `!` must start the line or follow whitespace).

Block:
````
```!
node --version
git log --oneline -5
```
````

- Runs before Claude sees the skill, in the session cwd; output replaces the placeholder.
- 2-minute timeout. **Non-zero exit aborts the whole skill**; append `|| true` when failure is acceptable (exit 1 from `grep`/`find`/`diff` is tolerated).
- Permission deny rules apply.

## Common combinations

| Intent | Frontmatter |
|---|---|
| User-only action with side effects | `disable-model-invocation: true` + `argument-hint` |
| Background knowledge, never typed by the user | `user-invocable: false` |
| User-invoked in both harnesses | `disable-model-invocation: true` + `agents/openai.yaml` `policy.allow_implicit_invocation: false` |
| Only relevant to some files | `paths: "src/api/**"` |
| Read-only research in a subagent | `context: fork` + `agent: Explore` |
| Frictionless helper script | `allowed-tools: Bash(bash ${CLAUDE_SKILL_DIR}/scripts/x.sh *)` |
| Cheap, mechanical task | `model: haiku` + `effort: low` |

## Portability

Uploading to claude.ai / the Agent Skills API allows ONLY: `name`, `description`, `license`, `compatibility`, `metadata`, `allowed-tools`. Any other key is a hard error there.
