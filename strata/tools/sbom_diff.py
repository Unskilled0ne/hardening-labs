#!/usr/bin/env python3
"""Diff two Syft SBOMs and report what changed between them.

Usage: sbom_diff.py OLD.sbom.json NEW.sbom.json
Prints added / removed / version-changed packages and exits 0. Stdlib only.
"""
from __future__ import annotations

import json
import sys


def load(path: str) -> dict[str, str]:
    with open(path, encoding="utf-8") as fh:
        doc = json.load(fh)
    pkgs: dict[str, str] = {}
    for a in doc.get("artifacts", []):
        pkgs[a["name"].lower()] = a.get("version", "")
    return pkgs


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        print("usage: sbom_diff.py OLD.sbom.json NEW.sbom.json", file=sys.stderr)
        return 2
    old, new = load(argv[1]), load(argv[2])

    added = sorted(set(new) - set(old))
    removed = sorted(set(old) - set(new))
    changed = sorted(n for n in set(old) & set(new) if old[n] != new[n])

    print("# SBOM diff")
    for n in added:
        print(f"+ added    {n} {new[n]}")
    for n in removed:
        print(f"- removed  {n} {old[n]}")
    for n in changed:
        print(f"~ changed  {n} {old[n]} -> {new[n]}")
    if not (added or removed or changed):
        print("  (no package changes)")
    print(f"# {len(added)} added, {len(removed)} removed, {len(changed)} changed")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
