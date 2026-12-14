---
name: create-skill
description: Generates new agent skills for Claude Code and Codex (SKILL.md plus optional reference files, templates, and scripts) following official authoring best practices, then validates them. Use when the user asks to create, scaffold, generate, or write a new skill or slash command, or to convert a .claude/commands file into a skill.
argument-hint: <what the skill should do>
allowed-tools: Bash(bash .agents/skills/create-skill/scripts/validate_skill.sh *) Bash(.agents/sync-skill-links.sh*)
---

# Create skill

Request: $ARGUMENTS (if blank or an unexpanded placeholder, use the user's message)

## Existing skills

List them first: `ls .agents/skills .claude/skills ~/.claude/skills 2>/dev/null`.

## Workflow

Work through these steps, ticking each one off:

```
Skill Progress:
- [ ] 1. Clarify purpose and triggers
- [ ] 2. Choose name, location, invocation mode
- [ ] 3. Plan file layout
- [ ] 4. Write SKILL.md from template
- [ ] 5. Write supporting files (if any)
- [ ] 6. Write trigger evals
- [ ] 7. Validate and fix until clean
- [ ] 8. Report and suggest a test prompt
```

**1. Clarify purpose.** Pin down: what task it performs, what phrases or situations should trigger it, which project knowledge the agent would otherwise lack, what inputs it takes, and what "done" looks like. One job per skill: when two requests would follow different steps, make two skills, and add a short one that routes between them only if users need it. First check that a skill is needed at all (see "Do you need a skill?" in the authoring guide); if it isn't, say so and stop. If the request is empty or ambiguous on any of these, ask the user before writing files. Ask at most once; otherwise pick sensible defaults and state them.

**2. Choose name, location, invocation mode.**
- Name: **verb-noun, imperative** (`create-skill`, `create-pr`, `review-code`, `fix-issue`); for pure knowledge skills a noun phrase is fine (`api-conventions`). Lowercase letters, digits, hyphens; ≤64 chars; no `claude`/`anthropic`; no vague names (`helper`, `utils`). Directory name = name = `/command`. Must not collide with an existing skill.
- Location:
  - **Shared (default):** `.agents/skills/<name>/`, read by Codex and other agents, then run `.agents/sync-skill-links.sh` to symlink it into `.claude/skills/` for Claude Code.
  - **Claude-only:** a real directory in `.claude/skills/<name>/`, only when the skill depends on Claude Code features (`context: fork`, `agent`, `hooks`, `` !`cmd` `` injection) with no fallback.
  - **Personal:** `~/.claude/skills/<name>/`, only if the user asks.
- Invocation:
  - **Model-invoked** (default): the agent can fire it on its own and other skills can call it. Test: *could the agent usefully reach for this autonomously?* Description is model-facing, with trigger phrases ("Use when…").
  - **User-invoked**: only a human typing `/name` can run it, and no other skill can. Use for side effects (deploy, commit, send) and expensive sweeps. Set `disable-model-invocation: true` **and** `policy.allow_implicit_invocation: false` in `agents/openai.yaml` (Codex ignores the frontmatter key). Description is human-facing: one line, no trigger list.
  - Background knowledge the user never types → `user-invocable: false`.
  - Every skill gets `agents/openai.yaml` for Codex's skill picker:
    ```yaml
    interface:
      display_name: "Fix Bug"
      short_description: "Root cause first, then a proven regression test"
    # user-invoked only:
    policy:
      allow_implicit_invocation: false
    ```

**3. Plan file layout.** Keep SKILL.md the lean entry point. Move content out when it is long, optional, or domain-specific:
- `reference/<topic>.md`: detailed docs, loaded on demand
- `templates/`: output skeletons
- `scripts/`: deterministic or fragile operations (executed, not read)
- `examples.md`: input/output pairs when style matters

Every supporting file MUST be linked directly from SKILL.md (one level deep).

**4. Write SKILL.md.** Start from the template matching the skill type:
- Knowledge/conventions Claude applies → [templates/reference-skill.md](templates/reference-skill.md)
- User-triggered action with steps → [templates/task-skill.md](templates/task-skill.md)
- Isolated research/analysis in a subagent → [templates/forked-skill.md](templates/forked-skill.md)
- Needs live state (git, env) up front → [templates/dynamic-context-skill.md](templates/dynamic-context-skill.md) (Claude-only; for shared skills, make the commands explicit steps instead)

Shared skills must work in every agent: see "Cross-agent skills" in the authoring guide.

Converting a command: move `.claude/commands/<name>.md` to `.agents/skills/<name>/SKILL.md` (then sync links), keep its frontmatter, add `name` and a what+when `description`, then delete the old command (a skill with the same name wins anyway).

For frontmatter fields, argument/path substitutions, and shell-command injection, see [reference/frontmatter.md](reference/frontmatter.md). Apply the writing rules in [reference/authoring-guide.md](reference/authoring-guide.md), especially:
- Description: third person, states what it does AND when to use it, includes trigger keywords.
- Only include what Claude doesn't already know. No explanations of common concepts.
- Match freedom to fragility: exact commands for fragile steps, heuristics for judgment calls.

If the skill depends on an MCP server or CLI tool, name it in the description ("Requires GitHub MCP…") and add a **Prerequisites** block at the top with a fallback when it's missing. Prefer CLI/repo commands (`gh`, package scripts) over MCPs when both work. To use another skill, write an explicit instruction: `call the Skill tool with "fix-bug"` (one skill per call; two skills = two calls). A bare `/name` in prose or a link into another skill's folder often doesn't fire. A user-invoked skill can't be called this way: write "tell the user to run `/name`". Delegate instead of duplicating steps.

**5. Write supporting files.** Scripts handle their own errors, use forward-slash paths, and justify any constants. Say explicitly whether Claude should *run* or *read* each script. Reference files over 100 lines start with a table of contents. End SKILL.md with the standard footer:
```markdown
## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
```

**6. Write trigger evals.** Create `evals/trigger-eval.json` (outside `references/`, so it never loads into context):
```json
[{"query": "terse or casual phrasing", "should_trigger": true},
 {"query": "a near miss: sibling skill's job, or a forbidden action", "should_trigger": false}]
```
Aim for ~6–8 positives (terse, verbose, goal-only phrasings) and ~5–6 **near-miss** negatives (a sibling skill's job, the same domain with a different or destructive action, "explain X" questions). Obvious unrelated negatives teach nothing. Use these to tune the description (e.g. with skill-creator's description optimizer).

**7. Validate.** Run:

```bash
bash .agents/skills/create-skill/scripts/validate_skill.sh <path-to-new-skill-dir>
.agents/sync-skill-links.sh --check   # shared skills: links in sync
```

Fix every `ERROR`, address `WARN`s unless there is a stated reason, and rerun. Only proceed when it exits 0.

**8. Report.** Show the file tree created, the invocation command (`/<name>`), and 2–3 example prompts the user can use to test that it triggers and behaves correctly. Remind them that testing with real tasks and iterating is how skills get good.

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
