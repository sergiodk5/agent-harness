#!/usr/bin/env python3
"""Live, read-only dashboard for feature runs in .agents/runs/.

Usage: python3 .agents/scripts/dashboard.py [--port N] [--no-open]
Serves dashboard.html plus /api/state (every run's feature, stories, rounds, approval, backlog)
and /api/file?path=… (text of files under .agents/runs/ or docs/features/ only). It never writes.
"""
import argparse
import json
import os
import subprocess
import sys
import webbrowser
from datetime import datetime, timezone
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

HERE = os.path.dirname(os.path.abspath(__file__))
READABLE = (".agents/runs/", "docs/features/")


def repo_root():
    r = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else os.getcwd()


def load(path):
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, json.JSONDecodeError) as e:
        return {"error": f"{os.path.basename(path)}: {e}"}


def run_state(root, slug):
    run = os.path.join(root, ".agents", "runs", slug)
    feature = load(os.path.join(run, "feature.json"))
    stories_dir = os.path.join(run, "stories")
    stories = [load(os.path.join(stories_dir, n)) for n in sorted(os.listdir(stories_dir))
               if n.endswith(".json")] if os.path.isdir(stories_dir) else []
    reviews_dir = os.path.join(run, "reviews")
    reviews = sorted(os.listdir(reviews_dir)) if os.path.isdir(reviews_dir) else []
    report_verdicts = {}
    for name in reviews:
        try:
            with open(os.path.join(reviews_dir, name)) as f:
                first = f.readline().strip()
        except OSError:
            continue
        if first.startswith("VERDICT:"):
            report_verdicts[name] = first.split(":", 1)[1].strip().split()[0]
    screenshots_dir = os.path.join(run, "screenshots")
    screenshots = sorted(os.listdir(screenshots_dir)) if os.path.isdir(screenshots_dir) else []
    changed = max((os.path.getmtime(os.path.join(d, f)) for d, _, fs in os.walk(run) for f in fs), default=0)
    return {"slug": slug, "feature": feature, "stories": stories, "reviews": reviews, "reportVerdicts": report_verdicts,
            "screenshots": screenshots, "changedAt": changed}


def state(root):
    runs_dir = os.path.join(root, ".agents", "runs")
    slugs = [n for n in os.listdir(runs_dir)
             if os.path.isfile(os.path.join(runs_dir, n, "feature.json"))] if os.path.isdir(runs_dir) else []
    runs = sorted((run_state(root, s) for s in slugs), key=lambda r: -r["changedAt"])
    backlog = os.path.join(runs_dir, "backlog.md")
    return {"now": datetime.now(timezone.utc).isoformat(timespec="seconds"), "repo": os.path.basename(root),
            "runs": runs, "backlog": open(backlog).read() if os.path.isfile(backlog) else None}


def handler(root):
    class Handler(SimpleHTTPRequestHandler):
        def log_message(self, *args):
            pass

        def send(self, code, body, ctype):
            data = body.encode() if isinstance(body, str) else body
            self.send_response(code)
            self.send_header("Content-Type", ctype)
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(data)

        def do_GET(self):
            url = urlparse(self.path)
            if url.path in ("/", "/index.html"):
                with open(os.path.join(HERE, "dashboard.html"), "rb") as f:
                    return self.send(200, f.read(), "text/html; charset=utf-8")
            if url.path == "/api/state":
                return self.send(200, json.dumps(state(root)), "application/json")
            if url.path == "/api/file":
                rel = os.path.normpath(parse_qs(url.query).get("path", [""])[0])
                full = os.path.realpath(os.path.join(root, rel))
                allowed = any(full.startswith(os.path.realpath(os.path.join(root, p)) + os.sep) for p in READABLE)
                if not allowed or not os.path.isfile(full):
                    return self.send(404, "not found", "text/plain")
                ctype = "image/png" if full.endswith(".png") else "text/plain; charset=utf-8"
                with open(full, "rb") as f:
                    return self.send(200, f.read(), ctype)
            self.send(404, "not found", "text/plain")
    return Handler


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=8765)
    ap.add_argument("--no-open", action="store_true")
    a = ap.parse_args()
    root = repo_root()
    server = ThreadingHTTPServer(("127.0.0.1", a.port), handler(root))
    url = f"http://127.0.0.1:{server.server_address[1]}/"
    print(f"Dashboard for {os.path.basename(root)}: {url}  (Ctrl+C to stop)", flush=True)
    if not a.no_open:
        webbrowser.open(url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        sys.exit(0)


if __name__ == "__main__":
    main()
