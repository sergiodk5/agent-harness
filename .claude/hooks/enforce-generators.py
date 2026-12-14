#!/usr/bin/env python3
"""PreToolUse (Write | Bash): files the project's CLI generates must be created by that CLI.

Blocks (exit 2, reason on stderr) when a NEW file matching a generator pattern would be created:
  - Write to a path that doesn't exist yet
  - Bash that writes one by hand: `> path`, `>> path`, `tee path`, `touch path`, `cp … path`
Editing an existing (generated) file is always allowed, and so is running the generator itself.

Patterns: .claude/hooks/generators.json (harness defaults) merged with .claude/generators.json
(project additions/overrides, same shape). A framework applies when its detect markers match.
"""
import json
import os
import re
import sys

PROJECT = os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
HERE = os.path.dirname(os.path.abspath(__file__))


def glob_match(path, pattern):
    """`*` stays in one path segment, `**` spans segments, `[..]` is a character class."""
    rx, i = "", 0
    while i < len(pattern):
        if pattern.startswith("**/", i):
            rx += "(?:.*/)?"; i += 3
        elif pattern.startswith("**", i):
            rx += ".*"; i += 2
        elif pattern[i] == "*":
            rx += "[^/]*"; i += 1
        elif pattern[i] == "?":
            rx += "[^/]"; i += 1
        elif pattern[i] == "[":
            j = pattern.find("]", i)
            rx += pattern[i:j + 1]; i = j + 1
        else:
            rx += re.escape(pattern[i]); i += 1
    return re.fullmatch(rx, path) is not None


def load_config():
    config = {}
    for path in (os.path.join(HERE, "generators.json"), os.path.join(PROJECT, ".claude", "generators.json")):
        if os.path.isfile(path):
            try:
                for name, entry in json.load(open(path)).items():
                    if not name.startswith("_"):
                        config[name] = entry
            except (json.JSONDecodeError, AttributeError):
                print(f"enforce-generators: invalid JSON in {path}", file=sys.stderr)
    return config


def package_deps():
    pj = os.path.join(PROJECT, "package.json")
    if not os.path.isfile(pj):
        return set()
    try:
        data = json.load(open(pj))
    except json.JSONDecodeError:
        return set()
    deps = set()
    for key in ("dependencies", "devDependencies", "peerDependencies"):
        deps |= set((data.get(key) or {}).keys())
    return deps


def active_rules():
    deps = package_deps()
    rules = []
    for name, entry in load_config().items():
        detect = entry.get("detect", {})
        on = any(os.path.exists(os.path.join(PROJECT, f)) for f in detect.get("files", [])) \
            or any(d in deps for d in detect.get("packageDeps", []))
        if on:
            for r in entry.get("rules", []):
                rules.append((name, entry.get("help", ""), r["glob"], r["command"]))
    return rules


def absolute(path):
    return os.path.normpath(os.path.join(PROJECT, path) if not os.path.isabs(path) else path)


def rel(path):
    """Path relative to the project, or to the worktree it sits in under .claude/worktrees/."""
    root = os.path.normpath(PROJECT)
    p = absolute(path)
    if not p.startswith(root + os.sep):
        return None
    r = os.path.relpath(p, root)
    parts = r.split(os.sep)
    return os.sep.join(parts[3:]) if parts[:2] == [".claude", "worktrees"] and len(parts) > 3 else r


def check(path):
    """Return a block message if creating `path` by hand is forbidden."""
    r = rel(path)
    if r is None or os.path.exists(absolute(path)):
        return None
    matches = [rule for rule in active_rules() if glob_match(r, rule[2])]
    if matches:
        name, helpcmd, pattern, command = max(matches, key=lambda rule: len(re.sub(r"[*?]", "", rule[2])))
        return (f"Blocked: {r} is a file the {name} CLI generates. Create it with:\n  {command}\n"
                f"then edit the generated file. See `{helpcmd}` for options. "
                f"(Rule: .claude/rules/generators.md; patterns: .claude/hooks/generators.json)")
    return None


def bash_targets(cmd):
    """Paths a shell command would create by hand (best effort)."""
    targets = re.findall(r"(?:^|[^0-9&<>])>>?\s*['\"]?([^\s'\";&|<>]+)", cmd)
    targets += re.findall(r"\btee\s+(?:-a\s+)?['\"]?([^\s'\";&|]+)", cmd)
    for m in re.finditer(r"\btouch\s+([^;&|]+)", cmd):
        targets += [t for t in m.group(1).split() if not t.startswith("-")]
    for m in re.finditer(r"\bcp\s+(?:-[a-zA-Z]+\s+)*([^;&|]+)", cmd):
        parts = [t for t in m.group(1).split() if not t.startswith("-")]
        if len(parts) >= 2:
            targets.append(parts[-1])
    return [t for t in targets if t not in ("/dev/null", "&1", "&2")]


def main():
    try:
        data = json.load(sys.stdin)
    except json.JSONDecodeError:
        return 0
    tool, inp = data.get("tool_name", ""), data.get("tool_input", {}) or {}
    paths = []
    if tool == "Write":
        paths = [inp.get("file_path", "")]
    elif tool == "Bash":
        paths = bash_targets(inp.get("command", ""))
    for p in paths:
        msg = p and check(p)
        if msg:
            print(msg, file=sys.stderr)
            return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
