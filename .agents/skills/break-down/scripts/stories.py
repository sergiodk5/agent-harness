#!/usr/bin/env python3
"""Read, validate, and update a feature's run state (.agents/runs/SLUG/: feature.json, stories/US-NNN.json).

Usage:
  stories.py check    FEATURE_DIR                      validate feature.json + all stories (exit 1 on errors)
  stories.py list     FEATURE_DIR                      one line per story: id, status, deps, title
  stories.py next     FEATURE_DIR                      next runnable story id; NONE when all done;
                                                       otherwise BLOCKED/STALLED lines and exit 1
  stories.py parallel FEATURE_DIR [--max N]            runnable stories that can run together now (deps done,
                                                       non-overlapping `files`), one id per line; default max 3
  stories.py show     FEATURE_DIR ID                   print one story as JSON
  stories.py set      FEATURE_DIR ID STATUS [--note TEXT] [--attempt] [--only REVIEWER,…]
  stories.py resume   FEATURE_DIR ID                   reset an interrupted story (in_progress/implemented/in_review) to todo
  stories.py evidence FEATURE_DIR ID AC_ID TEXT       record evidence for one acceptance criterion
  stories.py scope    FEATURE_DIR ID                   changed files (vs HEAD, incl. untracked) outside the story's `files`
  stories.py review   FEATURE_DIR ID [--risk LEVEL] [--add NAME]... [--remove NAME]...   adjust risk / review panel
  stories.py verdict  FEATURE_DIR ID|branch REVIEWER VERDICT [MODEL]   record a reviewer's verdict in the current round
  stories.py branch   FEATURE_DIR REVIEWER...          start a whole-branch review round (all pending)
  stories.py approval FEATURE_DIR APPROVE|ESCALATE GRADE   record the approver's decision
  stories.py ask      FEATURE_DIR ID TEXT | --clear     set or clear the question a story is waiting on

`set ID in_review` starts a review round with every reviewer in the panel pending (with `--only`, just those; the
others carry an earlier APPROVED forward as `carried`); every status change
and verdict is timestamped in the story's `events`.

Python 3.8+, standard library only. Writes are atomic (temp file + rename).
Globs in `files`: `*` stays within one path segment, `**` spans any number of segments.
"""
import json
import os
import re
import subprocess
import sys
import tempfile
from datetime import datetime, timezone

STATUSES = ["todo", "in_progress", "implemented", "in_review", "changes_requested", "done", "blocked"]
RUNNABLE = {"todo", "changes_requested"}
INTERRUPTED = {"in_progress", "implemented", "in_review"}
# Written by tooling during a story, never part of its scope.
SCOPE_IGNORE = (".claude/agent-memory/", ".claude/agent-memory-local/")
# Size heuristics: a story should fit one fresh agent context. Past these, reviewers and implementers
# start missing things; the numbers come from observed oversized stories (10 criteria / 10 scopes).
MAX_CRITERIA = 8
MAX_FILE_SCOPES = 8
RISKS = ["low", "medium", "high"]
BASELINE = ["spec-reviewer", "code-reviewer", "test-reviewer"]
CONDITIONAL = ["security-reviewer", "performance-reviewer", "product-reviewer", "migration-reviewer", "ui-reviewer"]
REVIEWERS = BASELINE + CONDITIONAL
ID_RE = re.compile(r"^US-\d{3,}$")
REQUIRED = {"id": str, "title": str, "story": str, "dependsOn": list, "frs": list, "outOfScope": list,
            "files": list, "exemplars": list, "builtins": list, "acceptanceCriteria": list, "status": str, "attempts": int,
            "risk": str, "reviewers": list}
FEATURE_REQUIRED = ["feature", "slug", "branch", "baseBranch", "spec"]
VERDICTS = ["APPROVED", "CHANGES_REQUESTED", "STORY_GAP"]
DECISIONS = ["APPROVE", "ESCALATE"]
GRADES = ["A", "B", "C", "D", "F"]


def die(msg, code=1):
    print(msg, file=sys.stderr)
    sys.exit(code)


def stories_dir(feature_dir):
    return os.path.join(feature_dir, "stories")


