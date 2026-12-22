#!/usr/bin/env python3
"""Schreibt game-version.json: Stand (Commit) und Prüfsummen aller Spieldateien.
Die Apps vergleichen diese Datei und laden nur geänderte Dateien nach."""
import hashlib, json, os, subprocess, sys
PATHS = ["index.html", "vendor", "news"]
out = sys.argv[1] if len(sys.argv) > 1 else "game-version.json"
git = lambda *a: subprocess.check_output(["git", *a], text=True).strip()
commit, stamp = git("log", "-1", "--format=%H %ct", "--", *PATHS).split()
files = {}
for rel in git("-c", "core.quotepath=off", "ls-files", "--", *PATHS).splitlines():
    data = open(rel, "rb").read()
    files[rel] = {"sha256": hashlib.sha256(data).hexdigest(), "size": len(data)}
assert "index.html" in files
os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
with open(out, "w") as f:
    json.dump({"build": int(stamp), "commit": commit, "files": files}, f, indent=1, sort_keys=True)
    f.write("\n")
print(out, commit, len(files), "Dateien")
