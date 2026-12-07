#!/usr/bin/env python3
"""Apply an OpenVEX document to a Grype result, suppressing findings a VEX
statement marks as not affected (or already fixed).

Usage: vex_apply.py GRYPE.json VEX.json
Prints the active findings and the suppressed ones (with their justification),
then a summary. Exits non-zero if any CRITICAL/HIGH finding remains active, so
it can gate CI. Stdlib only.

A finding is suppressed when a VEX statement:
  * names the finding's vulnerability (by its primary id or a related CVE), and
  * either names no product, or names a product/subcomponent whose @id matches
    the finding's package PURL, and
  * has status "not_affected" or "fixed".
This is a deliberately small, auditable VEX consumer; scanners such as Grype
also consume VEX natively (see README).
"""
from __future__ import annotations

import json
import sys

SUPPRESS_STATUSES = {"not_affected", "fixed"}
GATE_SEVERITIES = {"Critical", "High"}


def _ids(match: dict) -> set[str]:
    ids = {match["vulnerability"]["id"]}
    for rel in match.get("relatedVulnerabilities", []) or []:
        if rel.get("id"):
            ids.add(rel["id"])
    return ids


def _product_ids(stmt: dict) -> set[str]:
    out: set[str] = set()
    for p in stmt.get("products", []) or []:
        if p.get("@id"):
            out.add(p["@id"])
        for sub in p.get("subcomponents", []) or []:
            if sub.get("@id"):
                out.add(sub["@id"])
    return out


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        print("usage: vex_apply.py GRYPE.json VEX.json", file=sys.stderr)
        return 2
    with open(argv[1], encoding="utf-8") as fh:
        grype = json.load(fh)
    with open(argv[2], encoding="utf-8") as fh:
        vex = json.load(fh)

    statements = vex.get("statements", [])

    active, suppressed = [], []
    for m in grype.get("matches", []):
        purl = m.get("artifact", {}).get("purl", "")
        ids = _ids(m)
        hit = None
        for s in statements:
            if s.get("status") not in SUPPRESS_STATUSES:
                continue
            if s.get("vulnerability", {}).get("name") not in ids:
                continue
            prods = _product_ids(s)
            if prods and purl not in prods:
                continue
            hit = s
            break
        row = {
            "id": m["vulnerability"]["id"],
            "severity": m["vulnerability"].get("severity", "Unknown"),
            "pkg": f'{m["artifact"]["name"]}@{m["artifact"]["version"]}',
        }
        if hit:
            row["status"] = hit["status"]
            row["justification"] = hit.get("justification", "")
            suppressed.append(row)
        else:
            active.append(row)

    print("# active findings")
    for r in active:
        print(f"  {r['severity']:<8} {r['id']}  {r['pkg']}")
    if not active:
        print("  (none)")
    print("# suppressed by VEX")
    for r in suppressed:
        print(f"  {r['severity']:<8} {r['id']}  {r['pkg']}  [{r['status']}: {r['justification']}]")
    if not suppressed:
        print("  (none)")

    gated = [r for r in active if r["severity"] in GATE_SEVERITIES]
    print(f"# {len(active)} active ({len(gated)} high/critical), {len(suppressed)} suppressed")
    return 1 if gated else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