def num(story_id):
    return int(story_id.split("-")[1])


def load_all(feature_dir):
    d = stories_dir(feature_dir)
    if not os.path.isdir(d):
        die(f"No stories directory: {d}")
    out = {}
    for name in sorted(os.listdir(d)):
        if not name.endswith(".json") or not ID_RE.match(name[:-5]):
            continue
        path = os.path.join(d, name)
        try:
            with open(path) as f:
                out[name[:-5]] = json.load(f)
        except json.JSONDecodeError as e:
            die(f"{path}: invalid JSON ({e})")
    return out


def dumps(story):
    return json.dumps(story, indent=2) + "\n"


def save(feature_dir, story, name=None):
    path = os.path.join(stories_dir(feature_dir), (name or story["id"]) + ".json")
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), suffix=".tmp")
    with os.fdopen(fd, "w") as f:
        f.write(dumps(story))
    os.replace(tmp, path)


def now():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def log(story, event, **data):
    story.setdefault("events", []).append({"at": now(), "event": event, **data})


def load_feature(feature_dir):
    path = os.path.join(feature_dir, "feature.json")
    if not os.path.isfile(path):
        die(f"No feature.json in {feature_dir}")
    try:
        return json.load(open(path))
    except json.JSONDecodeError as e:
        die(f"{path}: invalid JSON ({e})")


def save_feature(feature_dir, feat):
    path = os.path.join(feature_dir, "feature.json")
    fd, tmp = tempfile.mkstemp(dir=feature_dir, suffix=".tmp")
    with os.fdopen(fd, "w") as f:
        f.write(dumps(feat))
    os.replace(tmp, path)


def get(feature_dir, story_id):
    stories = load_all(feature_dir)
    if story_id not in stories:
        die(f"Story {story_id} not found in {stories_dir(feature_dir)}")
    return stories


def normalize_story_files(feature_dir, stories):
    """Rewrite story files in the format status changes write, so later diffs show only real changes."""
    for fname, s in stories.items():
        path = os.path.join(stories_dir(feature_dir), fname + ".json")
        with open(path) as f:
            if f.read() == dumps(s):
                continue
        save(feature_dir, s, fname)
        print(f"FORMAT: {fname}.json rewritten in the canonical format")


def spec_drift(text, stories):
    """Story files and the spec's `### US-NNN: Title` sections must name the same stories."""
    out = []
    headings = {m.group(1): m.group(2).strip() for m in re.finditer(r"^###\s+(US-\d{3,}):?\s*(.*)$", text, re.M)}
    norm = lambda t: re.sub(r"\s+", " ", t).strip().lower()
    for sid, st in stories.items():
        if sid not in headings:
            out.append(f"{sid}.json: no '### {sid}' section in the spec")
        elif norm(headings[sid]) != norm(st.get("title", "")):
            out.append(f"{sid}.json: title '{st.get('title')}' differs from the spec's '{headings[sid]}'")
    for sid in sorted(set(re.findall(r"\bUS-\d{3,}\b", text)) - set(stories)):
        out.append(f"spec mentions {sid}, which has no story file (renumbered or removed?)")
    return out


