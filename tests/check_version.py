#!/usr/bin/env python3
"""Fail when a change reaches users' files but `version` in plugin.json does not go up.

Usage: check_version.py BASE    compares the commit BASE with HEAD
"""
import json
import re
import subprocess
import sys

MANIFEST = ".claude-plugin/plugin.json"
# What users get from the plugin. Tests, evals and docs need no new version.
SHIPPED = ["skills", "agents", "commands", "hooks", MANIFEST]


def git(*args):
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True).stdout


def version(commit):
    """The version at a commit as numbers, or None if the manifest has none."""
    value = json.loads(git("show", f"{commit}:{MANIFEST}")).get("version")
    if value is None:
        return None
    if not re.fullmatch(r"\d+\.\d+\.\d+", str(value)):
        sys.exit(f"FAIL: version {value!r} in {MANIFEST} is not like 1.2.3")
    return tuple(int(part) for part in value.split("."))


def show(v):
    return ".".join(map(str, v)) if v else "none"


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    base = sys.argv[1]
    old, new = version(base), version("HEAD")
    changed = git("diff", "--name-only", base, "HEAD", "--",
                  *(f":/{path}" for path in SHIPPED)).splitlines()
    if old is None:
        print(f"ok: the base has no version (now: {show(new)})")
    elif new is None or new < old:
        sys.exit(f"FAIL: version in {MANIFEST} went from {show(old)} to {show(new)}")
    elif changed and new == old:
        sys.exit(f"FAIL: raise version in {MANIFEST} (still {show(old)}), or users will not get:\n  "
                 + "\n  ".join(changed))
    else:
        print(f"ok: version {show(old)} -> {show(new)}, {len(changed)} shipped file(s) changed")


if __name__ == "__main__":
    main()
