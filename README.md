# Agent Harness

**You approve the plan. Agents build it. Risk decides who reviews.**

Agent Harness is a reusable workflow for building software with AI coding agents. It takes a feature from idea to spec, small stories, and tested, reviewed commits. It stops for a person when a decision is expensive to get wrong.

It installs into an existing repository and is built for [Claude Code](https://code.claude.com). It includes guides for Node.js and Rails, works alongside Laravel Boost, and can be used without a stack-specific guide on other projects.

![The live dashboard during a run: a question waiting for the user, then a board with five stories, their risk levels, and each reviewer's verdict](docs/images/dashboard.png)

*The live dashboard, with sample data.*

## Why

AI agents can write code faster than people can review it. Reviewing every line doesn't scale, and reviewing nothing isn't safe.

Not every change carries the same risk. A copy change is easy to undo. A migration that drops a column is not. Agent Harness gives each story a risk level. The risk level and the files that changed decide which reviewers check the work and which models they run on.

## How it works

```mermaid
flowchart TD
    A[Idea] --> B[Interview and spec]
    B --> C{You approve the spec}
    C --> D[Small stories, each with a risk level]
    D --> E{You approve the stories}
    E --> F[Implementer: tests first, then code]
    F --> G[Independent test run and reviewer panel]
    G -->|Problems found, up to 2 fix rounds| F
    G -->|Passed| I[One commit per story]
    G -->|Still failing or critical| P[Stops and asks you]
    I --> J[Whole-branch review]
    J --> K{Approver}
    K -->|Approve| L[Local merge, after you confirm]
    K -->|Escalate| P
```

1. **Spec.** An interview settles the open decisions, one question at a time. You approve the result.
2. **Stories.** The spec becomes small, ordered stories with file scopes and acceptance criteria that can be checked. You approve those too.
3. **Build.** For each story, an implementer writes tests first, then the code.
4. **Review.** A separate agent runs the tests while the reviewers check the change in parallel. Problems go back for up to two fix rounds.
5. **Finish.** The whole branch is reviewed again. Then an approver re-runs the checks and decides whether to approve or to escalate to you.

## Risk decides the review

| Risk | Examples |
|---|---|
| **High** | Permissions, payments, personal data, data migrations, public API contracts |
| **Medium** | New endpoints, background jobs, UI with logic |
| **Low** | Copy, styling, config, docs |

Every story gets three reviewers: **spec**, **code**, and **tests**. Others join when the change calls for them:

| Reviewer | Joins for |
|---|---|
| Security | Authentication, permissions, user input, secrets, dependencies |
| Performance | Queries, loops over collections, background jobs, caching |
| Migration | Schema changes, backfills, bulk data changes |
| Product | Flows, copy, emails, error messages |
| UI | Views, components, styles, checked in a running app |

If the actual change turns out riskier than planned, reviewers are added. The three baseline reviewers are never dropped. The full rules are in the [review policy](.agents/skills/implement-story/reference/review-policy.md).

## Where people stay in control

A run stops and asks you when:

- two fix rounds weren't enough
- a reviewer finds a critical security or data-loss problem
- a story is ambiguous, or needs changes outside the agreed plan
- the next step is hard to undo or leaves your machine, such as a push or a deploy

With `--auto`, it doesn't pause after each story, and it merges locally once the approver agrees. You still approve the spec and the stories, and it still stops for the cases above.

Most of these rules are instructions that the agents follow. A hook enforces two of them: it blocks force-pushes to `main` or `master`, and recursive deletes of your root or home folder.

## Quick start

**You need:** macOS or Linux, Claude Code, `git`, `jq`, and `python3`.

1. Clone this repository and open Claude Code in it:

   ```bash
   git clone https://github.com/sergiodk5/agent-harness.git
   cd agent-harness
   claude
   ```

2. Install it into your project. The project must be a git repository with no uncommitted changes:

   ```text
   /adopt-harness ../my-project
   ```

   You see a dry run first. After you approve it, the files are installed on a new branch, `chore/adopt-agent-harness`. Your own files are never overwritten: settings and `.gitignore` get additions, and anything that conflicts is left for you to decide.

   It then fills in `AGENTS.md` with your project's commands, checks the setup, and offers to commit. Merge that branch before you build a feature.

3. Open Claude Code in your project and record its conventions:

   ```text
   /infer-conventions
   ```

4. Build something:

   ```text
   /implement-feature let users export their orders as CSV
   ```

To follow a run in the browser, run `python3 .agents/scripts/dashboard.py` in your project.

## Commands

| Command | What it does |
|---|---|
| `/implement-feature <idea>` | Takes an idea to reviewed, committed stories. Add `--auto` to skip the pause after each story, or `--auto --parallel` to also run up to three independent stories at once. |
| `/fix-issue <issue or description>` | Finds the root cause, then fixes it with a regression test |
| `/improve-architecture [area]` | Finds code that resists change and plans a refactor |
| `/infer-conventions` | Records your project's conventions as rules |
| `/adopt-harness <path>` | Installs the harness in another repository. Add `--update` to refresh it. |

Step-by-step guides: [features](docs/feature-workflow.md), [bug fixes](docs/fix-issue-workflow.md), [architecture](docs/improve-architecture-workflow.md), [installing and updating](docs/adopt-harness-workflow.md).

## What's inside

- **18 skills** for planning, building, fixing, and reviewing
- **15 agents**, including eight specialist reviewers and a final approver
- **Engineering guides** for architecture, testing, security, databases, and more, with extra guides for Node.js and Rails
- **Hooks** that block dangerous commands and make agents use your framework's own generators
- **A live dashboard**, and a script that reports time and token use per session

Your project's own conventions win over the defaults here.

## Status and limits

This is an early project, built and maintained by one person. It was developed privately from September to November 2026 and published in December 2026.

- I've run the feature workflow on small NestJS, Rails, and Laravel projects. `/fix-issue` and `/improve-architecture` haven't had a full run yet.
- You start every run. It doesn't pick up issues or alerts on its own.
- It runs on your machine, not in an isolated cloud environment.
- It stops at a local merge or a draft pull request. It doesn't deploy or monitor production.
- The agent that writes the code also writes its tests. A separate reviewer checks them, but there are no hidden acceptance tests yet.
- A run uses many agents, so it costs more tokens than a single session.
- It's built and tested with Claude Code. Codex can load the skills and `AGENTS.md`, but not the reviewer agents, path-based rules, or hooks. The workflow hasn't been tested there.

## Roadmap

- [ ] Codex support: make the reviewer agents, rules, and hooks work there, and test the full workflow
- [ ] Hidden acceptance scenarios that the implementer never sees
- [ ] Success metrics across runs: first-pass rate, escalations, and cost
- [ ] Start a feature from a GitHub issue and finish with a draft pull request
- [ ] Turn production errors into new stories

## Contributing

Run the checks before opening a pull request:

```bash
.agents/tests/run_all.sh
```

See [MAINTAINING.md](.agents/MAINTAINING.md) for how the skills and agents are organized.

## Credits

Agent Harness builds on other people's work:

- [Matt Pocock's skills](https://github.com/mattpocock/skills): the debugging loop, module design vocabulary, domain glossary, planning interview, and code smell list
- [Laravel Boost](https://github.com/laravel/boost): the method for inferring a project's conventions, and "consistency first"
- [Ralph](https://github.com/snarktank/ralph): the spec structure and small, machine-readable stories
- [Superpowers](https://github.com/obra/superpowers): the three-fix limit and red flags in debugging
- [Node.js Best Practices](https://github.com/goldbergyoni/nodebestpractices) by Yoni Goldberg and contributors: the basis of the Node.js guides and several general ones

Ideas also came from [zazencodes' software factory](https://github.com/zazencodes/zazencodes-season-3/tree/main/src/software-factory-claude-code) (the live dashboard and the approver) and from Anthropic's [skill authoring guide](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices).

The [third-party notices](.agents/THIRD_PARTY_NOTICES.md) list the files and licenses involved.

## License

[MIT](LICENSE), except for the files adapted from Node.js Best Practices. Those are licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/): everything in `docs/node/`, eight general guides in `docs/`, and five rules in `.claude/rules/`. The [third-party notices](.agents/THIRD_PARTY_NOTICES.md) have the exact list.
