#!/usr/bin/env bash
# Regression tests for .agents/skills/break-down/scripts/stories.py
# Usage: .agents/tests/test_stories.sh   (exit 0 = all pass)

set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
P="$root/.agents/skills/break-down/scripts/stories.py"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
cd "$tmp" && git init -q && git -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
F=docs/features/demo; mkdir -p "$F/stories"
printf '{"feature":"Demo","slug":"demo","branch":"feature/demo","baseBranch":"main","spec":"%s/spec.md"}\n' "$F" > "$F/feature.json"
for i in 1 2 3 4 5 6; do printf '### US-00%s: T US-00%s\n' "$i" "$i"; done > "$F/spec.md"
pass=0; fail=0

mk() { # id dependsOn-json [ac-text]
  python3 - "$1" "$2" "${3:-tests cover x}" "$F" <<'PY'
import json, sys
sid, deps, ac2, f = sys.argv[1:5]
json.dump({"id": sid, "title": "T " + sid, "story": "As a u, I want x so that y", "dependsOn": json.loads(deps),
           "frs": [], "outOfScope": [], "files": ["src/a.*", "tests/**"], "exemplars": ["src/b.py:1"], "builtins": ["none: plain helpers"],
           "acceptanceCriteria": [{"id": "AC1", "text": "does x", "evidence": None},
                                  {"id": "AC2", "text": ac2, "evidence": None}],
           "risk": "medium", "reviewers": ["spec-reviewer", "code-reviewer", "test-reviewer"],
           "status": "todo", "attempts": 0, "notes": ""}, open(f"{f}/stories/{sid}.json", "w"), indent=2)
PY
}
expect() { # name want-exit pattern -- cmd...
  name="$1" want="$2" pat="$3"; shift 4
  out="$("$@" 2>&1)"; code=$?
  if [ "$code" -eq "$want" ] && printf '%s' "$out" | grep -qE "$pat"; then pass=$((pass + 1)); echo "PASS $name"
  else fail=$((fail + 1)); echo "FAIL $name (exit $code, want $want)"; printf '%s\n' "$out" | sed 's/^/    /'; fi
}

mk US-001 '[]'; mk US-002 '["US-001"]'
expect "valid set passes check"        0 "0 error"                  -- python3 "$P" check "$F"
python3 -c "import json,sys; d=json.load(open(sys.argv[1])); json.dump(d, open(sys.argv[1], 'w'), separators=(',', ':'))" "$F/stories/US-002.json"
expect "check rewrites compact files"  0 "FORMAT: US-002.json"      -- python3 "$P" check "$F"
expect "check leaves canonical files"  1 "^0$"                      -- sh -c "python3 '$P' check '$F' | grep -c FORMAT:"
expect "spec in sync: no drift warning" 1 "^0$"                      -- sh -c "python3 '$P' check '$F' | grep -c 'the spec'"
cp "$F/spec.md" "$F/spec.bak"; printf '### US-001: Renamed\nSee US-009.\n' > "$F/spec.md"
expect "spec drift warns"               0 "differs from the spec.*|US-009, which has no story file" -- python3 "$P" check "$F"
expect "missing spec section warns"     0 "US-002.json: no '### US-002' section" -- python3 "$P" check "$F"
cp "$F/spec.bak" "$F/spec.md"
expect "next is first runnable"        0 "^US-001$"                 -- python3 "$P" next "$F"
expect "done refused without evidence" 1 "no evidence for AC1, AC2" -- python3 "$P" set "$F" US-001 done
python3 "$P" evidence "$F" US-001 AC1 "test_x" >/dev/null; python3 "$P" evidence "$F" US-001 AC2 "tests/test_a.py" >/dev/null
expect "done allowed with evidence"    0 "US-001: done"             -- python3 "$P" set "$F" US-001 done
expect "next follows dependencies"     0 "^US-002$"                 -- python3 "$P" next "$F"
expect "attempt counter increments"    0 "attempts 1"               -- python3 "$P" set "$F" US-002 changes_requested --attempt
expect "unknown status rejected"       1 "Unknown status"           -- python3 "$P" set "$F" US-002 finished

mkdir -p src tests && echo x > src/a.py && echo y > tests/test_a.py && echo z > README.md
expect "scope flags outside files"     1 "README.md"                -- python3 "$P" scope "$F" US-002
rm README.md
expect "scope passes inside files"     0 "within scope"             -- python3 "$P" scope "$F" US-002