def cmd_check(feature_dir):
    errors, warnings = [], []
    fpath = os.path.join(feature_dir, "feature.json")
    if not os.path.isfile(fpath):
        errors.append("feature.json missing")
    else:
        try:
            with open(fpath) as f:
                feat = json.load(f)
        except json.JSONDecodeError as e:
            die(f"{fpath}: invalid JSON ({e})")
        for k in FEATURE_REQUIRED:
            if not isinstance(feat.get(k), str) or not feat.get(k):
                errors.append(f"feature.json: '{k}' missing or empty")
        spec = feat.get("spec")
        if spec and not os.path.isfile(spec):
            warnings.append(f"feature.json: spec '{spec}' not found (paths are repo-relative)")
    stories = load_all(feature_dir)
    if not stories:
        errors.append("no stories")
    spec = feat.get("spec") if os.path.isfile(fpath) else None
    if spec and os.path.isfile(spec):
        warnings += spec_drift(open(spec).read(), stories)
    for fname, s in stories.items():
        where = f"{fname}.json"
        for k, t in REQUIRED.items():
            if not isinstance(s.get(k), t):
                errors.append(f"{where}: '{k}' missing or not {t.__name__}")
        sid = s.get("id", "")
        if not ID_RE.match(str(sid)):
            errors.append(f"{where}: id '{sid}' must look like US-001")
        elif sid != fname:
            errors.append(f"{where}: id '{sid}' doesn't match filename")
        if s.get("risk") not in RISKS:
            errors.append(f"{where}: risk '{s.get('risk')}' not in {RISKS}")
        revs = s.get("reviewers") or []
        unknown = [r for r in revs if r not in REVIEWERS]
        if unknown:
            errors.append(f"{where}: unknown reviewers {unknown}; known: {REVIEWERS}")
        missing_base = [r for r in BASELINE if r not in revs]
        if missing_base:
            errors.append(f"{where}: baseline reviewers missing {missing_base}")
        if s.get("status") not in STATUSES:
            errors.append(f"{where}: status '{s.get('status')}' not in {STATUSES}")
        for dep in s.get("dependsOn", []) or []:
            if dep not in stories:
                errors.append(f"{where}: dependsOn '{dep}' doesn't exist")
            elif ID_RE.match(str(sid)) and ID_RE.match(dep) and num(dep) >= num(sid):
                errors.append(f"{where}: depends on '{dep}', which is not an earlier story")
        acs = s.get("acceptanceCriteria") or []
        ids = [a.get("id") for a in acs if isinstance(a, dict)]
        if len(ids) != len(set(ids)):
            errors.append(f"{where}: duplicate acceptance criterion ids")
        for a in acs:
            if not isinstance(a, dict) or not a.get("id") or not a.get("text") or "evidence" not in a:
                errors.append(f"{where}: each acceptance criterion needs id, text, evidence")
        # The mandatory "lint, typecheck, and full test suite pass" criterion doesn't count as test coverage.
        texts = " ".join(a.get("text", "") for a in acs if isinstance(a, dict)
                         and not re.search(r"suite|\blint|typecheck", a.get("text", ""), re.I))
        if not re.search(r"\btests?\b|\bspecs?\b", texts, re.I):
            errors.append(f"{where}: no acceptance criterion about tests (tests are mandatory)")
        if not any(re.search(r"test|spec", g, re.I) for g in s.get("files", []) or []):
            warnings.append(f"{where}: 'files' has no test path; the implementer can't add tests")
        if not s.get("files"):
            errors.append(f"{where}: 'files' is empty")
        if len(acs) > MAX_CRITERIA or len(s.get("files", []) or []) > MAX_FILE_SCOPES:
            warnings.append(f"{where}: {len(acs)} criteria, {len(s.get('files', []) or [])} file scopes; "
                            f"consider splitting (aim for <= {MAX_CRITERIA} each: one fresh context per story)")
        builtins = s.get("builtins")
        if isinstance(builtins, list) and (not builtins or not all(isinstance(b, str) and b.strip() for b in builtins)):
            errors.append(f"{where}: 'builtins' must list the framework/library features this story uses "
                          "(each with its source), or be ['none: REASON']")
        if not s.get("exemplars"):
            warnings.append(f"{where}: no exemplars (use 'NO EXEMPLAR: reason' when none exists)")
        if s.get("status") == "done" and any(a.get("evidence") in (None, "") for a in acs if isinstance(a, dict)):
            errors.append(f"{where}: status done but some acceptance criteria have no evidence")
        for rnd in s.get("rounds", []) or []:
            bad = [v for v in rnd.get("verdicts", {}).values() if v not in ("pending", "carried") and v not in VERDICTS]
            if bad:
                errors.append(f"{where}: round {rnd.get('round')} has unknown verdicts {bad}")
    normalize_story_files(feature_dir, stories)
    for w in warnings:
        print("WARN:  " + w)
    for e in errors:
        print("ERROR: " + e)
    print(f"Result: {len(errors)} error(s), {len(warnings)} warning(s), {len(stories)} stories")
    sys.exit(1 if errors else 0)


