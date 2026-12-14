---
name: <verb-noun>
description: <Researches/analyzes X>. Use when <conditions>.
context: fork
agent: Explore            # Explore (read-only) · Plan · general-purpose · custom agent
# background: false       # wait for the result in the current turn
---

<!-- Runs in an isolated subagent with NO conversation history: state everything it needs. -->

<Task> $ARGUMENTS:

1. <Step>
2. <Step>
3. Return: <exact output shape, e.g. findings with file:line references>
