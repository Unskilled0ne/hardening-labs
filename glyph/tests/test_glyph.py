#!/usr/bin/env python3
"""Two-way proof for glyph: Unicode look-alikes bypass a naive reserved-name
check and are caught by canonical comparison; distinct names are not falsely
blocked."""
import importlib.util
import os
import sys
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("glyph", os.path.join(HERE, "..", "glyph.py"))
g = importlib.util.module_from_spec(spec)
spec.loader.exec_module(g)

RESERVED = {"admin", "root"}

passed = failed = 0


def check(name, cond, detail=""):
    global passed, failed
    if cond:
        print(f"  PASS: {name}"); passed += 1
    else:
        print(f"  FAIL: {name} {detail}"); failed += 1


def main():
    fullwidth = "ａdmin"       # fullwidth 'a' + 'dmin' -> NFKC 'admin'
    ligature = "ﬄne_root"     # not reserved; sanity that we don't over-block

    # 1) The attack is real: a fullwidth look-alike passes the naive check.
    check("the attack is real: fullwidth look-alike bypasses the naive reserved check",
          g.is_reserved_unsafe(fullwidth, RESERVED) is False)

    # 2) Canonical comparison catches it.
    check("safe check blocks the fullwidth look-alike of 'admin'",
          g.is_reserved_safe(fullwidth, RESERVED) is True)
    check("the look-alike really canonicalizes to 'admin'", g.canonical(fullwidth) == "admin")

    # 3) Case variants are blocked by the safe check.
    for variant in ["ADMIN", "Admin", "aDmIn", "ROOT"]:
        check(f"safe check blocks case variant {variant!r}", g.is_reserved_safe(variant, RESERVED) is True)

    # 4) A genuinely different name is NOT falsely blocked.
    check("safe check allows an unrelated name", g.is_reserved_safe("alice", RESERVED) is False)
    check("safe check allows a ligature name that does not collapse to a reserved one",
          g.is_reserved_safe(ligature, RESERVED) is False)

    # 5) Two encodings of the same accented name canonicalize equal.
    composed = unicodedata.normalize("NFC", "josé")
    decomposed = unicodedata.normalize("NFD", "josé")
    check("different encodings of the same name share a canonical form",
          composed != decomposed and g.canonical(composed) == g.canonical(decomposed))

    print()
    print("=" * 46)
    print(f" glyph unicode normalization: {passed} passed, {failed} failed")
    print("=" * 46)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
