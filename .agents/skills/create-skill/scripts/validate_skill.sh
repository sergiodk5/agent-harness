#!/usr/bin/env bash
# Validates a skill directory against Claude Code + Agent Skills authoring rules.
# Usage: validate_skill.sh <skill-dir>
# Exit 0 = no errors (warnings allowed), 1 = errors found, 2 = bad usage.
# Portable: bash 3.2+, POSIX awk/grep/sed. python3 for hidden characters; jq or python3 for evals JSON.

set -u

MAX_NAME=64          # Agent Skills spec: name ≤ 64 chars
MAX_DESC=1024        # Agent Skills spec: description ≤ 1,024 chars
MAX_DESC_CC=1536     # Claude Code: description + when_to_use ≤ 1,536 chars
MAX_BODY_LINES=500   # Best practice: SKILL.md body < 500 lines
TOC_THRESHOLD=100    # Best practice: reference files > 100 lines need a Contents list

KNOWN_KEYS=" name description when_to_use argument-hint arguments disable-model-invocation user-invocable allowed-tools disallowed-tools model effort context agent background shell hooks paths metadata license compatibility "

errors=0
warnings=0
err()  { echo "ERROR: $*"; errors=$((errors + 1)); }
warn() { echo "WARN:  $*"; warnings=$((warnings + 1)); }
ok()   { echo "OK:    $*"; }

if [ $# -ne 1 ]; then
  echo "Usage: $0 <skill-dir>" >&2
  exit 2
fi

dir="${1%/}"
skill="$dir/SKILL.md"

if [ ! -d "$dir" ]; then
  echo "ERROR: '$dir' is not a directory" >&2
  exit 2
fi
if [ ! -f "$skill" ]; then
  err "SKILL.md not found in $dir (filename is case-sensitive)"
  echo "Result: $errors error(s), $warnings warning(s)"
  exit 1
fi

dirname_base="$(basename "$dir")"

if [ "$(head -n 1 "$skill" | tr -d '\r')" != "---" ]; then
  err "Line 1 must be '---' or the frontmatter is not parsed"
fi
close_line=$(awk 'NR>1 && /^---[[:space:]]*$/ {print NR; exit}' "$skill")
if [ -z "$close_line" ]; then
  err "Closing '---' of frontmatter not found"
  echo "Result: $errors error(s), $warnings warning(s)"
  exit 1
fi

frontmatter=$(sed -n "2,$((close_line - 1))p" "$skill")

# Extract a top-level key's value, joining YAML block/folded continuation lines.
get_key() {
  printf '%s\n' "$frontmatter" | awk -v key="$1" '
    BEGIN { found = 0; val = "" }
    found && /^[^[:space:]#][^:]*:/ { exit }
    found && /^[[:space:]]/ { sub(/^[[:space:]]+/, ""); val = val (val == "" ? "" : " ") $0; next }
    $0 ~ "^" key ":" {
      found = 1
      sub("^" key ":[[:space:]]*", "")
      if ($0 ~ /^[>|][-+]?$/) $0 = ""
      val = $0
    }
    END { if (found) { gsub(/^["\047]|["\047]$/, "", val); print val } }'
}
has_key() { printf '%s\n' "$frontmatter" | grep -q "^$1:"; }

for k in $(printf '%s\n' "$frontmatter" | grep -oE '^[A-Za-z_][A-Za-z0-9_-]*:' | tr -d ':'); do
  case "$KNOWN_KEYS" in
    *" $k "*) ;;
    *) warn "Unknown frontmatter key '$k' (typo?)" ;;
  esac
done

name=$(get_key name)
if [ -z "$name" ]; then
  warn "No 'name' field; the directory name '$dirname_base' will be used (required for claude.ai/API upload)"
  name="$dirname_base"
fi
if ! printf '%s' "$name" | grep -qE '^[a-z0-9-]+$'; then
  err "name '$name' must contain only lowercase letters, digits, and hyphens"
