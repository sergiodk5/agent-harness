#!/usr/bin/env bash
# Context budgets: files every session or agent loads must not grow unnoticed. Raising a budget is a decision.
# Usage: .agents/tests/test_budgets.sh   (exit 0 = within budget; harness repo only)

set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 2
if [ -f .agents/harness-manifest.json ]; then
  echo "SKIP budgets (harness repo only)"; exit 0
fi

python3 - <<'PY'
import glob, os, re, sys

BUDGETS = {
    "AGENTS.md": 4000,
    ".agents/skills/review-standards/SKILL.md": 6500,
    ".agents/skills/implement-story/SKILL.md": 7600,
    ".agents/skills/implement-story/reference/review-policy.md": 7100,
    ".agents/skills/implement-feature/SKILL.md": 11000,
}
AGENT_BUDGET = 5000
ALWAYS_LOADED_RULES = 10000

over = []
for path, limit in BUDGETS.items():
    size = os.path.getsize(path)
    if size > limit:
        over.append(f"{path}: {size} bytes > {limit}")
for path in glob.glob(".claude/agents/*.md"):
    size = os.path.getsize(path)
    if size > AGENT_BUDGET:
        over.append(f"{path}: {size} bytes > {AGENT_BUDGET}")
unscoped = [p for p in glob.glob(".claude/rules/*.md") if not re.search(r"^paths:", open(p).read(400), re.M)]
total = sum(os.path.getsize(p) for p in unscoped)
if total > ALWAYS_LOADED_RULES:
    over.append(f"always-loaded rules ({len(unscoped)} files): {total} bytes > {ALWAYS_LOADED_RULES}")
for o in over:
    print("OVER " + o)
print(f"budgets: {len(over)} over")
sys.exit(1 if over else 0)
PY
