#!/usr/bin/env bash
# Wiring checks across skills, agents, scripts, and docs.
# Usage: .agents/tests/test_wiring.sh   (exit 0 = everything resolves)

set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 2

python3 - <<'PY'
import glob, json, os, re, sys

errors = []
manifest = json.load(open(".agents/harness-manifest.json")).get("files", {}) if os.path.exists(".agents/harness-manifest.json") else None
def ours(p):
    """In an installed copy, only files the harness installed are checked; other tools' skills are theirs."""
    return manifest is None or p in manifest or not p.startswith((".agents/skills/", ".claude/skills/"))

skills = {}
for p in glob.glob(".agents/skills/*/SKILL.md") + glob.glob(".claude/skills/*/SKILL.md"):
    name = p.split("/")[-2]
    text = open(p).read()
    fm = text.split("---", 2)[1] if text.startswith("---") else ""
    skills[name] = {
        "path": p,
        "text": text,
        "dmi": bool(re.search(r"^disable-model-invocation:\s*(true|yes|on|1)\s*$", fm, re.M | re.I)),
    }

agents = {}
for p in glob.glob(".claude/agents/*.md"):
    text = open(p).read()
    fm = text.split("---", 2)[1]
    name = re.search(r"^name:\s*(\S+)", fm, re.M).group(1)
    if name != os.path.basename(p)[:-3]:
        errors.append(f"{p}: name '{name}' doesn't match filename")
    block = re.search(r"^skills:\s*\n((?:\s+-\s*\S+\s*\n)+)", fm + "\n", re.M)
    preload = re.findall(r"-\s*(\S+)", block.group(1)) if block else []
    tools = re.search(r"^tools:\s*(.+)$", fm, re.M)
    agents[name] = {"path": p, "text": text, "skills": preload, "tools": tools.group(1) if tools else ""}

# 1. Agents' preloaded skills exist and are preloadable.
for a, info in agents.items():
    for s in info["skills"]:
        if s not in skills:
            errors.append(f"agent {a}: preloads missing skill '{s}'")
        elif skills[s]["dmi"]:
            errors.append(f"agent {a}: preloads '{s}', which has disable-model-invocation (can't be preloaded)")

# 2. "call the Skill tool with X" targets exist and are model-invocable.
for s, info in skills.items():
    if not ours(info["path"]):
        continue
    for target in re.findall(r'[Cc]all the Skill tool (?:twice, )?(?:with|for) "([a-z0-9-]+)"', info["text"]):
        if target not in skills:
            errors.append(f"skill {s}: calls missing skill '{target}'")
        elif skills[target]["dmi"]:
            errors.append(f"skill {s}: calls user-invoked skill '{target}' (only the user can run it)")

# 3. Reviewer names used by stories.py and the review policy are real agents.
src = open(".agents/skills/break-down/scripts/stories.py").read()
names = re.findall(r'"([a-z]+-reviewer)"', src)
policy = open(".agents/skills/implement-story/reference/review-policy.md").read()
names += re.findall(r"`([a-z-]+-(?:reviewer|runner)|implementer|researcher)`", policy)
for n in sorted(set(names)):
    if n not in agents:
        errors.append(f"reviewer/agent '{n}' referenced but .claude/agents/{n}.md is missing")

# 4. Read-only agents don't get Edit, and get Write only to produce their report file
#    (memory adds write tools implicitly; that's fine).
for a, info in agents.items():
    if not re.search(r"never edit", info["text"], re.I):
        continue
    if re.search(r"\bEdit\b", info["tools"]):
        errors.append(f"agent {a}: described as read-only but tools include Edit")
    if re.search(r"\bWrite\b", info["tools"]) and not re.search(r"report file", info["text"]):
        errors.append(f"agent {a}: read-only with Write, but no report-file exception stated")

# 5. Repo paths referenced in skills, agents, AGENTS.md, and docs exist.
# Paths that exist only in repos the harness is installed into, never in the harness itself.
TARGET_ONLY = {".agents/harness-manifest.json", ".claude/generators.json"}
HARNESS_ONLY = {".agents/MAINTAINING.md"}
path_re = re.compile(r"`((?:\.agents|\.claude|docs)/[A-Za-z0-9_./-]+\.(?:md|py|sh|json|yaml))`")
sources = [i["path"] for i in skills.values()] + [i["path"] for i in agents.values()] + ["AGENTS.md"]
sources += glob.glob(".agents/skills/*/reference/*.md") + glob.glob("docs/**/*.md", recursive=True)
for p in filter(ours, sources):
    for ref in path_re.findall(open(p).read()):
        if any(x in ref for x in ("SLUG", "NNN", "<", "*", "NAME", "TOPIC")) or "/stack/" in ref:
            continue
        if ref in TARGET_ONLY or ref in HARNESS_ONLY or ref.startswith(".agents/runs/"):
            continue
        if not os.path.exists(ref):
            errors.append(f"{p}: references missing path {ref}")

# 6. Every shared skill is linked for Claude Code.
for p in glob.glob(".agents/skills/*/"):
    n = p.rstrip("/").split("/")[-1]
    if not os.path.exists(f".claude/skills/{n}"):
        errors.append(f"skill {n}: not linked into .claude/skills (run .agents/sync-skill-links.sh)")

for e in errors:
    print("ERROR: " + e)
print(f"Wiring: {len(skills)} skills, {len(agents)} agents, {len(errors)} error(s)")
sys.exit(1 if errors else 0)
PY
