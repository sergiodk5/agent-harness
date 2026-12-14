---
name: infer-conventions
description: Sweep the codebase for its deliberate conventions and record them as path-scoped rules in .claude/rules/.
argument-hint: "[area or path to focus on] [yolo]"
disable-model-invocation: true
---

# Infer conventions

Focus: $ARGUMENTS (blank or unexpanded placeholder = take it from the user's message, else whole codebase; `yolo` = record approved-by-default without asking, except conflicts)

Learn how this codebase is written, then record what you learn as short, path-scoped rules the next agent will follow. You are documenting reality, not improving it.

## Ground rules

- **Majority style is the convention.** Never judge it or propose a "better" pattern.
- **Record decisions, not defaults.** A rule is worth writing only if, without it, the next agent would plausibly write the code differently. Skip framework defaults and anything an agent writes unprompted.
- **Tooling owns what tooling enforces.** Skip whatever the configured linter, formatter, or codemod already rewrites. But DO record a deliberate form those tools would fight (a legacy style the codebase intentionally keeps).
- **Architecture is the gold.** Record the structural patterns (actions, services, repositories vs direct ORM, DTOs, events, module folders) and deliberate absences ("no repository layer; controllers query the ORM directly").
- **Evidence or silence.** A pattern needs ≥3 consistent examples and no rival above ~20% of sites.
- **Never duplicate.** Read existing `.claude/rules/*.md`, `AGENTS.md`, and `docs/` first; covered dimensions are done.
- **The rule states the convention only.** 1–2 imperative lines. No counts, ratios, or file lists in the rule; evidence is for the confirm step.

## Workflow

```
Progress:
- [ ] 0. Orient
- [ ] 1. Sweep the checklist
- [ ] 2. Open-ended pass
- [ ] 3. Confirm with the user
- [ ] 4. Record rules
- [ ] 5. Summarize
```

**0. Orient.** Read the manifests (installed packages decide which checklist groups apply), linter/formatter/codemod configs, existing rules, and map the source tree. List every directory beyond the framework's default skeleton; each is a structural choice to explain in step 2.
Done when: applicable checklist groups, already-covered dimensions, and the non-default directory map are known.

**1. Sweep.** Work each applicable dimension in [reference/checklist.md](reference/checklist.md). Grep to find candidates, then read a few matched files; never decide on raw counts. Give each dimension exactly one verdict:
- **Pattern**: clears the evidence bar and reflects a real choice → candidate (cite 2–3 files)
- **Conflict**: both styles in meaningful numbers → report the split; never pick a winner. Record only if the user names a stable boundary (path or context) that explains both
- **Default**: consistent but what any agent writes anyway → skip
- **No signal**: too few examples → skip
- **Tooling-owned / already recorded** → skip

If you can spawn subagents, run step 0 yourself, then give each checklist group to its own subagent returning `{dimension, verdict, evidence, glob, title, rule}`; aggregate and dedupe.

**2. Open-ended pass.** Explain every non-default directory from step 0 (how it's used, how it's invoked). Then look for house patterns: base classes most code extends, pervasive mixins/traits, tenancy or auth scoping woven through queries, naming schemes, custom helpers. Cap non-structural findings at ~5.

**3. Confirm.** Present all candidates in one batch: dimension, verdict, evidence (counts + files), and the exact proposed glob, title, and rule text. Conflicts are phrased as questions. Default: record only what the user approves. In `yolo` mode record all patterns; still ask about conflicts.

**4. Record.** If the framework's tooling has its own project-rules mechanism (e.g. Laravel Boost's `record-rule` into `.ai/rules`), record through it instead of the files below. Otherwise write each approved rule into a **project-owned** file `.claude/rules/project-<area>.md` (e.g. `project-backend.md`, `project-models.md`, `project-tests.md`). Never edit harness-managed rule files (listed in `.agents/harness-manifest.json`, e.g. `testing.md`, `database.md`): harness updates would then conflict. Group rules by the paths they apply to; one file per distinct `paths:` set:

```markdown
---
paths:
  - "app/Models/**"
---

# Models

- Accessors use the legacy `getXAttribute()` style, not the `Attribute` class. Match it.
```

Use the most specific glob that covers the evidence (`src/orders/**`, not `src/**`). A convention spanning two areas goes in both files. Append to an existing `project-*.md` file with the same `paths:` instead of creating a duplicate. Rules that are truly global go in a file with no `paths:` frontmatter.

Record this: `- Validate requests with dedicated request classes, never inline in controllers.`
Not this: `- Validation uses request classes (23 of 25 controllers, e.g. OrderController).`

**5. Summarize.** List the rule files written and their rules, deferred conflicts, and notable no-signal areas. Remind the user to commit `.claude/rules/` so the team and agents share them.

## Edge cases
- **Tiny or new codebase**: most dimensions are no-signal. Say "not enough code to infer conventions yet" and record nothing.
- **Large codebase**: sample representative files per dimension; don't read everything.
- **Re-runs** are incremental: already-recorded dimensions are skipped.

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
