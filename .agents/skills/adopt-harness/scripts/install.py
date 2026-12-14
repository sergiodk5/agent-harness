#!/usr/bin/env python3
"""Install agent-harness into a target repository.

Usage:
  install.py TARGET [--dry-run] [--update] [--stack auto|node|rails|none]

Source = the agent-harness repo this script lives in. Nothing is ever deleted.
  NEW       copied (file didn't exist)
  SAME      identical already
  UPDATED   replaced with the current harness version (only with --update): a harness-owned file,
            or any file still unmodified since the harness installed it
  OUTDATED  unmodified since install but the harness has a newer version; run with --update
  CONFLICT  edited locally and differs from the harness; left untouched for a manual merge
  MERGED    .claude/settings.json: permissions and hooks unioned
  APPENDED  .gitignore: missing lines added
  STAGED    AGENTS.md/CLAUDE.md exist without harness content: harness version written next to them as *.harness.md
  FRAMEWORK a skill the framework's tooling owns (e.g. listed in boost.json): not installed, theirs is used
  KEPT      AGENTS.md/CLAUDE.md already adopted: left alone (compare with the harness template if it gained sections)

Harness-owned (always refreshed by --update): .agents/skills, .agents/tests, .agents/scripts, .agents/*.sh, .agents/*.md,
.claude/agents, .claude/hooks, docs/*-workflow.md (the workflow guides).
Project-owned (.claude/rules, best-practice docs, AGENTS.md, CLAUDE.md): refreshed by --update only while
unmodified; once edited locally they are never overwritten.

"Unmodified" is decided by .agents/harness-manifest.json in the target, which records the SHA-256 of every
file the harness wrote (commit it). Files with no manifest entry (installs before the manifest existed)
count as unmodified when they match any version in the harness's git history.
Exit 0 = done (conflicts are reported, not errors); 2 = bad usage.
"""
import datetime
import filecmp
import hashlib
import json
import os
import shutil
import subprocess
import sys

SRC = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
OWNED = [".agents/skills", ".agents/tests", ".agents/scripts", ".agents/sync-skill-links.sh", ".agents/improving-skills.md",
         ".agents/THIRD_PARTY_NOTICES.md", ".claude/agents", ".claude/hooks"]
PROJECT = [".claude/rules"]
STACK_DOCS = {"node": "docs/node", "rails": "docs/rails", "laravel": "docs/laravel"}
GITIGNORE = [".agents/runs/", ".claude/settings.local.json", "CLAUDE.local.md", ".claude/agent-memory-local/", ".DS_Store",
             ".env", ".env.*", "!.env.example", "*.log", "__pycache__/", ".claude/worktrees/"]
SKIP_NAMES = {".DS_Store", "__pycache__"}

MANIFEST = ".agents/harness-manifest.json"
results = []
manifest_old = {}   # rel -> sha256 recorded at the previous install
manifest_new = {}   # rel -> sha256 of what the target holds for harness files after this run
_history = {}


