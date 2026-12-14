#!/usr/bin/env bash
# Runs every agent-harness check. Wire it into your pre-commit hook (e.g. Husky: `.agents/tests/run_all.sh`).
# Usage: .agents/tests/run_all.sh   (exit 0 = all green; prints only failures and a summary)

set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 2
failed=0

run() { # NAME CMD...
  local name="$1"; shift
  if out="$("$@" 2>&1)"; then
    if printf '%s\n' "$out" | grep -q '^SKIP'; then echo "skip  $name ($(printf '%s\n' "$out" | sed -n 's/^SKIP [^(]*(\(.*\))$/\1/p' | head -1))"; else echo "ok    $name"; fi
  else
    echo "FAIL  $name"; printf '%s\n' "$out" | grep -vE '^(PASS|OK:)' | sed 's/^/      /'
    failed=$((failed + 1))
  fi
}

run "skill links"        .agents/sync-skill-links.sh --check
manifest=.agents/harness-manifest.json
for d in .agents/skills/*/; do
  name="$(basename "$d")"
  [ -f "$manifest" ] && ! grep -q "\".agents/skills/$name/" "$manifest" && continue
  run "skill $name" bash .agents/skills/create-skill/scripts/validate_skill.sh "$d"
done
run "validator tests"    .agents/tests/test_validate_skill.sh
run "stories.py tests"   .agents/tests/test_stories.sh
run "hook tests"         .agents/tests/test_hook.sh
run "generator tests"    .agents/tests/test_generators.sh
run "install tests"      .agents/tests/test_install.sh
run "session stats"      .agents/tests/test_session_stats.sh
run "dashboard"          .agents/tests/test_dashboard.sh
run "context budgets"    .agents/tests/test_budgets.sh
run "wiring"             .agents/tests/test_wiring.sh
run "settings.json"      jq -e . .claude/settings.json

echo "---"
[ "$failed" -eq 0 ] && echo "All checks passed" || echo "$failed check(s) failed"
[ "$failed" -eq 0 ]
