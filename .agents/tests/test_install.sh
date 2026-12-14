#!/usr/bin/env bash
# Regression tests for .agents/skills/adopt-harness/scripts/install.py
# Usage: .agents/tests/test_install.sh   (exit 0 = all pass)

set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
# These tests install from the harness repo itself (its docs/<stack>/ folders).
# An installed copy has a manifest and only its own stack's docs, so skip there.
if [ -f "$root/.agents/harness-manifest.json" ]; then
  echo "SKIP install tests (harness repo only)"; exit 0
fi
I="$root/.agents/skills/adopt-harness/scripts/install.py"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
T="$tmp/app"; mkdir -p "$T" && git -C "$T" init -q
pass=0; fail=0
ok()  { pass=$((pass + 1)); echo "PASS $1"; }
bad() { fail=$((fail + 1)); echo "FAIL $1"; }
t()   { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

echo '{"name":"app","scripts":{"test":"vitest"}}' > "$T/package.json"
printf '# App\nProject notes.\n' > "$T/AGENTS.md"
mkdir -p "$T/.claude" && echo '{"permissions":{"allow":["Bash(npm test)"]},"model":"sonnet"}' > "$T/.claude/settings.json"
printf 'node_modules/\n' > "$T/.gitignore"
mkdir -p "$T/docs" && printf '# Our docs\n' > "$T/docs/README.md"

python3 "$I" "$T" --dry-run >/dev/null
t "dry run writes nothing"          '[ ! -e "$T/.agents" ] && [ ! -e "$T/AGENTS.harness.md" ]'

out="$(python3 "$I" "$T")"
t "skills installed"                '[ -f "$T/.agents/skills/implement-feature/SKILL.md" ]'
t "agents and hooks installed"      '[ -f "$T/.claude/agents/implementer.md" ] && [ -f "$T/.claude/hooks/block-dangerous.sh" ]'
t "node docs for node project"      '[ -d "$T/docs/node" ] && [ ! -d "$T/docs/rails" ]'
t "credit installed beside the project's own docs index" 'grep -q "Our docs" "$T/docs/README.md" && grep -q "CC BY-SA 4.0" "$T/.agents/THIRD_PARTY_NOTICES.md"'
t "harness README, LICENSE and images not copied" '[ ! -e "$T/README.md" ] && [ ! -e "$T/LICENSE" ] && [ ! -e "$T/docs/images" ]'
t "existing AGENTS.md kept"         'grep -q "Project notes" "$T/AGENTS.md" && [ -f "$T/AGENTS.harness.md" ]'
t "settings keeps project entries"  'jq -e ".model == \"sonnet\" and (.permissions.allow | index(\"Bash(npm test)\"))" "$T/.claude/settings.json" >/dev/null'
t "settings gains harness hook"     'jq -e ".hooks.PreToolUse | length == 2" "$T/.claude/settings.json" >/dev/null'
t "gitignore appended, kept"        'grep -q "node_modules/" "$T/.gitignore" && grep -q "agent-memory-local" "$T/.gitignore"'

out="$(python3 "$I" "$T")"
t "second run is idempotent"        'printf "%s" "$out" | grep -q "same" && ! printf "%s" "$out" | grep -qE "^(NEW|MERGED|APPENDED)"'
t "hook not duplicated"             'jq -e ".hooks.PreToolUse | length == 2" "$T/.claude/settings.json" >/dev/null'

echo "# local rule" >> "$T/.claude/rules/testing.md"
echo "# local tweak" >> "$T/.claude/agents/implementer.md"
out="$(python3 "$I" "$T")"
t "edited rule reported as conflict" 'printf "%s" "$out" | grep -q "CONFLICT  .claude/rules/testing.md"'
t "edited agent not overwritten"     'grep -q "local tweak" "$T/.claude/agents/implementer.md"'
out="$(python3 "$I" "$T" --update)"
t "--update refreshes owned files"   '! grep -q "local tweak" "$T/.claude/agents/implementer.md"'
t "--update never touches rules"     'grep -q "local rule" "$T/.claude/rules/testing.md"'

echo "local edit" >> "$T/docs/feature-workflow.md"; echo "local edit" >> "$T/docs/testing.md"
out="$(python3 "$I" "$T" --update)"
t "--update refreshes workflow guides"  '! grep -q "local edit" "$T/docs/feature-workflow.md"'
t "--update never touches best-practice docs" 'grep -q "local edit" "$T/docs/testing.md"'

rm -f "$T/AGENTS.harness.md"; printf '\n## Feature workflow\nmerged by hand\n' >> "$T/AGENTS.md"
out="$(python3 "$I" "$T" --update)"
t "adopted AGENTS.md kept, not re-staged" '[ ! -e "$T/AGENTS.harness.md" ] && printf "%s" "$out" | grep -q "KEPT      AGENTS.md"'

M="$T/.agents/harness-manifest.json"
t "manifest written with file hashes"   'jq -e ".files[\".claude/rules/architecture.md\"] | length == 64" "$M" >/dev/null'
# Simulate an older harness version that the project never touched: file content + matching manifest hash.
R=".claude/rules/architecture.md"
printf 'old harness rule\n' > "$T/$R"
python3 - "$M" "$R" "$T/$R" <<'PY'
import hashlib, json, sys
m = json.load(open(sys.argv[1])); m["files"][sys.argv[2]] = hashlib.sha256(open(sys.argv[3], "rb").read()).hexdigest()
json.dump(m, open(sys.argv[1], "w"))
PY
out="$(python3 "$I" "$T")"
t "untouched outdated rule reported"    'printf "%s" "$out" | grep -q "OUTDATED  $R"'
out="$(python3 "$I" "$T" --update)"
t "--update refreshes untouched rule"   'cmp -s "$T/$R" "'"$root"'/$R"'
t "locally edited rule still conflicts" 'printf "%s" "$out" | grep -q "CONFLICT  .claude/rules/testing.md"'

L="$tmp/laravel"; mkdir -p "$L/.agents/skills/infer-conventions" && git -C "$L" init -q
touch "$L/artisan"; echo '{"require":{"laravel/framework":"^12"}}' > "$L/composer.json"; echo '{"private":true}' > "$L/package.json"
echo '{"skills":["infer-conventions"]}' > "$L/boost.json"; echo "boost's own" > "$L/.agents/skills/infer-conventions/SKILL.md"
out="$(python3 "$I" "$L")"
t "laravel detected, not node"      '[ -d "$L/docs/laravel" ] && [ ! -d "$L/docs/node" ]'
t "framework-owned skill left alone" 'grep -q "boost" "$L/.agents/skills/infer-conventions/SKILL.md" && printf "%s" "$out" | grep -q "^FRAMEWORK .agents/skills/infer-conventions"'
t "other skills still installed"    '[ -f "$L/.agents/skills/write-spec/SKILL.md" ]'

# Installs from before the manifest: fall back to the harness's git history (a throwaway copy with two commits).
rm "$M"
G=".claude/rules/guardrails.md"; H="$tmp/harness"; mkdir "$H" && git -C "$H" init -q
(cd "$root" && git ls-files -z | tar --null -T - -cf -) | tar -xf - -C "$H"
commit() { git -C "$H" add -A && git -C "$H" -c user.name=test -c user.email=test@example.com -c commit.gpgsign=false commit -qm "$1"; }
echo "old harness rule" > "$H/$G"; commit old
cp "$root/$G" "$H/$G"; commit new
echo "old harness rule" > "$T/$G"
out="$(python3 "$H/.agents/skills/adopt-harness/scripts/install.py" "$T" --update)"
t "old harness version found in git history is updated" 'cmp -s "$T/$G" "'"$root"'/$G" && printf "%s" "$out" | grep -q "UPDATED   $G"'
t "manifest rebuilt"                    '[ -f "$M" ]'

python3 "$I" "$tmp/nope" >/dev/null 2>&1; code=$?
t "non-repo target rejected"         '[ "$code" -eq 2 ]'

echo "---"; echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