def sha(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def git_src(*args):
    r = subprocess.run(["git", "-C", SRC, *args], capture_output=True)
    return r.stdout if r.returncode == 0 else None


def history_hashes(rel):
    """SHA-256 of every version of `rel` in the harness's git history."""
    if rel not in _history:
        hashes = set()
        log = git_src("log", "--format=%H", "--", rel)
        for commit in (log or b"").decode().split():
            blob = git_src("show", f"{commit}:{rel}")
            if blob is not None:
                hashes.add(hashlib.sha256(blob).hexdigest())
        _history[rel] = hashes
    return _history[rel]


def unmodified(rel, dst_hash):
    if rel in manifest_old:
        return manifest_old[rel] == dst_hash
    return dst_hash in history_hashes(rel)


def note(kind, path):
    results.append((kind, path))


def is_workflow_guide(rel):
    """Workflow guides document the harness itself, so they update with it."""
    return rel.startswith("docs" + os.sep) and rel.count(os.sep) == 1 and rel.endswith("-workflow.md")


# Markers that show AGENTS.md / CLAUDE.md were already adopted (merged by hand after the first install).
ADOPTED = {"AGENTS.md": ("## Feature workflow", ".agents/skills"), "CLAUDE.md": ("@AGENTS.md",)}


def read(path):
    return open(path, errors="ignore").read() if os.path.isfile(path) else ""


def detect_stack(target):
    """Backend stacks; package.json counts as node only when it isn't the frontend of a PHP or Ruby app."""
    stacks = []
    if "rails" in read(os.path.join(target, "Gemfile")):
        stacks.append("rails")
    if os.path.isfile(os.path.join(target, "artisan")) or "laravel/framework" in read(os.path.join(target, "composer.json")):
        stacks.append("laravel")
    backend = stacks or os.path.isfile(os.path.join(target, "composer.json")) or os.path.isfile(os.path.join(target, "Gemfile"))
    if os.path.isfile(os.path.join(target, "package.json")) and not backend:
        stacks.append("node")
    return stacks


def framework_skills(target):
    """Skills the framework's own agent tooling installs and updates (Laravel Boost lists them in boost.json)."""
    try:
        return set(json.load(open(os.path.join(target, "boost.json"))).get("skills", []))
    except (OSError, json.JSONDecodeError, AttributeError):
        return set()


def files_under(rel):
    base = os.path.join(SRC, rel)
    if os.path.isfile(base):
        yield rel
        return
    for dirpath, dirnames, filenames in os.walk(base):
        dirnames[:] = [d for d in dirnames if d not in SKIP_NAMES]
        for f in filenames:
            if f not in SKIP_NAMES and not f.endswith(".pyc"):
                yield os.path.relpath(os.path.join(dirpath, f), SRC)


def copy(rel, target, dry, update, owned):
    src, dst = os.path.join(SRC, rel), os.path.join(target, rel)
    src_hash = sha(src)
    if os.path.exists(dst):
        dst_hash = sha(dst)
        if dst_hash == src_hash:
            manifest_new[rel] = src_hash
            note("SAME", rel)
            return
        pristine = unmodified(rel, dst_hash)
        if update and (owned or pristine):
            if not dry:
                shutil.copy2(src, dst)
            manifest_new[rel] = src_hash
            note("UPDATED", rel if pristine else rel + " (local edits replaced)")
        elif pristine:
            manifest_new[rel] = dst_hash
            note("OUTDATED", rel)
        else:
            if rel in manifest_old:
                manifest_new[rel] = manifest_old[rel]
            note("CONFLICT", rel)
        return
    if not dry:
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy2(src, dst)
    manifest_new[rel] = src_hash
    note("NEW", rel)


def merge_settings(target, dry):
    rel = ".claude/settings.json"
    src = json.load(open(os.path.join(SRC, rel)))
    dst_path = os.path.join(target, rel)
    if not os.path.exists(dst_path):
        if not dry:
            os.makedirs(os.path.dirname(dst_path), exist_ok=True)
            shutil.copy2(os.path.join(SRC, rel), dst_path)
        note("NEW", rel)
        return
    try:
        dst = json.load(open(dst_path))
    except json.JSONDecodeError:
        note("CONFLICT", rel + " (invalid JSON in target)")
        return
    before = json.dumps(dst, sort_keys=True)
    perms = dst.setdefault("permissions", {})
    for key, values in src.get("permissions", {}).items():
        lst = perms.setdefault(key, [])
        for v in values:
            if v not in lst:
                lst.append(v)
    hooks = dst.setdefault("hooks", {})
    for event, entries in src.get("hooks", {}).items():
        existing = hooks.setdefault(event, [])
        have = {h.get("command") for e in existing for h in e.get("hooks", [])}
        for entry in entries:
            if all(h.get("command") not in have for h in entry.get("hooks", [])):
                existing.append(entry)
    if json.dumps(dst, sort_keys=True) == before:
        note("SAME", rel)
        return
    if not dry:
        with open(dst_path, "w") as f:
            json.dump(dst, f, indent=2)
            f.write("\n")
    note("MERGED", rel)


def append_gitignore(target, dry):
    path = os.path.join(target, ".gitignore")
    lines = open(path).read().splitlines() if os.path.exists(path) else []
    missing = [l for l in GITIGNORE if l not in lines]
    if not missing:
        note("SAME", ".gitignore")
        return
    if not dry:
        with open(path, "a") as f:
            if lines and lines[-1] != "":
                f.write("\n")
            f.write("# agent-harness\n" + "\n".join(missing) + "\n")
    note("APPENDED", ".gitignore (" + ", ".join(missing) + ")")


def stage_instructions(target, dry, update):
    for rel in ("AGENTS.md", "CLAUDE.md"):
        src, dst = os.path.join(SRC, rel), os.path.join(target, rel)
        if not os.path.exists(dst) or filecmp.cmp(src, dst, shallow=False) or unmodified(rel, sha(dst)):
            copy(rel, target, dry, update, owned=False)
        elif any(m in open(dst, errors="ignore").read() for m in ADOPTED[rel]):
            note("KEPT", f"{rel} (already adopted; compare with the harness {rel} if it gained sections)")
        else:
            staged = rel[:-3] + ".harness.md"
            if not dry:
                shutil.copy2(src, os.path.join(target, staged))
            note("STAGED", f"{rel} exists; harness version at {staged} (merge by hand, then delete it)")


def write_manifest(target):
    files = dict(manifest_old)
    files.update(manifest_new)
    commit = (git_src("rev-parse", "HEAD") or b"").decode().strip() or None
    data = {"harness_commit": commit, "updated": datetime.date.today().isoformat(),
            "files": dict(sorted(files.items()))}
    path = os.path.join(target, MANIFEST)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        json.dump(data, f, indent=2)
        f.write("\n")


def main(argv):
    args = [a for a in argv[1:] if not a.startswith("--")]
    flags = [a for a in argv[1:] if a.startswith("--")]
    if len(args) < 1:
        print(__doc__, file=sys.stderr)
        sys.exit(2)
    stack_opt = "auto"
    if "--stack" in argv:
        i = argv.index("--stack")
        if i + 1 >= len(argv):
            print("--stack needs a value", file=sys.stderr)
            sys.exit(2)
        stack_opt = argv[i + 1]
        args = [a for a in args if a != stack_opt]
    target = os.path.abspath(args[0])
    dry, update = "--dry-run" in flags, "--update" in flags
    if not os.path.isdir(os.path.join(target, ".git")):
        print(f"{target} is not the root of a git repository", file=sys.stderr)
        sys.exit(2)
    if os.path.samefile(target, SRC):
        print("Target is the agent-harness repo itself", file=sys.stderr)
        sys.exit(2)

    mpath = os.path.join(target, MANIFEST)
    if os.path.exists(mpath):
        try:
            manifest_old.update(json.load(open(mpath)).get("files", {}))
        except (json.JSONDecodeError, AttributeError):
            print(f"WARN: {MANIFEST} is invalid; falling back to git history", file=sys.stderr)

    stacks = detect_stack(target) if stack_opt == "auto" else ([] if stack_opt == "none" else [stack_opt])
    foreign = framework_skills(target)
    for area in OWNED:
        for rel in files_under(area):
            parts = rel.split(os.sep)
            if parts[:2] == [".agents", "skills"] and parts[2] in foreign:
                if ("FRAMEWORK", f".agents/skills/{parts[2]} (owned by the framework's tooling, boost.json)") not in results:
                    note("FRAMEWORK", f".agents/skills/{parts[2]} (owned by the framework's tooling, boost.json)")
                continue
            copy(rel, target, dry, update, owned=True)
    for area in PROJECT:
        for rel in files_under(area):
            copy(rel, target, dry, update, owned=False)
    for rel in files_under("docs"):
        parts = rel.split(os.sep)
        sub = parts[1] if len(parts) > 2 else None
        if sub and sub not in stacks:
            continue
        copy(rel, target, dry, update, owned=is_workflow_guide(rel))
    merge_settings(target, dry)
    append_gitignore(target, dry)
    stage_instructions(target, dry, update)
    if not dry:
        write_manifest(target)

    order = ["CONFLICT", "STAGED", "FRAMEWORK", "OUTDATED", "NEW", "UPDATED", "MERGED", "APPENDED", "KEPT", "SAME"]
    counts = {k: sum(1 for r in results if r[0] == k) for k in order}
    for kind in order:
        if kind == "SAME" or kind == "NEW":
            continue
        for k, rel in results:
            if k == kind:
                print(f"{kind:<9} {rel}")
    print(f"{'(dry run) ' if dry else ''}stacks: {', '.join(stacks) or 'none'}; "
          + ", ".join(f"{k.lower()} {v}" for k, v in counts.items() if v))
    if not dry:
        print("Next: run .agents/sync-skill-links.sh in the target to link skills for Claude Code.")


if __name__ == "__main__":
    main(sys.argv)