def cmd_list(feature_dir):
    for sid, s in sorted(load_all(feature_dir).items(), key=lambda kv: num(kv[0])):
        deps = ",".join(s.get("dependsOn", [])) or "-"
        extra = ",".join(r.replace("-reviewer", "") for r in s.get("reviewers", []) if r not in BASELINE) or "-"
        print(f"{sid}  {s.get('status', '?'):<18} risk:{s.get('risk', '?'):<7} +review:{extra:<22} deps:{deps:<12} {s.get('title', '')}")


def cmd_next(feature_dir):
    stories = load_all(feature_dir)
    blocked = []
    for sid, s in sorted(stories.items(), key=lambda kv: num(kv[0])):
        if s.get("status") not in RUNNABLE:
            continue
        unmet = [d for d in s.get("dependsOn", []) if stories.get(d, {}).get("status") != "done"]
        if not unmet:
            print(sid)
            return
        blocked.append(f"BLOCKED: {sid} waits for {', '.join(unmet)}")
    stalled = [f"STALLED: {sid} is {s.get('status')}" for sid, s in sorted(stories.items(), key=lambda kv: num(kv[0]))
               if s.get("status") in INTERRUPTED or s.get("status") == "blocked"]
    if not blocked and not stalled:
        print("NONE")
        return
    print("\n".join(stalled + blocked))
    sys.exit(1)


def literal_prefix(glob):
    return re.split(r"[*?\[]", glob, maxsplit=1)[0]


def scopes_overlap(a, b):
    """Conservative: two scopes overlap when either glob's literal prefix contains the other's."""
    return any(pa.startswith(pb) or pb.startswith(pa)
               for pa in map(literal_prefix, a) for pb in map(literal_prefix, b))


def cmd_parallel(feature_dir, limit):
    stories = load_all(feature_dir)
    batch = []
    for sid, s in sorted(stories.items(), key=lambda kv: num(kv[0])):
        ready = s.get("status") in RUNNABLE and all(stories.get(d, {}).get("status") == "done" for d in s.get("dependsOn", []))
        if ready and not any(scopes_overlap(s.get("files", []), stories[o].get("files", [])) for o in batch):
            batch.append(sid)
        if len(batch) == limit:
            break
    print("\n".join(batch) if batch else "NONE")


def cmd_show(feature_dir, story_id):
    print(json.dumps(get(feature_dir, story_id)[story_id], indent=2))


def cmd_set(feature_dir, story_id, status, note=None, attempt=False, only=None):
    if status not in STATUSES:
        die(f"Unknown status '{status}'. Use one of {STATUSES}")
    stories = get(feature_dir, story_id)
    s = stories[story_id]
    if status == "done":
        missing = [a["id"] for a in s["acceptanceCriteria"] if a.get("evidence") in (None, "")]
        if missing:
            die(f"Refusing to mark {story_id} done: no evidence for {', '.join(missing)}")
    s["status"] = status
    log(s, "status", status=status)
    if status == "in_review":
        rounds = s.setdefault("rounds", [])
        last = rounds[-1]["verdicts"] if rounds else {}
        def start(r):
            if only and r not in only and last.get(r) in ("APPROVED", "carried"):
                return "carried"
            return "pending"
        rounds.append({"round": len(rounds) + 1, "verdicts": {r: start(r) for r in s.get("reviewers", [])}})
    if attempt:
        s["attempts"] = int(s.get("attempts", 0)) + 1
    if note:
        s["notes"] = (s.get("notes", "") + ("\n" if s.get("notes") else "") + note).strip()
    save(feature_dir, s)
    print(f"{story_id}: {status}" + (f" (attempts {s['attempts']})" if attempt else ""))


def cmd_resume(feature_dir, story_id):
    s = get(feature_dir, story_id)[story_id]
    if s.get("status") not in INTERRUPTED:
        die(f"{story_id} is {s.get('status')}; only {sorted(INTERRUPTED)} can be resumed")
    s["status"] = "todo"
    log(s, "status", status="todo", note="resumed")
    save(feature_dir, s)
    print(f"{story_id}: todo (resumed)")


