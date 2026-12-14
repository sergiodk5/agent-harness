# Notices

agent-harness is Copyright (c) 2026 Asterios Patsikas and licensed under the MIT License (text at the end), except where this file says otherwise. It includes material adapted from the work below.

This file is installed with the harness; keep it with the files it covers. It says nothing about the license of your own project.

## Node.js Best Practices (CC BY-SA 4.0)

The files listed here are adapted from [Node.js Best Practices](https://github.com/goldbergyoni/nodebestpractices) by Yoni Goldberg and contributors, at commit `dc3d60c`, licensed under the [Creative Commons Attribution-ShareAlike 4.0 International License](https://creativecommons.org/licenses/by-sa/4.0/) (CC BY-SA 4.0).

**These files are licensed under CC BY-SA 4.0, not under the license of the rest of agent-harness.** If you share them, changed or not, keep this credit and say what you changed. Share adapted versions under CC BY-SA 4.0 or a compatible license. They come without warranties, as described in that license.

- `docs/node/`: every file
- `docs/`: `architecture.md`, `code-style.md`, `docker.md`, `error-handling.md`, `performance.md`, `production.md`, `security.md`, `testing.md`
- `.claude/rules/`: `architecture.md`, `code-style.md`, `docker.md`, `error-handling.md`, `security.md`

Changes: the text was condensed and reworded, general practices were separated from Node.js-specific ones, outdated advice was updated, and new material was added. The original authors don't endorse these changes.

## MIT-licensed sources

Parts of the files below are adapted from these projects. Each project's copyright notice is listed with it, and the license text that applies to all four is at the end.

### Skills by Matt Pocock
Copyright (c) 2026 Matt Pocock. Source: https://github.com/mattpocock/skills

- `.agents/skills/fix-bug/`: the feedback-loop method, `reference/feedback-loops.md`, and `scripts/hitl-loop.template.sh` (unchanged copy)
- `.agents/skills/design-module/`: the vocabulary, the principles, `reference/deepening.md`, and `reference/design-it-twice.md`
- `.agents/skills/model-domain/`: the method, `reference/adr-format.md`, and `reference/context-format.md`
- `.agents/skills/grill-plan/SKILL.md`: the design tree and frontier method
- `.agents/skills/review-code/`: `reference/smells.md` and the separate check against the spec
- `.agents/skills/improve-architecture/SKILL.md`: the hot-spot survey and the candidate ratings
- `.agents/skills/create-skill/reference/authoring-guide.md`: parts of "Writing for agents" and the rules for calling other skills

### Laravel Boost
Copyright (c) Taylor Otwell. Source: https://github.com/laravel/boost

- `.agents/skills/infer-conventions/`: the method and `reference/checklist.md`, made framework-neutral
- `.claude/rules/guardrails.md`: "Consistency first"
- `.claude/rules/testing.md`, `docs/testing.md`, and `docs/architecture.md`: parts

### Ralph
Copyright (c) 2026 snarktank. Source: https://github.com/snarktank/ralph

- `.agents/skills/write-spec/reference/spec-template.md`: the sections and story rules
- `.agents/skills/break-down/reference/story-schema.md`: the idea of one machine-readable record per story

### Superpowers
Copyright (c) 2025 Jesse Vincent. Source: https://github.com/obra/superpowers

- `.agents/skills/fix-bug/SKILL.md`: the three-fix limit and the red-flags table

### MIT License text

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
