---
name: <verb-noun>
description: <Does X to Y>. Use when the user asks to <X>, or mentions <keywords>.
argument-hint: <required-arg> [optional-arg]
disable-model-invocation: true   # keep if it has side effects (deploy, commit, send, delete)
# allowed-tools: Bash(<cmd> *)
---

# <Title>

<!-- Only if it needs an MCP/CLI tool:
## Prerequisites
- <Tool>: needed to <what>. Without it: <what to do instead>
-->

## Input
- Required: $0
- Optional: $1 (default: <value>)

## Steps
1. <Step>
2. <Step>
3. Verify: <check>. If it fails, fix and repeat step 2.

## Error handling
- <Failure X>: <do Y>
- <Failure Z>: stop and ask the user
