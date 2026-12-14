#!/usr/bin/env bash
# Links shared skills from .agents/skills/ (canonical, read by Codex and other agents)
# into .claude/skills/ (read by Claude Code) as relative symlinks.
#
# Usage: .agents/sync-skill-links.sh [--check]
#   (no flag)  create missing links, remove stale links that point into .agents/skills
#   --check    report problems and exit 1 without changing anything (for pre-commit/CI)
#
# Real directories in .claude/skills/ are Claude-only skills or overrides and are left alone.

set -u

root="$(cd "$(dirname "$0")/.." && pwd)"
src="$root/.agents/skills"
dst="$root/.claude/skills"
check=0
[ "${1:-}" = "--check" ] && check=1

problems=0
report() { echo "$1"; problems=$((problems + 1)); }

mkdir -p "$dst" 2>/dev/null || true

# Missing or wrong links for every shared skill.
for dir in "$src"/*/; do
  [ -f "$dir/SKILL.md" ] || continue
  name="$(basename "$dir")"
  link="$dst/$name"
  want="../../.agents/skills/$name"

  if [ -L "$link" ]; then
    [ "$(readlink "$link")" = "$want" ] && continue
    if [ $check -eq 1 ]; then report "WRONG TARGET: .claude/skills/$name -> $(readlink "$link") (want $want)"; continue; fi
    rm "$link" && ln -s "$want" "$link" && echo "fixed:   .claude/skills/$name"
  elif [ -e "$link" ]; then
    echo "skip:    .claude/skills/$name is a real directory (Claude-only override)"
  else
    if [ $check -eq 1 ]; then report "MISSING: .claude/skills/$name"; continue; fi
    ln -s "$want" "$link" && echo "linked:  .claude/skills/$name -> $want"
  fi
done

# Stale links: point into .agents/skills but the target is gone.
for link in "$dst"/*; do
  [ -L "$link" ] || continue
  case "$(readlink "$link")" in
    ../../.agents/skills/*)
      [ -e "$link" ] && continue
      if [ $check -eq 1 ]; then report "STALE: .claude/skills/$(basename "$link") (target removed)"; continue; fi
      rm "$link" && echo "removed: .claude/skills/$(basename "$link") (stale)"
      ;;
  esac
done

# Text stubs instead of symlinks (git checkout without symlink support, e.g. Windows).
for f in "$dst"/*; do
  [ -f "$f" ] && [ ! -L "$f" ] && report "STUB: .claude/skills/$(basename "$f") is a file, not a symlink (enable git core.symlinks)"
done

if [ $check -eq 1 ]; then
  [ $problems -eq 0 ] && echo "OK: skill links in sync" || echo "Run .agents/sync-skill-links.sh to fix."
  [ $problems -eq 0 ]
fi
