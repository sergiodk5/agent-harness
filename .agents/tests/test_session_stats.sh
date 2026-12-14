#!/usr/bin/env bash
# Smoke test for .agents/scripts/session-stats.py on a synthetic transcript.
# Usage: .agents/tests/test_session_stats.sh   (exit 0 = pass)

set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
repo="$tmp/app"; s="$tmp/sessions"; mkdir -p "$repo" "$s/abc/subagents"
git -C "$repo" init -q
GIT_COMMITTER_DATE=2026-01-01T10:30:00Z git -C "$repo" -c user.email=t@t -c user.name=t commit -q --allow-empty --date=2026-01-01T10:30:00Z -m "feat(US-001): x"
a() { # time id ctx sidechain
  printf '{"type":"assistant","isSidechain":%s,"timestamp":"%s","message":{"id":"%s","model":"claude-opus-5-5","usage":{"input_tokens":1,"cache_read_input_tokens":%s,"output_tokens":10},"content":[{"type":"text","text":"hi"}]}}\n' "$4" "$1" "$2" "$3"
}
{ a 2026-01-01T10:00:00Z m1 50000 false; a 2026-01-01T10:20:00Z m2 200000 false; a 2026-01-01T10:40:00Z m3 300000 false; } > "$s/abc.jsonl"
a 2026-01-01T10:10:00Z s1 30000 true > "$s/abc/subagents/agent-1.jsonl"
echo '{"agentType":"spec-reviewer"}' > "$s/abc/subagents/agent-1.meta.json"

out="$(python3 "$root/.agents/scripts/session-stats.py" "$repo" --sessions "$s" 2>&1)" || { echo "FAIL script exited non-zero"; echo "$out"; exit 1; }
fail=0
for pat in "main thread: 3 calls" "fresh session after each of 1 story commits" "spec-reviewer" "main thread +1 +opus-5-5"; do
  printf '%s' "$out" | grep -qE "$pat" && echo "PASS $pat" || { echo "FAIL missing: $pat"; fail=1; }
done
[ "$fail" -eq 0 ] || printf '%s\n' "$out"
exit "$fail"