expect "reviewer added"                0 "security-reviewer"        -- python3 "$P" review "$F" US-002 --add security-reviewer --risk high
expect "baseline removal refused"      1 "Refusing to remove"       -- python3 "$P" review "$F" US-002 --remove code-reviewer
expect "unknown reviewer refused"      1 "Unknown reviewer"         -- python3 "$P" review "$F" US-002 --add qa-reviewer
python3 - "$F" <<'PY'
import json, sys
p = sys.argv[1] + "/stories/US-002.json"; s = json.load(open(p)); s["reviewers"] = ["spec-reviewer"]; json.dump(s, open(p, "w"))
PY
expect "missing baseline rejected"     1 "baseline reviewers missing" -- python3 "$P" check "$F"
python3 "$P" review "$F" US-002 --add code-reviewer --add test-reviewer >/dev/null

mk US-003 '["US-004"]'; mk US-004 '[]'
expect "forward dependency rejected"   1 "not an earlier story"     -- python3 "$P" check "$F"
rm "$F/stories/US-003.json"; mk US-005 '[]' "does y"
expect "missing tests criterion"       1 "tests are mandatory"      -- python3 "$P" check "$F"

rm "$F/stories/US-005.json"
mk US-006 '[]' "Lint, typecheck, and the full test suite pass"
expect "suite criterion isn't test coverage" 1 "tests are mandatory"  -- python3 "$P" check "$F"
rm "$F/stories/US-006.json"

# glob semantics: * stays in one segment, ** spans segments (incl. zero)
python3 - "$F" <<'PY'
import json, sys
p = sys.argv[1] + "/stories/US-004.json"; s = json.load(open(p))
s["files"] = ["lib/*.py", "pkg/**/mod.py"]; json.dump(s, open(p, "w"))
PY
mkdir -p lib/deep pkg && echo a > lib/deep/x.py && echo b > pkg/mod.py && rm -rf src tests
expect "single * doesn't cross dirs"   1 "lib/deep/x.py"            -- python3 "$P" scope "$F" US-004
rm -rf lib/deep
expect "** matches zero segments"      0 "within scope"             -- python3 "$P" scope "$F" US-004
mkdir -p .claude/agent-memory/code-reviewer && echo m > .claude/agent-memory/code-reviewer/MEMORY.md
expect "agent memory ignored by scope" 0 "within scope"             -- python3 "$P" scope "$F" US-004
mkdir -p .agents .claude/rules && echo '{"files":{".claude/rules/testing.md":"x"}}' > .agents/harness-manifest.json && echo r > .claude/rules/testing.md
expect "harness-installed files ignored" 0 "within scope"            -- python3 "$P" scope "$F" US-004
echo p > .claude/rules/project-api.md
expect "project rule file is in scope check" 1 "project-api.md"      -- python3 "$P" scope "$F" US-004
rm -rf lib pkg .claude .agents

# next / resume / stalled
python3 "$P" set "$F" US-002 in_progress >/dev/null; python3 "$P" set "$F" US-004 in_review >/dev/null
expect "stalled story reported"        1 "STALLED: US-002 is in_progress" -- python3 "$P" next "$F"
expect "resume interrupted story"      0 "US-002: todo"             -- python3 "$P" resume "$F" US-002
expect "resume refuses todo"           1 "only"                     -- python3 "$P" resume "$F" US-002
python3 "$P" resume "$F" US-004 >/dev/null
for id in US-002 US-004; do for ac in AC1 AC2; do python3 "$P" evidence "$F" $id $ac ok >/dev/null; done; python3 "$P" set "$F" $id done >/dev/null; done
expect "NONE when all done"            0 "^NONE$"                   -- python3 "$P" next "$F"
expect "list shows risk"               0 "risk:"                    -- python3 "$P" list "$F"
expect "show prints story"             0 '"id": "US-001"'           -- python3 "$P" show "$F" US-001
expect "evidence unknown AC"           1 "no acceptance criterion"  -- python3 "$P" evidence "$F" US-001 AC9 x
expect "--note without value"          1 "needs a value"            -- python3 "$P" set "$F" US-001 done --note
python3 - "$F" <<'PY'
import json, sys
p = sys.argv[1] + "/stories/US-001.json"; s = json.load(open(p))
s["acceptanceCriteria"][0]["evidence"] = None; json.dump(s, open(p, "w"))
PY
expect "done without evidence in check" 1 "status done but"         -- python3 "$P" check "$F"
cp "$F/stories/US-001.json" "$F/stories/US-009.json"
expect "id/filename mismatch"          1 "doesn't match filename"   -- python3 "$P" check "$F"
rm "$F/stories/US-009.json"; mv "$F/feature.json" "$F/feature.bak"
expect "missing feature.json"          1 "feature.json missing"     -- python3 "$P" check "$F"
mv "$F/feature.bak" "$F/feature.json"