def cmd_evidence(feature_dir, story_id, ac_id, text):
    stories = get(feature_dir, story_id)
    s = stories[story_id]
    for a in s["acceptanceCriteria"]:
        if a.get("id") == ac_id:
            a["evidence"] = text
            save(feature_dir, s)
            print(f"{story_id} {ac_id}: evidence recorded")
            return
    die(f"{story_id} has no acceptance criterion {ac_id}")


def cmd_review(feature_dir, story_id, risk=None, add=(), remove=()):
    s = get(feature_dir, story_id)[story_id]
    if risk:
        if risk not in RISKS:
            die(f"Unknown risk '{risk}'. Use one of {RISKS}")
        s["risk"] = risk
    revs = list(s.get("reviewers", []))
    for r in add:
        if r not in REVIEWERS:
            die(f"Unknown reviewer '{r}'. Use one of {REVIEWERS}")
        if r not in revs:
            revs.append(r)
    for r in remove:
        if r in BASELINE:
            die(f"Refusing to remove baseline reviewer '{r}'")
        if r in revs:
            revs.remove(r)
    s["reviewers"] = [r for r in REVIEWERS if r in revs]
    save(feature_dir, s)
    print(f"{story_id}: risk {s['risk']}, reviewers {', '.join(s['reviewers'])}")


def cmd_verdict(feature_dir, target, reviewer, verdict, model=None):
    if verdict not in VERDICTS:
        die(f"Unknown verdict '{verdict}'. Use one of {VERDICTS}")
    if target == "branch":
        feat = load_feature(feature_dir)
        rounds = feat.get("branchRounds") or die("No branch review round started (stories.py branch)")
        holder, save_it = feat, lambda: save_feature(feature_dir, feat)
    else:
        s = get(feature_dir, target)[target]
        rounds = s.get("rounds") or die(f"{target} has no review round (set it in_review first)")
        holder, save_it = s, lambda: save(feature_dir, s)
    current = rounds[-1]["verdicts"]
    if reviewer not in current:
        die(f"{reviewer} is not on round {rounds[-1]['round']}'s panel: {sorted(current)}")
    current[reviewer] = verdict
    if model:
        rounds[-1].setdefault("models", {})[reviewer] = model
    log(holder, "verdict", reviewer=reviewer, verdict=verdict, round=rounds[-1]["round"])
    save_it()
    pending = [r for r, v in current.items() if v == "pending"]
    print(f"{target} round {rounds[-1]['round']}: {reviewer} {verdict}" + (f"; pending: {', '.join(pending)}" if pending else "; panel complete"))


def cmd_branch(feature_dir, reviewers):
    unknown = [r for r in reviewers if r not in REVIEWERS]
    if unknown or not reviewers:
        die(f"Give the branch panel's reviewers; unknown: {unknown}; known: {REVIEWERS}")
    feat = load_feature(feature_dir)
    rounds = feat.setdefault("branchRounds", [])
    rounds.append({"round": len(rounds) + 1, "verdicts": {r: "pending" for r in reviewers}})
    log(feat, "branch-review", round=len(rounds))
    save_feature(feature_dir, feat)
    print(f"branch review round {len(rounds)}: {', '.join(reviewers)} pending")


def cmd_approval(feature_dir, decision, grade):
    if decision not in DECISIONS or grade not in GRADES:
        die(f"Usage: approval FEATURE_DIR {'|'.join(DECISIONS)} {'|'.join(GRADES)}")
    feat = load_feature(feature_dir)
    feat["approval"] = {"decision": decision, "grade": grade, "at": now()}
    log(feat, "approval", decision=decision, grade=grade)
    save_feature(feature_dir, feat)
    print(f"approval: {decision} (grade {grade})")


def cmd_ask(feature_dir, story_id, text):
    s = get(feature_dir, story_id)[story_id]
    if text == "--clear":
        s.pop("question", None)
        log(s, "answered")
    else:
        s["question"] = text
        log(s, "question")
    save(feature_dir, s)
    print(f"{story_id}: " + ("question cleared" if text == "--clear" else "waiting on the user"))


