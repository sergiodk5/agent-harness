#!/usr/bin/env python3
"""Token and time statistics for the Claude Code sessions of one repository, to compare harness runs.

Usage: python3 .agents/scripts/session-stats.py [REPO_DIR] [--sessions DIR] [--since YYYY-MM-DD[THH:MM]]
  REPO_DIR    the repository the sessions ran in (default: current directory); its git log marks story boundaries
  --sessions  the transcript folder (default: ~/.claude/projects/<REPO_DIR with / and . replaced by ->)
  --since     only sessions active on or after this local date or time

Reports, per session: duration, time spent waiting for the user, main-thread calls and context size, what filled
the main thread's context, tokens per subagent type and model, and an estimate of the main-thread tokens a fresh
session after each story commit (`feat(...)`) would have used. Token counts only; no prices.
"""
import argparse
import glob
import json
import os
import re
import subprocess
from collections import defaultdict
from datetime import datetime


def ts(s):
    return datetime.fromisoformat(s.replace("Z", "+00:00"))


def lines(path):
    with open(path) as f:
        for line in f:
            try:
                yield json.loads(line)
            except json.JSONDecodeError:
                continue


def usage(path, main_only=False):
    """Assistant API calls deduplicated by message id: {id: (time, model, usage)}."""
    calls = {}
    for d in lines(path):
        m = d.get("message") or {}
        if main_only and d.get("isSidechain"):
            continue
        if d.get("type") == "assistant" and m.get("usage"):
            calls[m.get("id") or d.get("uuid")] = (ts(d["timestamp"]), m.get("model"), m["usage"])  # last chunk has final usage
    return calls


def context(u):
    return u.get("input_tokens", 0) + u.get("cache_read_input_tokens", 0) + u.get("cache_creation_input_tokens", 0)


def weight(u):
    """Input-token equivalents within one model: cache write 1.25x, cache read 0.1x, output 5x."""
    return (u.get("input_tokens", 0) + 1.25 * u.get("cache_creation_input_tokens", 0)
            + 0.1 * u.get("cache_read_input_tokens", 0) + 5 * u.get("output_tokens", 0))


def fill(path):
    """Characters that entered the main thread, by kind."""
    kinds, names = defaultdict(int), {}
    for d in lines(path):
        if d.get("isSidechain"):
            continue
        m = d.get("message") or {}
        c = m.get("content")
        if d.get("type") == "attachment":
            kinds["harness attachments"] += len(json.dumps(d.get("attachment")))
        elif d.get("type") == "user" and isinstance(c, str):
            if "<agent-message" in c[:200] or c.startswith("<task-notification"):
                kinds["subagent reports"] += len(c)
            else:
                kinds["user messages"] += len(c)
        elif isinstance(c, list):
            for x in c:
                if x.get("type") == "tool_use":
                    names[x["id"]] = x["name"]
                    kinds["tool calls written (prompts, edits)"] += len(json.dumps(x.get("input")))
                elif x.get("type") == "tool_result":
                    tool = names.get(x.get("tool_use_id"), "?")
                    kinds[f"tool results: {tool}"] += len(json.dumps(x.get("content")))
                elif x.get("type") == "text":
                    kinds["assistant text" if d.get("type") == "assistant" else "user text (skills, notes)"] += len(x["text"])
    return kinds


