# Skill authoring guide

Built on Anthropic's [skill best practices](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices) and [Claude Code skills](https://code.claude.com/docs/en/skills) guides; check them for current behavior. What follows adds this project's own rules.

## Contents
- Do you need a skill?
- Naming
- Conciseness
- Descriptions
- Degrees of freedom
- Progressive disclosure
- Workflows and feedback loops
- Content rules
- Scope and composition
- Dependencies (MCP, CLI, other skills)
- Scripts
- Anti-patterns
- Cross-agent skills
- Writing for agents
- Evals
- Final checklist

## Do you need a skill?
- Try the task without one. Write a skill only for what went wrong.
- Good reasons: the project does something its own way, two tools could do the job and only one is right here, or you keep typing the same correction.
- Before writing, answer three questions, and make sure the skill answers them too:
  1. How will the agent know it has finished?
  2. What may it change, and what needs a question first?
  3. Which facts can't it look up?
- Say what result you want and let the agent choose the steps. When the steps can't vary, put them in a script under `scripts/`.

## Naming
- Verb-noun, imperative: `create-skill`, `create-pr`, `review-code`, `fix-issue`, `deploy-app`.
- Knowledge/convention skills may use a noun phrase: `api-conventions`, `testing-rules`.
- Directory name = `name` = slash command. Keep one pattern across the collection.

## Conciseness
Claude is already capable; add only what it lacks (project facts, conventions, exact commands, gotchas). Cut explanations of common concepts. Every SKILL.md line stays in context after invocation. Write standing instructions ("Run X"), not narration.

## Descriptions
- Third person: "Generates commit messages…", never "I can…" / "You can…".
- What + when: "…Use when the user asks for X, mentions Y, or works with .Z files."
- Front-load the key use case and concrete trigger terms. The agent picks a skill by its description alone, so say *when* before *how*, and name the thing acted on ("fix a failing migration", not "fix").
- For skills that wrap a tool or MCP server, the description can claim the tool: "Use before calling X".

Bad: `Changelog helper`. Good: `Drafts the changelog entry for a release from the commits since the last tag. Use when the user prepares a release, bumps a version, or asks what changed.`

## Degrees of freedom
| Task shape | Freedom | Form |
|---|---|---|
| Many valid approaches, judgment needed | High | Bullet heuristics |
| Preferred pattern, variation OK | Medium | Pseudocode / parameterized template |
| Fragile, order matters, must be consistent | Low | Exact command: "Run exactly…; do not add flags" |

Give one default, with an escape hatch, rather than a menu of options.

## Progressive disclosure
- SKILL.md body < 500 lines; it is a table of contents plus the core path.
- Split by domain (`reference/refunds.md`, `reference/shipping.md`) so only relevant files load.
- Links stay **one level deep** from SKILL.md; nested references get partially read.
- Reference files > 100 lines start with a Contents list.
- A filename says what's inside: `retry-limits.md`, not `notes.md`.

## Workflows and feedback loops
- Multi-step tasks: numbered steps plus a copyable checklist.
- Quality-critical tasks: validate → fix → repeat; "only proceed when validation passes".
- Batch or destructive work: write the intended changes to a file, have a script check it, and only then apply them.
- Decision points: "Creating? → A. Editing? → B."
- End each step with a checkable **"Done when:"** criterion; don't advance until it holds.
- Final step of any code-changing skill: re-read the diff against every rule/reference the skill mapped.
- Knowledge skills with many topics: a **rule index table** (concern → `rules/<topic>.md`) and "read only the mapped files".
- Skills that apply standards open with **consistency first**: the codebase's established pattern beats the skill's defaults.
- Parallelizable sweeps: "if you can spawn subagents, give each group to one and aggregate; otherwise run sequentially with the same bar".

## Content rules
- No time-sensitive statements; put deprecated info in an "Old patterns" section.
- One term per concept throughout.
- Concrete examples (input → output) when style or format matters.
- Templates: say whether to follow them "exactly" or treat them as "sensible default".
- Forward slashes only in paths.
- MCP tools: fully qualified `Server:tool_name`.

## Scope and composition
- One primary workflow per skill. Diverging triggers or steps → split.
- Prefer small skills that compose; a parent (orchestrator) skill says *when* to use each child and links `../<child>/SKILL.md` without pasting their content.
- Keep steps in one skill when nobody would ever run them separately.

## Dependencies (MCP, CLI, other skills)
- Reach for a command-line tool first: it works in every harness and costs no context until it runs.
- Never rely on an MCP server silently, since each user has a different set. Name it in the description, and list it under **Prerequisites** with what to do without it.
- Call other skills with an explicit instruction: `call the Skill tool with "<name>"`, one skill per call. This names a Claude Code tool on purpose (it raises the hit rate); where a harness has no Skill tool, the agent opens `.agents/skills/<name>/SKILL.md` and follows it, as stated in AGENTS.md. Not a bare `/name` in prose, not a link into another skill's files. A user-invoked skill can't be called; write "tell the user to run `/<name>`". Shared reference lives in the skill that owns it; others reach it by calling that skill.

