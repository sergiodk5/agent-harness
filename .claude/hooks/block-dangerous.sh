#!/usr/bin/env bash
# PreToolUse (Bash): block catastrophic commands. Exit 2 = block; stderr is sent back to Claude.
# Fails closed: without jq the command can't be inspected, so it is blocked.

if ! command -v jq >/dev/null 2>&1; then
  echo "Blocked: block-dangerous.sh needs jq to inspect commands. Install jq." >&2
  exit 2
fi
cmd=$(jq -r '.tool_input.command // ""')

# Recursive delete of filesystem root or home: rm -rf / | rm -r -f / | rm -rf /* | rm -rf ~ | rm -rf "$HOME"
if printf '%s' "$cmd" | grep -qE 'rm[[:space:]]+(-[a-zA-Z]+[[:space:]]+)*-[a-zA-Z]*[rR]' \
  && printf '%s' "$cmd" | grep -qE 'rm[[:space:]].*[[:space:]]["'"'"']?(/|/\*|~|~/|~/\*|\$HOME|\$\{HOME\}|\$HOME/\*)["'"'"']?([[:space:]]|$)'; then
  echo "Blocked: recursive delete of root or home directory." >&2
  exit 2
fi

# Force-push to main/master.
if printf '%s' "$cmd" | grep -qE 'git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+push'; then
  forced=false
  printf '%s' "$cmd" | grep -qE '(--force|--force-with-lease|[[:space:]]-f)([[:space:]]|$)' && forced=true
  # '+' refspec: git push origin +main, +HEAD:main, +HEAD:refs/heads/master
  if printf '%s' "$cmd" | grep -qE '[[:space:]]\+([^[:space:]]*:)?(refs/heads/)?(main|master)([[:space:]]|$)'; then
    echo "Blocked: force-push to main/master. Ask the user to run it manually if intended." >&2
    exit 2
  fi
  if [ "$forced" = true ]; then
    # Explicit main/master target, or no refspec while main/master is checked out.
    if printf '%s' "$cmd" | grep -qE '(^|[[:space:]:])(main|master)([[:space:]]|$)'; then
      echo "Blocked: force-push to main/master. Ask the user to run it manually if intended." >&2
      exit 2
    fi
    args=$(printf '%s' "$cmd" | sed -E 's/.*git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+push//' | tr ' ' '\n' | grep -vE '^(-|$)')
    if [ "$(printf '%s\n' "$args" | grep -c .)" -le 1 ]; then
      branch=$(git branch --show-current 2>/dev/null)
      case "$branch" in main|master)
        echo "Blocked: force-push while on $branch. Ask the user to run it manually if intended." >&2
        exit 2 ;;
      esac
    fi
  fi
fi

exit 0
