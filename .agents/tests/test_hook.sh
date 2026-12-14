#!/usr/bin/env bash
# Regression tests for .claude/hooks/block-dangerous.sh
# Usage: .agents/tests/test_hook.sh   (exit 0 = all pass)

set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
H="$root/.claude/hooks/block-dangerous.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
pass=0; fail=0

# check WANT_EXIT BRANCH COMMAND: runs the hook inside a scratch repo on BRANCH
check() {
  (cd "$tmp" && git checkout -q -B "$2" 2>/dev/null
   printf '%s' "$3" | jq -Rs '{tool_input:{command:.}}' | bash "$H" 2>/dev/null)
  got=$?
  if [ "$got" = "$1" ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL want=$1 got=$got on $2 :: $3"; fi
}
(cd "$tmp" && git init -q && git -c user.email=t@t -c user.name=t commit -q --allow-empty -m init)

check 2 feature 'rm -rf /'
check 2 feature 'rm -r -f /'
check 2 feature 'rm -rf /*'
check 2 feature 'rm -rf ~'
check 2 feature 'rm -rf "$HOME"'
check 2 feature 'rm -fr ${HOME}'
check 0 feature 'rm -rf ./build'
check 0 feature 'rm -rf /tmp/foo'
check 0 feature 'rm -f /tmp/x.log'
check 2 feature 'git push --force origin master'
check 2 feature 'git push -f origin main'
check 2 feature 'git push origin +main'
check 2 feature 'git push origin +HEAD:refs/heads/master'
check 2 feature 'git -C repo push --force origin master'
check 2 master  'git push --force'
check 2 main    'git push -f origin'
check 0 feature 'git push --force'
check 0 feature 'git push --force origin feature/x'
check 0 feature 'git push origin +feature/main-page'
check 0 master  'git push origin master'
check 0 feature 'ls -la'

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
