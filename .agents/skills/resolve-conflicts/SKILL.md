---
name: resolve-conflicts
description: Resolves git merge or rebase conflicts by reading both versions and the commits behind them, agreeing a resolution per file with the user, then editing the files and leaving staging and committing to the user. Use when a merge, rebase, pull, or cherry-pick stopped with conflicts or the user asks to fix conflict markers.
argument-hint: "[file ...]"
allowed-tools: Bash(git status *) Bash(git diff *) Bash(git log *) Bash(git ls-files *) Bash(git show *)
---

# Resolve conflicts

Scope: $ARGUMENTS (if blank or an unexpanded placeholder: every unmerged path)

A conflict is two decisions that met in one place. Find both decisions first; the text follows from them.

## 1. Read the conflict from Git's index
`git status` names the operation in progress. `git ls-files -u` lists each unmerged path with its stages:

| Stage | Content | In a merge | In a rebase or cherry-pick |
|---|---|---|---|
| 1 | common ancestor | merge base | parent of the commit being applied |
| 2 | "ours" | your branch | the branch you're landing on |
| 3 | "theirs" | the branch coming in | **your** commit being applied |

The missing stage tells you the kind of conflict: no stage 1 means both sides added the file, no stage 2 or 3 means that side deleted it.

Per path:
- `git log --merge --left-right -p -- PATH` shows only the commits that touch the conflict (`<` ours, `>` theirs). Their messages explain the intent. On a Git version where it fails outside a merge, use `git log` on each side instead.
- `git show :1:PATH`, `:2:PATH`, and `:3:PATH` print whole versions. Compare 1→2 and 1→3 to see what each side really changed.

## 2. Agree the resolution
Show one table and stop for the user's answer:

| File | Ours wanted | Theirs wanted | Result | Sure? |
|---|---|---|---|---|
| `src/orders.ts` | split the validator out | cap the quantity | split validator, with the cap inside it | yes |

Mark a row **your call**, with the options, when the evidence doesn't decide it: the two intents exclude each other, one side deleted what the other changed, or the file can't be merged as text (images, archives). For lockfiles and other generated files, propose regenerating them with the project's tool.

## 3. Edit
Once the user agrees, write each result so both intents survive, then look for callers the combination breaks: a name one side changed and the other side started using never shows up as a conflict.

Leave the index and the operation alone: staging, committing, continuing, and aborting are the user's steps.

## 4. Check and hand over
- `git diff --check` must report no `leftover conflict marker`.
- Run the narrowest tests and the typecheck that cover the touched files.

Report the result per file, the check output, anything undecided, and the commands that finish the job (`git add PATHS`, then `git merge --continue`, `git rebase --continue`, or `git cherry-pick --continue`). A rebase can stop again at the next commit; say so.

## Improving this skill
If these instructions diverged from reality during this run, follow [the improvement protocol](../../improving-skills.md).