## Scripts
- Solve, don't defer: handle errors with helpful messages.
- No magic numbers; comment why each constant has its value.
- State whether to **run** or **read** the script.
- List dependencies; don't assume they're installed.
- Reference them by repo-relative path (`.agents/skills/<name>/scripts/x.sh`) in shared skills; `${CLAUDE_SKILL_DIR}` only in Claude-only skills.

## Anti-patterns
- Explaining what the model already knows.
- Offering a menu where one default would do; name the default and when to leave it.
- Names that don't say what the skill does (`helper`, `tools`).
- References that point to more references.
- Commands for tools the reader may not have, with no way forward.
- Several jobs behind one name.

## Cross-agent skills
Shared skills live in `.agents/skills/` and are symlinked into `.claude/skills/`; Codex and other agents read them without Claude Code's preprocessing.
- `$ARGUMENTS`/`$0` are only substituted by Claude Code. Add a fallback: "(if blank or unexpanded, use the user's message)".
- `${CLAUDE_SKILL_DIR}` and `${CLAUDE_PROJECT_DIR}` are Claude-only. Reference bundled files by repo-relative path (`.agents/skills/<name>/scripts/x.sh`) or relative to SKILL.md.
- `` !`cmd` `` injection doesn't run elsewhere; write the command as an explicit step instead.
- Claude-only frontmatter (`allowed-tools`, `argument-hint`, `disable-model-invocation`, …) is ignored by other agents, so it's safe to keep. Don't *depend* on `context: fork`, `agent`, or `hooks` in a shared skill.
- Name tools generically ("search the codebase", "run the tests"), not by one harness's tool names, unless guarded with a fallback.
- Edit the canonical copy in `.agents/skills/`, never through the symlink path in a way that replaces the link.

## Writing for agents
- **Pointers decide reach.** A skill description or an `AGENTS.md` line naming a doc is a *context pointer*: its wording, not its target, decides when the agent reads the material. A must-have target behind a vague pointer is a reliability bug: sharpen the wording before inlining the material.
- **One trigger per branch.** List each genuinely distinct case that should fire the pointer once; synonyms for the same case waste always-loaded tokens.
- **Steps vs reference.** Keep ordered steps in the main file; push reference that only some branches need behind a pointer. Keep a concept's definition, rules, and caveats together under one heading.
- **Completion criteria need clarity and demand.** "Done when every modified model is accounted for" beats "produce a change list". If the agent rushes a step, sharpen its bound first; hiding later steps only works across a real context boundary (a subagent or handoff).
- **Leading words.** Replace a repeated triad with one pretrained word the agent thinks with ("fast, deterministic, low-overhead" → *tight*; "a loop you trust" → *red*).
- **Prompt the positive.** Prohibitions pull the forbidden behavior into context. State the target behavior; keep a "don't" only as a hard guardrail, paired with what to do instead.
- **Hunt no-ops.** A sentence the model already obeys by default costs tokens and says nothing: delete the whole sentence. A word too weak to beat the default ("be thorough") needs a stronger word, not more words.
- **The environment is the source of truth.** Restating `package.json` scripts, config, or `--help` output is a cache that goes stale. Write down only what the agent can't find by looking: unwritten conventions, reasons, gotchas.
- **Hard vs soft dependencies.** Add an explicit setup pointer only when the skill can't work without something. For optional context ("the project glossary, if present"), use soft prose so the skill still works without it.

## Evals
- `evals/trigger-eval.json` holds an array of `{"query": string, "should_trigger": boolean}`. It lives outside `references/` so it never loads into context.
- ~6–8 positives: terse ("amalgam DLQ"), casual, verbose, goal-only.
- ~5–6 **near-miss** negatives: a sibling skill's job, the same domain with a different or destructive action ("redrive it now"), "explain how X works". Unrelated negatives teach nothing.
- Test in a fresh session: does it trigger from the description alone? Fix the description before the body. Ask the agent "what was missing from these instructions?"
- Dated worked examples (real tickets, paths) must say so, and tell the agent to re-verify them.

## Final checklist
- [ ] Name is verb-noun (or noun phrase for knowledge skills) and matches the directory
- [ ] One job; prerequisites stated with fallbacks
- [ ] Shared skill: no unguarded Claude-only syntax; links synced
- [ ] Description is specific, third person, has what + when + keywords
- [ ] Body < 500 lines; details split into linked files
- [ ] References one level deep; long files have a Contents list
- [ ] Consistent terminology; concrete examples
- [ ] Clear steps; validation loop for critical operations
- [ ] Scripts handle errors; constants justified; forward-slash paths
- [ ] Goal, constraints, and non-derivable context are explicit
- [ ] `evals/trigger-eval.json` with near-miss negatives
- [ ] Ends with the "Improving this skill" footer
- [ ] Tested with ≥3 realistic prompts (and across the models it will run on)
