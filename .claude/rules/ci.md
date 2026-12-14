---
paths:
  - ".github/**"
  - ".gitlab-ci.yml"
  - "**/.circleci/**"
  - "**/*.baseline.*"
  - "**/*baseline*.json"
---

# CI and quality gates

- Every workflow declares least-privilege `permissions:`; pin third-party actions to a full SHA (`# vX.Y` comment); every job sets `timeout-minutes`.
- Path-filtered required checks go through one `if: always()` gate job; add `merge_group` if a merge queue is used.
- Never run untrusted PR code with secrets; pass untrusted input (titles, branch names) via env vars, not inline in `run:`.
- Don't weaken gates: no `continue-on-error` on required jobs, no silent `if:` skips, no lint rules downgraded to warn.
- Adding a baseline/allowlist/ignore entry requires a documented reason; prefer fixing the issue.
- Check path filters still match new directories.

Details: `docs/ci.md`.
