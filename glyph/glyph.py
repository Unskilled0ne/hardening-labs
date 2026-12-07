#!/usr/bin/env python3
"""glyph - normalize Unicode before making an identity/security decision.

Two strings can look identical, or be the "same" name, yet differ byte for byte:
fullwidth "ａdmin" vs "admin", a composed vs decomposed accent, a ligature
"ﬁle" vs "file". If a reserved-name or uniqueness check compares the raw
input, an attacker registers a look-alike that slips past the check but collides
with the real identity later. The fix is to canonicalize (NFKC + casefold)
*before* comparing.

  * canonical(name)                 - NFKC-normalized, casefolded form.
  * is_reserved_safe(name, reserved) - compares canonical forms. Use this.
  * is_reserved_unsafe(name, reserved) - naive lowercase compare; included ONLY
        to demonstrate the bypass in the tests.
"""
from __future__ import annotations

import unicodedata


def canonical(name: str) -> str:
    """NFKC-normalize then casefold - the form to compare identities on."""
    return unicodedata.normalize("NFKC", name).casefold()


def is_reserved_unsafe(name: str, reserved: set[str]) -> bool:
    """DO NOT USE. Compares a lowercased raw string, so look-alikes slip past."""
    return name.lower() in reserved


def is_reserved_safe(name: str, reserved: set[str]) -> bool:
    """Compare canonical forms, so look-alikes that collapse to a reserved name
    are caught."""
    canon_reserved = {canonical(r) for r in reserved}
    return canonical(name) in canon_reserved


if __name__ == "__main__":
    import sys
    name = sys.argv[1] if len(sys.argv) > 1 else "admin"
    print("canonical:", repr(canonical(name)), "reserved:", is_reserved_safe(name, {"admin", "root"}))
