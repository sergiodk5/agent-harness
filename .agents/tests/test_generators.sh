#!/usr/bin/env bash
# Regression tests for .claude/hooks/enforce-generators.py
# Usage: .agents/tests/test_generators.sh   (exit 0 = all pass)

set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
H="$root/.claude/hooks/enforce-generators.py"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
pass=0; fail=0

# run PROJECT_DIR TOOL VALUE WANT_EXIT  (TOOL=Write → VALUE is a path; TOOL=Bash → VALUE is a command)
run() {
  local proj="$1" tool="$2" val="$3" want="$4" payload
  if [ "$tool" = Write ]; then
    payload=$(jq -n --arg p "$val" '{tool_name:"Write",tool_input:{file_path:$p,content:"x"}}')
  else
    payload=$(jq -n --arg c "$val" '{tool_name:"Bash",tool_input:{command:$c}}')
  fi
  (cd "$proj" && printf '%s' "$payload" | CLAUDE_PROJECT_DIR="$proj" python3 "$H" 2>/dev/null)
  got=$?
  if [ "$got" = "$want" ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL want=$want got=$got [$tool] $val"; fi
}

N="$tmp/nest"; mkdir -p "$N/src/tasks"
echo '{}' > "$N/nest-cli.json"
echo '{"dependencies":{"@nestjs/core":"1","typeorm":"1"}}' > "$N/package.json"
run "$N" Write "$N/src/tasks/tasks.controller.ts"          2
run "$N" Write "src/tasks/tasks.service.ts"                2   # relative path
run "$N" Write "$N/src/tasks/dto/create-task.dto.ts"       2
run "$N" Write "$N/src/database/migrations/1700-Init.ts"   2   # typeorm
run "$N" Write "$N/src/tasks/tasks.types.ts"               0   # no generator for this
run "$N" Write "$N/test/tasks.e2e-spec.ts"                 0
touch "$N/src/tasks/tasks.module.ts"
run "$N" Write "$N/src/tasks/tasks.module.ts"              0   # editing a generated file
run "$N" Bash  'cat > src/tasks/other.service.ts <<EOF'    2
run "$N" Bash  'touch src/x/x.guard.ts'                    2
run "$N" Bash  'cp /tmp/tpl.ts src/y/y.pipe.ts'            2
run "$N" Bash  'echo hi >> src/z/z.filter.ts'              2
run "$N" Bash  'npx nest generate controller tasks'        0
run "$N" Bash  'npm test > build.log 2>&1'                 0
run "$N" Bash  'ls 2>&1 | head'                            0
run "$N" Write "/tmp/elsewhere/a.controller.ts"            0   # outside the project
run "$N" Write "$N/.claude/worktrees/x-US-001/src/tasks/b.controller.ts" 2   # inside a story worktree
mkdir -p "$N/.claude/worktrees/x-US-001/src/tasks"; touch "$N/.claude/worktrees/x-US-001/src/tasks/c.controller.ts"
run "$N" Write "$N/.claude/worktrees/x-US-001/src/tasks/c.controller.ts" 0   # editing a generated file in a worktree

L="$tmp/laravel"; mkdir -p "$L"; touch "$L/artisan"
run "$L" Write "$L/app/Models/Task.php"                    2
run "$L" Write "$L/database/migrations/2026_01_01_create_tasks.php" 2
run "$L" Write "$L/tests/Feature/TaskTest.php"             2
run "$L" Write "$L/app/Support/Money.php"                  0
msg=$(printf '%s' "$(jq -n --arg p "$L/app/Models/Scopes/Active.php" '{tool_name:"Write",tool_input:{file_path:$p,content:"x"}}')" | CLAUDE_PROJECT_DIR="$L" python3 "$H" 2>&1 >/dev/null)
if printf '%s' "$msg" | grep -q "make:scope"; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL most specific rule wins: $msg"; fi

R="$tmp/rails"; mkdir -p "$R/bin"; touch "$R/bin/rails"
run "$R" Write "$R/db/migrate/20260101_create_tasks.rb"    2
run "$R" Write "$R/app/controllers/tasks_controller.rb"    2
run "$R" Write "$R/app/services/create_task.rb"            0
run "$R" Write "$R/test/integration/tasks_test.rb"         2
run "$R" Write "$R/app/javascript/controllers/hello_controller.js" 2
run "$R" Write "$R/test/models/task_test.rb"               0   # created by the model generator, then edited

P="$tmp/plain"; mkdir -p "$P/src"
run "$P" Write "$P/src/a.controller.ts"                    0   # no CLI detected

mkdir -p "$P/.claude"
echo '{"custom":{"detect":{"files":["src"]},"help":"make help","rules":[{"glob":"src/**/*.handler.ts","command":"make handler"}]}}' > "$P/.claude/generators.json"
run "$P" Write "$P/src/x/y.handler.ts"                     2   # project-registered generator

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