python3 - "$F" <<'PY'
import json, sys
p = sys.argv[1] + "/stories/US-001.json"; s = json.load(open(p))
s["files"] = [f"src/f{i}.ts" for i in range(9)] + ["tests/**"]; json.dump(s, open(p, "w"))
PY
expect "oversized story warns"         1 "consider splitting"       -- python3 "$P" check "$F"

python3 "$P" set "$F" US-002 in_review >/dev/null
expect "in_review opens a pending round" 0 '"round": 1'             -- python3 "$P" show "$F" US-002
expect "verdict recorded"              0 "pending: spec-reviewer, test-reviewer" -- python3 "$P" verdict "$F" US-002 code-reviewer CHANGES_REQUESTED
expect "verdict off-panel refused"     1 "not on round 1"           -- python3 "$P" verdict "$F" US-002 security-reviewer APPROVED
python3 "$P" verdict "$F" US-002 spec-reviewer APPROVED >/dev/null; python3 "$P" verdict "$F" US-002 test-reviewer APPROVED >/dev/null
python3 "$P" set "$F" US-002 in_review --only code-reviewer >/dev/null
expect "partial round carries approvals" 0 '"spec-reviewer": "carried"' -- python3 "$P" show "$F" US-002
expect "partial round re-runs the named" 0 '"code-reviewer": "pending"' -- python3 "$P" show "$F" US-002
python3 - "$F" <<'PY'
import json, sys
p = sys.argv[1] + "/stories/US-001.json"; s = json.load(open(p)); s["builtins"] = []; json.dump(s, open(p, "w"))
PY
expect "empty builtins refused"         1 "'builtins' must list"     -- python3 "$P" check "$F"
python3 - "$F" <<'PY'
import json, sys
p = sys.argv[1] + "/stories/US-001.json"; s = json.load(open(p)); s["builtins"] = ["none: plain helpers"]; json.dump(s, open(p, "w"))
PY
expect "unknown verdict refused"       1 "Unknown verdict"          -- python3 "$P" verdict "$F" US-002 spec-reviewer PASS
expect "status changes timestamped"    0 '"event": "status"'        -- python3 "$P" show "$F" US-002
expect "branch verdict needs a round"  1 "No branch review round"   -- python3 "$P" verdict "$F" branch code-reviewer APPROVED
python3 "$P" branch "$F" spec-reviewer code-reviewer >/dev/null
expect "branch verdicts recorded"      0 "panel complete"           -- sh -c "python3 '$P' verdict '$F' branch spec-reviewer APPROVED >/dev/null && python3 '$P' verdict '$F' branch code-reviewer APPROVED"
expect "approval recorded"             0 "ESCALATE \\(grade B\\)"   -- python3 "$P" approval "$F" ESCALATE B
expect "approval validates input"      1 "Usage: approval"          -- python3 "$P" approval "$F" MERGE A
expect "question set"                  0 "waiting on the user"      -- python3 "$P" ask "$F" US-002 "Which status code?"
expect "question cleared"              0 "question cleared"         -- python3 "$P" ask "$F" US-002 --clear
mkdir -p docs/features/demo-spec && printf '{"feature":"Demo","slug":"demo","branch":"feature/demo","baseBranch":"main","spec":"docs/features/demo-spec/spec.md"}\n' > "$F/feature.json"
echo x > docs/features/demo-spec/spec.md
expect "spec edits are never story scope" 0 "within scope"          -- python3 "$P" scope "$F" US-002

PF=docs/features/par; mkdir -p "$PF/stories"; cp "$F/feature.json" "$PF/"
python3 - "$PF" <<'PY'
import json, sys
f = sys.argv[1]
def mk(sid, files, deps=(), status="todo"):
    json.dump({"id": sid, "title": sid, "status": status, "dependsOn": list(deps), "files": files}, open(f"{f}/stories/{sid}.json", "w"))
mk("US-001", ["src/a/**"], status="done"); mk("US-002", ["src/b/**", "tests/b/**"], ["US-001"])
mk("US-003", ["src/c/**"], ["US-001"]); mk("US-004", ["src/b/x.ts"], ["US-001"]); mk("US-005", ["src/d/**"], ["US-002"])
PY
expect "parallel: ready, non-overlapping" 0 "^US-002"                -- python3 "$P" parallel "$PF"
expect "parallel skips overlapping scope" 1 "^0$"                   -- sh -c "python3 '$P' parallel '$PF' | grep -c US-004"
expect "parallel skips unmet deps"     1 "^0$"                       -- sh -c "python3 '$P' parallel '$PF' | grep -c US-005"
expect "parallel honors --max"         0 "^US-002$"                  -- python3 "$P" parallel "$PF" --max 1

echo "---"; echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