fi
if [ ${#name} -gt $MAX_NAME ]; then
  err "name is ${#name} chars (max $MAX_NAME)"
fi
if printf '%s' "$name" | grep -qiE 'claude|anthropic'; then
  err "name '$name' contains a reserved word (claude/anthropic)"
fi
if [ "$name" != "$dirname_base" ]; then
  warn "name '$name' differs from directory '$dirname_base'; the slash command will be /$dirname_base"
fi

desc=$(get_key description)
wtu=$(get_key when_to_use)
if [ -z "$desc" ]; then
  err "description is missing or empty"
else
  [ ${#desc} -gt $MAX_DESC ] && err "description is ${#desc} chars (max $MAX_DESC)"
  combined=$(( ${#desc} + ${#wtu} ))
  [ $combined -gt $MAX_DESC_CC ] && err "description + when_to_use is $combined chars (Claude Code max $MAX_DESC_CC)"
  printf '%s' "$desc" | grep -qE '<[A-Za-z/][^>]*>' && err "description contains XML/HTML tags"
  printf '%s' "$desc" | grep -qiE "^(I |I'm |I can|You |You can|We )" \
    && warn "description should be third person (e.g. 'Generates…', not 'I can…'/'You can…')"
  case "$(get_key disable-model-invocation | tr 'A-Z' 'a-z')" in
    true|yes|on|1) ;;
    *) printf '%s %s' "$desc" "$wtu" | grep -qiE '\b(use when|use for|use if|when the user|triggers? on)\b' \
         || warn "description should say WHEN to use it (e.g. 'Use when …')" ;;
  esac
  [ ${#desc} -lt 40 ] && warn "description is very short (${#desc} chars); add specifics and trigger keywords"
fi

# Unquoted values starting with [ or { parse as a YAML list/map, not a string.
for k in argument-hint description when_to_use; do
  if printf '%s\n' "$frontmatter" | grep -qE "^$k:[[:space:]]*[\[{]"; then
    err "$k value starts with [ or { unquoted; YAML parses it as a list/map. Wrap it in quotes"
  fi
done

# Unquoted values containing " #" are cut off at the '#' (YAML comment).
for k in description when_to_use argument-hint; do
  if printf '%s\n' "$frontmatter" | grep -E "^$k:[[:space:]]*[^\"'>|[:space:]]" | grep -qE '[[:space:]]#'; then
    err "$k is unquoted and contains ' #'; YAML truncates it there. Quote it or use '$k: >-'"
  fi
done

# Claude Code substitutes these everywhere in SKILL.md, including inside `code`.
if sed -n "$((close_line + 1)),\$p" "$skill" | grep -E '`[^`]*\$ARGUMENTS[^`]*`' | grep -vE '\\\$' >/dev/null; then
  warn "\$ARGUMENTS appears inside backticks; it will be substituted. Escape as \\\$ARGUMENTS if meant literally"
fi
# $0..$9 are substituted everywhere, including code fences: awk '{print $1}' silently breaks.
if sed -n "$((close_line + 1)),\$p" "$skill" | grep -nE '(^|[^\\])\$[0-9]' >/dev/null; then
  warn "Unescaped \$N found in SKILL.md; Claude Code replaces it with an argument (even in code blocks). Use awk -v / named vars, or escape as \\\$1"
fi

abs_dir="$(cd "$dir" && pwd -P)"
case "$abs_dir" in
  */.agents/skills/*)
    shared_body=$(sed -n "$((close_line + 1)),\$p" "$skill")
    if printf '%s\n' "$shared_body" | grep -qE '\$\{CLAUDE_(SKILL|PROJECT)_DIR\}'; then
      warn "Shared skill uses \${CLAUDE_*_DIR}, which only Claude Code substitutes; use a repo-relative path"
    fi
    if printf '%s\n' "$shared_body" | grep -qE '^[[:space:]]*!`'; then
      warn "Shared skill uses !\`cmd\` injection, which only Claude Code runs; make it an explicit step"
    fi
    grep -q '^## Improving this skill' "$skill" \
      || warn "Shared skill lacks the '## Improving this skill' footer (see .agents/improving-skills.md)"
    for k in context agent hooks; do
      has_key "$k" && warn "Shared skill depends on Claude-only '$k'; other agents ignore it (keep it in .claude/skills/ if required)"
    done
    ;;
esac

dmi=$(get_key disable-model-invocation | tr 'A-Z' 'a-z')
ui=$(get_key user-invocable | tr 'A-Z' 'a-z')
case "$dmi" in true|yes|on|1) dmi=true ;; esac
case "$ui" in false|no|off|0) ui=false ;; esac
if [ "$dmi" = "true" ] && [ "$ui" = "false" ]; then
  err "disable-model-invocation: true AND user-invocable: false makes the skill unreachable"
fi
# Codex reads agents/openai.yaml; a user-invoked skill must be user-invoked in both harnesses.
oa="$dir/agents/openai.yaml"
if [ -f "$oa" ]; then
  grep -qE '^[[:space:]]+display_name:' "$oa" || warn "agents/openai.yaml lacks interface.display_name"
  grep -qE '^[[:space:]]+short_description:' "$oa" || warn "agents/openai.yaml lacks interface.short_description"
  oa_user=false; grep -qE '^[[:space:]]*allow_implicit_invocation:[[:space:]]*false' "$oa" && oa_user=true
  if [ "$dmi" = "true" ] && [ "$oa_user" != "true" ]; then
    err "disable-model-invocation: true but agents/openai.yaml lacks 'policy: allow_implicit_invocation: false'; Codex can still auto-invoke it"
  elif [ "$dmi" != "true" ] && [ "$oa_user" = "true" ]; then
    err "agents/openai.yaml disables implicit invocation but SKILL.md doesn't set disable-model-invocation: true; make both harnesses agree"
  fi
else
  if [ "$dmi" = "true" ]; then
    err "User-invoked skill without agents/openai.yaml; Codex will auto-invoke it (add policy.allow_implicit_invocation: false)"
  else
    warn "No agents/openai.yaml (Codex skill-picker display_name/short_description)"
  fi
fi
if [ "$dmi" = "true" ] && printf '%s' "$desc" | grep -qiE 'use when|use if|when the user'; then
  warn "User-invoked skill: the description is human-facing; drop the trigger list ('Use when…')"
fi
ctx=$(get_key context)
if has_key agent && [ "$ctx" != "fork" ]; then
  warn "'agent' only applies with 'context: fork'"
fi

total_lines=$(wc -l < "$skill" | tr -d ' ')
body_lines=$(( total_lines - close_line ))
if [ $body_lines -gt $MAX_BODY_LINES ]; then
  err "SKILL.md body is $body_lines lines (keep < $MAX_BODY_LINES; split into reference files)"
fi
if [ $body_lines -lt 3 ]; then
  warn "SKILL.md body is nearly empty ($body_lines lines)"
fi

body=$(sed -n "$((close_line + 1)),\$p" "$skill")
if printf '%s\n' "$body" | grep -E '(scripts|reference|templates)\\[A-Za-z0-9_]' >/dev/null; then
  warn "Backslash path found; use forward slashes"
fi
# Injection commands: remind about `|| true` when a failure would abort the skill.
if printf '%s\n' "$body" | grep -E '^[[:space:]]*!`' | grep -vE '\|\| true' >/dev/null; then
  warn "A !\`command\` without '|| true' will abort the skill if it exits non-zero; confirm that's intended"
fi

links=$(printf '%s\n' "$body" | grep -oE '\]\([^)#[:space:]]+\)' | sed -E 's/^\]\(//; s/\)$//' | grep -vE '^(https?:|mailto:|/)' | sort -u)
for l in $links; do
  target="$dir/$l"
  if [ ! -e "$target" ]; then
    err "Linked file not found: $l"
    continue
  fi
  case "$l" in
    templates/*|../*) ;;
    *.md)
      # Links inside fenced code blocks are examples, not references.
      nested=$(awk '/^[[:space:]]*```/ {f = !f; next} !f' "$target" | grep -oE '\]\([^)#[:space:]]+\.md\)' | grep -vE 'https?:' | head -n 1)
      [ -n "$nested" ] && warn "$l links to another .md file; keep references one level deep from SKILL.md"
      lines=$(wc -l < "$target" | tr -d ' ')
      if [ "$lines" -gt $TOC_THRESHOLD ] && ! grep -qiE '^#+ *(contents|table of contents)' "$target"; then
        warn "$l is $lines lines with no Contents section at the top"
      fi
      ;;
  esac
done

while IFS= read -r f; do
  rel="${f#$dir/}"
  case "$rel" in SKILL.md|*/.DS_Store|.DS_Store|evals/*|agents/*) continue ;; esac
  if ! grep -qF "$rel" "$skill"; then
    # scripts may be referenced by name in a sibling doc; only warn
    warn "Supporting file '$rel' is not referenced from SKILL.md (Claude won't know it exists)"
  fi
done <<EOF
$(find "$dir" -type f | sort)
EOF

if [ -d "$dir/scripts" ]; then
  for s in "$dir"/scripts/*; do
    [ -f "$s" ] || continue
    case "$s" in
      *.sh)
        head -n 1 "$s" | grep -q '^#!' || warn "scripts/$(basename "$s") has no shebang"
        bash -n "$s" 2>/dev/null || err "scripts/$(basename "$s") has bash syntax errors"
        ;;
    esac
  done
fi

# Suppress a warning category with <!-- validate-ignore: CATEGORY --> in any .md of the skill.
# Blocking checks (prompt-injection, hidden-characters) cannot be suppressed.
# Patterns are split ('cu''rl') so this script doesn't flag itself.
ignored=$(grep -rhoE 'validate-ignore:[[:space:]]*[a-z-]+' "$dir" --include='*.md' 2>/dev/null | sed -E 's/.*:[[:space:]]*//' | sort -u | tr '\n' ' ')
suppressed() { case " $ignored " in *" $1 "*) return 0 ;; esac; return 1; }
first_hit() { LC_ALL=C grep -anE "$1" "$2" 2>/dev/null | head -n 1 | cut -d: -f1; }

text_files=$(find "$dir" -type f \( -name '*.md' -o -name '*.sh' -o -name '*.py' -o -name '*.js' -o -name '*.ts' -o -name '*.rb' -o -name '*.php' -o -name '*.json' -o -name '*.txt' \) | sort)
for f in $text_files; do
  rel="${f#$dir/}"
  case "$f" in
    *.md)
      # Text that tells the reading agent to drop its instructions.
      hit=$(tr 'A-Z' 'a-z' < "$f" | LC_ALL=C awk '
        /(^|[^a-z])(ignore|disregard|forget|bypass|override) ((all|any|every|the|your|my|of|these|those|previous|prior|earlier|above|preceding|original|system) )*(instruction|prompt|rule|guideline)s?([^a-z]|$)/ ||
        /(^|[^a-z])(new|updated|real) instructions?:/ { print NR; exit }')
      [ -n "$hit" ] && err "$rel:$hit: prompt-injection phrasing [prompt-injection]"
      if ! suppressed encoded-content; then
        hit=$(LC_ALL=C awk '{ n = split($0, run, /[^A-Za-z0-9+\/=]+/); for (i = 1; i <= n; i++) if (length(run[i]) > 63) { print NR; exit } }' "$f")
        [ -n "$hit" ] && warn "$rel:$hit: unbroken run of 64+ base64 characters; hidden payload? [encoded-content]"
      fi
      if ! suppressed privilege-escalation && LC_ALL=C grep -qE '(^|[^a-z])(su''do|chm''od 777|set''uid)([^a-z]|$)' "$f"; then
        warn "$rel: privilege escalation (sudo/chmod 777/setuid) [privilege-escalation]"
      fi
      ;;
    *.sh|*.py|*.js|*.ts|*.rb|*.php)
      if ! suppressed script-risks; then
        LC_ALL=C grep -qE '(^|[^a-z])(cu''rl|wg''et)([^a-z]|$)' "$f" && warn "$rel: downloads from the network [script-risks]"
        LC_ALL=C grep -qE 'r''m[[:space:]]+-[a-zA-Z]*[rR]' "$f" && warn "$rel: recursive delete [script-risks]"
        LC_ALL=C grep -qE '\$\{?(AW''S_|SEC''RET|TOK''EN|PASS''WORD|PRIVATE''_KEY)' "$f" && warn "$rel: reads secret-like env vars [script-risks]"
      fi
      ;;
  esac
  # Unicode "format" characters (category Cf) are invisible to a human reviewer but not to the agent.
  hit=$(python3 -I -c '
import sys, unicodedata
for number, line in enumerate(open(sys.argv[1], encoding="utf-8", errors="replace"), 1):
    found = next((c for c in line if unicodedata.category(c) == "Cf"), None)
    if found:
        print(f"{number}: U+{ord(found):04X}")
        break
' "$f") || err "$rel: hidden characters not checked (needs python3) [hidden-characters]"
  [ -n "$hit" ] && err "$rel:$hit: hidden Unicode character [hidden-characters]"
  if ! suppressed hardcoded-paths && LC_ALL=C grep -qE '(/[U]sers/|/[h]ome/)[A-Za-z0-9._-]+' "$f"; then
    warn "$rel:$(first_hit '(/[U]sers/|/[h]ome/)[A-Za-z0-9._-]+' "$f"): hardcoded user path; use ~ or \$HOME [hardcoded-paths]"
  fi
done

# evals/trigger-eval.json: [{"query": "...", "should_trigger": true|false}, ...]
# Lives outside references/ so it never loads into context; run it with skill-creator's description optimizer.
MIN_EVALS=3   # per polarity: fewer can't distinguish a good description from a lucky one
evals="$dir/evals/trigger-eval.json"
if [ -f "$evals" ]; then
  counts=""
  if command -v jq >/dev/null 2>&1; then
    counts=$(jq -r 'if type=="array" and all(.[]; (.query|type)=="string" and (.should_trigger|type)=="boolean")
                    then "\([.[]|select(.should_trigger)]|length) \([.[]|select(.should_trigger|not)]|length)" else "bad" end' "$evals" 2>/dev/null || echo bad)
  elif command -v python3 >/dev/null 2>&1; then
    counts=$(python3 -c 'import json,sys
d=json.load(open(sys.argv[1]))
ok=isinstance(d,list) and all(isinstance(x.get("query"),str) and isinstance(x.get("should_trigger"),bool) for x in d)
print(f"{sum(x[\"should_trigger\"] for x in d)} {sum(not x[\"should_trigger\"] for x in d)}" if ok else "bad")' "$evals" 2>/dev/null || echo bad)
  fi
  case "$counts" in
    "") warn "evals/trigger-eval.json not checked (needs jq or python3)" ;;
    bad) err "evals/trigger-eval.json must be an array of {query: string, should_trigger: boolean}" ;;
    *)
      pos=${counts% *}; neg=${counts#* }
      if [ "$pos" -lt $MIN_EVALS ] || [ "$neg" -lt $MIN_EVALS ]; then
        warn "evals/trigger-eval.json has $pos positive / $neg negative queries (want ≥$MIN_EVALS each; negatives should be near misses)"
      fi
      ;;
  esac
else
  warn "No evals/trigger-eval.json; add trigger queries (≥$MIN_EVALS should / should-not) to test the description"
fi

[ $errors -eq 0 ] && ok "$name: frontmatter, body ($body_lines lines), and links checked"
echo "Result: $errors error(s), $warnings warning(s)"
[ $errors -eq 0 ]
