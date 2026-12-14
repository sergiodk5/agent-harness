# Best practices

Language-agnostic engineering practices. Stack-specific details live in subfolders (`node/`, `rails/`).

**Workflow guides** (step by step):
- [feature-workflow.md](feature-workflow.md): idea → spec → stories → reviewed commits (`/implement-feature`)
- [fix-issue-workflow.md](fix-issue-workflow.md): bug → root cause → regression-tested fix (`/fix-issue`)
- [improve-architecture-workflow.md](improve-architecture-workflow.md): friction survey → design → refactor stories (`/improve-architecture`)
- [adopt-harness-workflow.md](adopt-harness-workflow.md): install or update agent-harness in another repo (`/adopt-harness`)

**Consistency first:** these are defaults for when the codebase has no established pattern yet. An existing, consistent project convention wins, and so does the framework's official way of doing something: NestJS, Laravel, Rails, and the like settle many of these choices already (see *Precedence* in `.claude/rules/guardrails.md`). Apply these docs through the framework's mechanisms, not beside them.

| Topic | General | Node.js | Rails |
|---|---|---|---|
| Architecture | [architecture.md](architecture.md) | [node/architecture.md](node/architecture.md) | [rails/architecture.md](rails/architecture.md) |
| Code style | [code-style.md](code-style.md) | [node/code-style.md](node/code-style.md) | [rails/code-style.md](rails/code-style.md) |
| Error handling | [error-handling.md](error-handling.md) | [node/error-handling.md](node/error-handling.md) | [rails/error-handling.md](rails/error-handling.md) |
| Security | [security.md](security.md) | [node/security.md](node/security.md) | [rails/security.md](rails/security.md) |
| Testing | [testing.md](testing.md) | [node/testing.md](node/testing.md) | [rails/testing.md](rails/testing.md) |
| Database & migrations | [database.md](database.md) |  | [rails/database.md](rails/database.md) |
| Jobs, queues, scheduling | [jobs-and-scheduling.md](jobs-and-scheduling.md) |  | [rails/jobs-and-scheduling.md](rails/jobs-and-scheduling.md) |
| Caching | [caching.md](caching.md) |  |  |
| Outbound HTTP clients | [http-clients.md](http-clients.md) |  | [rails/http-clients.md](rails/http-clients.md) |
| Frontend | [frontend.md](frontend.md) |  |  |
| Production | [production.md](production.md) | [node/production.md](node/production.md) |  |
| Performance | [performance.md](performance.md) | [node/performance.md](node/performance.md) | [rails/performance.md](rails/performance.md) |
| Docker | [docker.md](docker.md) | [node/docker.md](node/docker.md) |  |
| CI & quality gates | [ci.md](ci.md) |  |  |

## Credit and license
`docs/node/` and eight general topics (architecture, code style, Docker, error handling, performance, production, security, testing) are adapted from [Node.js Best Practices](https://github.com/goldbergyoni/nodebestpractices) by Yoni Goldberg and contributors. They are licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), not under the license of the rest of agent-harness. Details and the list of changes: `.agents/THIRD_PARTY_NOTICES.md`.
