# Guardrails

## Precedence
When sources disagree, the higher one wins:
1. The user's explicit instruction in this conversation.
2. The project's recorded decisions: `AGENTS.md`, project rule files (`.claude/rules/project-*.md`), ADRs in `docs/adr/`, and consistent existing code.
3. **The framework's official conventions and defaults** (e.g. NestJS `ValidationPipe` + class-validator DTOs and `HttpException` + exception filters; Laravel Form Requests; Rails strong params and `rescue_from`). Check the installed version's docs.
4. The generic best practices in `docs/` and the generic harness rules. They fill gaps the framework leaves open, and apply *through* the framework's mechanisms rather than beside them (e.g. "one app error type + a central handler" = the framework's exception base class + its global handler).

Never ask the user to choose between a framework default and a generic doc; use the framework default and mention it. Framework guidelines decide how to use the framework; the harness workflow decides process (who runs the full suite, when to ask the user, where findings and rules are recorded).

## Consistency first
- The codebase's existing pattern is the convention. Before creating or editing a file, read sibling files and match their structure, naming, and approach.
- `docs/` and these rules are defaults for when no pattern exists yet, not overrides. Don't introduce a second way to do the same job; inconsistency is worse than a suboptimal pattern.
- Deviate only to fix a correctness or security defect, and call the deviation out.
- Reuse existing components, helpers, and abstractions before writing new ones.

## Exemplar first
- Before creating a file (class, component, service, job, migration, test), find an existing file of the same kind to copy: closest neighbor first (same feature folder beats same layer), prefer recently touched (`git log -1 --format=%as -- <path>`), and check it's the common pattern ("6 of 8 services do this").
- Cite it in your summary as `path:line`. "Following existing patterns" without a citation doesn't count.
- A real file in the repo beats docs, skill templates, and reviewer snippets.
- No exemplar exists → say **NO EXEMPLAR** and ask before introducing a new pattern. Contested pattern (two styles in use) → ask; don't pick silently.
- Mechanical edits (renames, typos, lint fixes) don't need an exemplar.

## Ask first
- Adding, removing, or upgrading dependencies.
- Creating new top-level/base directories or changing the project structure.
- Deleting or rewriting existing tests.
- Creating documentation files (README, guides) the user didn't ask for. Exceptions: the `CONTEXT.md` glossary may be created or updated while modeling the domain; ADRs in `docs/adr/` may be *offered* (written only after the user agrees); feature-workflow artifacts under `docs/features/` are expected outputs of those skills.

## Verify, don't assume
- Check the installed version of a library/framework (lockfile or manifest) before relying on its API; use version-matched docs: the framework's own docs tool first when the project has one (e.g. Laravel Boost's `search-docs`), then Context7 or `doc-explorer`.
- Prefer the project's own scripts/commands (package scripts, Makefile, framework CLI generators) over hand-rolled equivalents.
- Prove behavior with tests, not throwaway verification scripts.

## Scope
- Make the smallest coherent change that solves the task; no drive-by refactors or speculative abstractions.
- Use the framework's own mechanism for everything it handles (e.g. its validation for every input: body, params, query). If a solution needs private APIs or framework internals, stop and look for a simpler seam. A story note or earlier approval doesn't exempt a design from this.
- Build only what the current task needs: no hooks for later work, no unused exports, no hardening for paths that can't be reached. Prefer deleting or reusing code over adding it.
- Extract an abstraction only for a clear domain boundary, meaningful duplication, or independent testability.
- Before finishing, re-read the diff against the rules that apply to the touched files.
