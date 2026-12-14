#!/usr/bin/env bash
# Smoke test for .agents/scripts/dashboard.py on a fixture run folder.
# Usage: .agents/tests/test_dashboard.sh   (exit 0 = pass)

set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d)"; pid=""
trap '[ -n "$pid" ] && kill "$pid" 2>/dev/null; rm -rf "$tmp"' EXIT
cd "$tmp" && git init -q
R=.agents/runs/demo; mkdir -p "$R/stories" "$R/reviews" docs/features/demo .agents/runs-x
echo '{"feature":"Demo","slug":"demo","branch":"feature/demo","baseBranch":"main","spec":"docs/features/demo/spec.md"}' > "$R/feature.json"
echo '{"id":"US-001","title":"T","status":"in_review","risk":"high","question":"Which code?","rounds":[{"round":1,"verdicts":{"spec-reviewer":"pending"}}]}' > "$R/stories/US-001.json"
echo "VERDICT: APPROVED" > "$R/reviews/US-001-r1-spec-reviewer.md"
echo "# Spec" > docs/features/demo/spec.md
echo "secret" > .agents/runs-x/leak.md
python3 "$root/.agents/scripts/dashboard.py" --port 0 --no-open > "$tmp/out" 2>&1 & pid=$!; disown
for _ in $(seq 50); do grep -q http "$tmp/out" && break; sleep 0.1; done
url="$(grep -o 'http://[^ ]*' "$tmp/out")"
pass=0; fail=0
t() { if eval "$2"; then pass=$((pass + 1)); echo "PASS $1"; else fail=$((fail + 1)); echo "FAIL $1"; fi; }
t "server starts"              '[ -n "$url" ]'
state="$(curl -s "${url}api/state")"
t "state lists the run"        'printf "%s" "$state" | jq -e ".runs[0].slug == \"demo\" and (.runs[0].stories[0].question == \"Which code?\")" >/dev/null'
t "report verdicts parsed"     'printf "%s" "$state" | jq -e ".runs[0].reportVerdicts[\"US-001-r1-spec-reviewer.md\"] == \"APPROVED\"" >/dev/null'
t "page is served"             'curl -s "$url" | grep -q "Harness Dashboard"'
t "run files readable"         'curl -s "${url}api/file?path=$R/reviews/US-001-r1-spec-reviewer.md" | grep -q APPROVED'
t "spec readable"              'curl -s "${url}api/file?path=docs/features/demo/spec.md" | grep -q Spec'
t "other paths refused"        '[ "$(curl -s -o /dev/null -w "%{http_code}" "${url}api/file?path=.git/config")" = 404 ]'
t "traversal refused"          '[ "$(curl -s -o /dev/null -w "%{http_code}" "${url}api/file?path=$R/../../../etc/passwd")" = 404 ]'
t "sibling prefix refused"     '[ "$(curl -s -o /dev/null -w "%{http_code}" "${url}api/file?path=.agents/runs-x/leak.md")" = 404 ]'
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