def glob_match(path, pattern):
    """Match with `*` inside one segment and `**` across segments (like gitignore globs)."""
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
        else:
            rx += re.escape(pattern[i]); i += 1
    return re.fullmatch(rx, path) is not None


def harness_files():
    """Files installed by agent-harness (per its manifest): harness updates are never story scope."""
    path = ".agents/harness-manifest.json"
    if not os.path.isfile(path):
        return set()
    try:
        return set(json.load(open(path)).get("files", {}).keys()) | {path}
    except (json.JSONDecodeError, AttributeError):
        return {path}


def changed_files():
    def git(*args):
        r = subprocess.run(["git", *args], capture_output=True, text=True)
        if r.returncode != 0:
            die(f"git {' '.join(args)} failed: {r.stderr.strip()}")
        return [l for l in r.stdout.splitlines() if l]
    return sorted(set(git("diff", "--name-only", "HEAD")) | set(git("ls-files", "--others", "--exclude-standard")))


def cmd_scope(feature_dir, story_id):
    s = get(feature_dir, story_id)[story_id]
    allowed = s.get("files", [])
    own = os.path.normpath(feature_dir).rstrip("/") + "/"
    spec = load_feature(feature_dir).get("spec") if os.path.isfile(os.path.join(feature_dir, "feature.json")) else None
    spec_dir = os.path.dirname(spec).rstrip("/") + "/" if spec else own
    harness = harness_files()
    outside = [f for f in changed_files()
               if not f.startswith((own, spec_dir)) and not f.startswith(SCOPE_IGNORE) and f not in harness
               and not any(glob_match(f, g) for g in allowed)]
    if outside:
        print(f"Out of scope for {story_id} (not matched by files {allowed}):")
        for f in outside:
            print("  " + f)
        sys.exit(1)
    print(f"{story_id}: all changed files are within scope")


def main(argv):
    if len(argv) < 3:
        die(__doc__, 2)
    cmd, fdir = argv[1], argv[2].rstrip("/")
    args = argv[3:]
    if cmd == "check":
        cmd_check(fdir)
    elif cmd == "list":
        cmd_list(fdir)
    elif cmd == "next":
        cmd_next(fdir)
    elif cmd == "parallel":
        limit = int(args[args.index("--max") + 1]) if "--max" in args else 3
        cmd_parallel(fdir, limit)
    elif cmd == "show" and len(args) == 1:
        cmd_show(fdir, args[0])
    elif cmd == "set" and len(args) >= 2:
        i = args.index("--note") if "--note" in args else -1
        if i >= 0 and i + 1 >= len(args):
            die("--note needs a value")
        note = args[i + 1] if i >= 0 else None
        only = args[args.index("--only") + 1].split(",") if "--only" in args and args.index("--only") + 1 < len(args) else None
        cmd_set(fdir, args[0], args[1], note=note, attempt="--attempt" in args, only=only)
    elif cmd == "resume" and len(args) == 1:
        cmd_resume(fdir, args[0])
    elif cmd == "evidence" and len(args) == 3:
        cmd_evidence(fdir, *args)
    elif cmd == "scope" and len(args) == 1:
        cmd_scope(fdir, args[0])
    elif cmd == "verdict" and len(args) in (3, 4):
        cmd_verdict(fdir, *args)
    elif cmd == "branch" and len(args) >= 1:
        cmd_branch(fdir, args)
    elif cmd == "approval" and len(args) == 2:
        cmd_approval(fdir, *args)
    elif cmd == "ask" and len(args) == 2:
        cmd_ask(fdir, *args)
    elif cmd == "review" and len(args) >= 1:
        opts = args[1:]
        def values(flag):
            return [opts[i + 1] for i, a in enumerate(opts) if a == flag and i + 1 < len(opts)]
        risk = values("--risk")
        cmd_review(fdir, args[0], risk=risk[-1] if risk else None, add=values("--add"), remove=values("--remove"))
    else:
        die(__doc__, 2)


if __name__ == "__main__":
    main(sys.argv)