def story_commits(repo):
    out = subprocess.run(["git", "-C", repo, "log", "--all", "--format=%aI %s"], capture_output=True, text=True).stdout
    return sorted(ts(l.split(" ", 1)[0]) for l in out.splitlines() if re.search(r" feat\(", l))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("repo", nargs="?", default=".")
    ap.add_argument("--sessions")
    ap.add_argument("--since", help="YYYY-MM-DD or YYYY-MM-DDTHH:MM, local time")
    a = ap.parse_args()
    repo = os.path.abspath(a.repo)
    folder = a.sessions or os.path.expanduser("~/.claude/projects/" + re.sub(r"[/.]", "-", repo))
    since = datetime.fromisoformat(a.since if "T" in a.since else a.since + "T00:00:00").astimezone() if a.since else None
    commits = story_commits(repo)

    for main_path in sorted(glob.glob(f"{folder}/*.jsonl")):
        sid = os.path.basename(main_path)[:-6]
        calls = sorted(usage(main_path, main_only=True).values(), key=lambda c: c[0])
        if not calls or (since and calls[-1][0] < since):
            continue
        times = [ts(d["timestamp"]) for d in lines(main_path) if "timestamp" in d]
        waits, last = [], None
        for d in lines(main_path):
            m = d.get("message") or {}
            if d.get("isSidechain"):
                continue
            if d.get("type") == "assistant":
                last = ts(d["timestamp"])
            elif d.get("type") == "user" and isinstance(m.get("content"), str) and not m["content"].startswith("<") \
                    and "<agent-message" not in m["content"][:200] and last:
                waits.append((ts(d["timestamp"]) - last).total_seconds())
        ctx = [context(u) for _, _, u in calls]
        print(f"\n=== session {sid[:8]}  {min(times).astimezone():%Y-%m-%d %H:%M} → {max(times).astimezone():%H:%M} "
              f"({(max(times) - min(times)).total_seconds() / 3600:.1f}h, waiting for the user {sum(waits) / 60:.0f} min)")
        print(f"main thread: {len(calls)} calls; context first {ctx[0] / 1e3:.0f}k, "
              f"median {sorted(ctx)[len(ctx) // 2] / 1e3:.0f}k, max {max(ctx) / 1e3:.0f}k; summed {sum(ctx) / 1e6:.1f}M")

        # Fresh session after each story commit: context restarts at the first call's size.
        cuts = [c for c in commits if calls[0][0] <= c <= calls[-1][0]]
        fresh, i, start = 0, 0, None
        for t, _, u in calls:
            while i < len(cuts) and t > cuts[i]:
                i, start = i + 1, context(u)
            fresh += context(u) if start is None else ctx[0] + max(0, context(u) - start)
        if cuts:
            print(f"with a fresh session after each of {len(cuts)} story commits: ~{fresh / 1e6:.1f}M "
                  f"({100 * (1 - fresh / sum(ctx)):.0f}% less)")

        kinds = fill(main_path)
        total = sum(kinds.values()) or 1
        print("what filled the main thread (share of characters):")
        for k, v in sorted(kinds.items(), key=lambda kv: -kv[1])[:8]:
            print(f"  {100 * v / total:4.0f}%  {k}")

        rows = defaultdict(lambda: defaultdict(lambda: defaultdict(float)))
        count = defaultdict(int)
        for _, model, u in calls:
            r = rows["main thread"][model]
            r["calls"] += 1; r["read"] += u.get("cache_read_input_tokens", 0); r["out"] += u.get("output_tokens", 0); r["w"] += weight(u)
        for agent in glob.glob(f"{folder}/{sid}/subagents/*.jsonl"):
            meta_path = agent[:-6] + ".meta.json"
            role = json.load(open(meta_path)).get("agentType", "?") if os.path.exists(meta_path) else "?"
            count[role] += 1
            for _, model, u in usage(agent).values():
                r = rows[role][model]
                r["calls"] += 1; r["read"] += u.get("cache_read_input_tokens", 0); r["out"] += u.get("output_tokens", 0); r["w"] += weight(u)
        grand = sum(r["w"] for m in rows.values() for r in m.values()) or 1
        print(f"{'who':<22}{'runs':>5}  {'model':<18}{'calls':>6}{'cache read':>12}{'output':>9}{'share':>7}")
        for role, models in sorted(rows.items(), key=lambda kv: -sum(r["w"] for r in kv[1].values())):
            for model, r in sorted(models.items(), key=lambda kv: -kv[1]["w"]):
                print(f"{role:<22}{count.get(role, 1):>5}  {str(model).replace('claude-', '')[:18]:<18}{int(r['calls']):>6}"
                      f"{r['read'] / 1e6:>11.1f}M{r['out'] / 1e3:>8.0f}k{100 * r['w'] / grand:>6.0f}%")
    print("\nshare = input-token equivalents within a model (cache read 0.1x, write 1.25x, output 5x); "
          "models are priced differently, so compare within a model.")


if __name__ == "__main__":
    main()
