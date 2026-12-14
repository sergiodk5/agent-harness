# Scratch copy for experiments

Mutation checks and probes never touch the shared working tree; other reviewers run on the same files in parallel.

```bash
S=$(mktemp -d)
rsync -a --exclude .git --exclude node_modules --exclude vendor ./ "$S/"
ln -s "$PWD/node_modules" "$S/node_modules" 2>/dev/null
rsync -a vendor/ "$S/vendor/" 2>/dev/null   # PHP: Composer resolves symlinks to the original app, so copy vendor/
# mutate files and run the relevant tests inside "$S", then delete "$S"
```
With a `WORKTREE`, copy from the worktree instead of the main checkout.
