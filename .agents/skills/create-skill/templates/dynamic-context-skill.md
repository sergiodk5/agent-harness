---
name: <verb-noun>
description: <Does X based on current Y state>. Use when <conditions>.
---

# <Title>

## Current state
- Branch: !`git branch --show-current`
- Changes: !`git status --short || true`

## Steps
Using the state above:
1. <Step>
2. <Step>

<!-- Commands run before Claude sees the skill. Non-zero exit aborts the skill: append `|| true` when failure is acceptable. -->
