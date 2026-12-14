# CI and quality gates

## Gates
- **Break it on purpose once.** Push a failing test and confirm the merge is blocked. Common reasons it isn't:
  - `continue-on-error` turns a failure into a pass
  - an `if:` condition skips the job, and GitHub counts a skipped job as successful
  - the job runs but was never added to the required checks
- **Revisit `paths:` filters when folders move or appear.** Code outside every filter is never tested.
- **A warning nobody sees is a disabled rule.** ESLint's `--quiet` hides warnings, so a rule set to "warn" does nothing there. Use "error", or fail on warnings with `--max-warnings 0`.
- **Enforce what you can with tools** (lint, typecheck, scanners, custom checks). Use review and docs for what static analysis can't see.

## Ratchets, baselines, and allowlists
- **A baseline should only shrink.** Adding to it needs a reason a reviewer accepts, written next to the entry.
- **Record which problems exist, not how many.** With only a total, fixing one problem makes room for a new one and the check still passes. If a tool can only count, list what changed whenever the number is regenerated.

## Workflow safety
These apply to GitHub Actions; its [security guide](https://docs.github.com/en/actions/reference/security/secure-use) has the background.

- **Treat everything a pull request contains as untrusted**, including its title and branch name. Read such values from `env:` in a script, since `${{ … }}` inside `run:` is pasted into the shell. Never check out and run a fork's code in a `pull_request_target` workflow: it has your secrets.
- **Give `GITHUB_TOKEN` the minimum access.** Start the workflow with `permissions: contents: read` and add more only on the job that needs it. A reusable workflow can't get more than its caller grants.
- **Reference other people's actions by full commit SHA**, with the version in a comment. A tag can be moved to different code later.
- **Sign in to cloud providers with OIDC**, so no long-lived key is stored. The role CI uses to deploy shouldn't be the role the app runs with.
- **Set `timeout-minutes` on each job**, a little above its normal duration. Without it, a hung job runs for up to six hours.
- **Make one job the required check.** A workflow skipped by `paths:` leaves its required checks pending, and the pull request can't merge. Filter inside the workflow instead, and require only a final job that always runs:
  ```yaml
  ci-passed:
    if: always()
    needs: [lint, test]
    runs-on: ubuntu-latest
    timeout-minutes: 2
    env:
      RESULTS: ${{ join(needs.*.result, ' ') }}
    steps:
      - run: |
          echo "$RESULTS"
          case "$RESULTS" in *failure*|*cancelled*) exit 1 ;; esac
  ```
- **Know which events don't start your checks**: a push or pull request made with `GITHUB_TOKEN` (use a GitHub App token), and a merge queue, unless the workflow also runs on `merge_group`.
- **Dependabot runs can't read your normal Actions secrets.** Add the ones they need as Dependabot secrets.

## Speed and reliability
- **Pre-commit hooks check only staged files**, routed to the subproject that owns them (`git diff --cached --name-only --diff-filter=ACM`). Stay quiet on success and show output only on failure.
- **Expose every quality tool through one task runner** (package scripts, Make, just) with a self-documenting `help`.
- **Test-impact selection and timing-balanced sharding**, with the timing file committed.
- **Cache dependencies keyed on the lockfile.** Install with the frozen-lockfile/CI command.
- **Pin toolchain versions** (runtime, package manager) identically in local dev, CI, and images.
