# glyph

**Unicode normalized before identity checks — the look-alike-name bypass proven blocked both ways in CI.**

Two strings can look identical, or be the "same" name, yet differ byte for byte:
fullwidth `ａdmin` vs `admin`, a composed vs decomposed accent, a ligature.
A reserved-name or uniqueness check that compares the *raw* input lets an
attacker register a look-alike that slips past — then collides with the real
identity later. `glyph` canonicalizes (NFKC + casefold) before comparing, and
proves both directions on every push.

```
is_reserved_unsafe("ａdmin", {admin})   ─► not reserved (bypass)   → BYPASS (the risk)
is_reserved_safe(  "ａdmin", {admin})   ─► reserved                 → BLOCKED (canon "admin")
is_reserved_safe(  "ADMIN"/"Admin", …)  ─► reserved                 → BLOCKED (case-folded)
is_reserved_safe(  "alice", {admin})    ─► not reserved             → ALLOWED (genuinely different)
canonical(NFC "josé") == canonical(NFD "josé")                      → same identity
```

## How it works

[`glyph.py`](glyph.py):

- **`canonical(name)`** — `unicodedata.normalize("NFKC", name).casefold()`. NFKC
  folds compatibility look-alikes (fullwidth, ligatures, many styled letters)
  into their plain forms; `casefold` handles case aggressively. Comparing
  canonical forms means `ａdmin`, `ADMIN` and `admin` are one identity.
- **`is_reserved_safe`** — canonicalizes the input *and* the reserved set, then
  compares. A look-alike that collapses to a reserved name is caught; an
  unrelated name is not falsely blocked.
- **`is_reserved_unsafe`** — a naive lowercase compare, included only to
  demonstrate the bypass in the tests.

## Run it

Requires Docker.

```bash
bash tests/run_unicode.sh
```

Expected tail:

```
 glyph unicode normalization: 10 passed, 0 failed
```

## Layout

```
glyph.py            canonical (NFKC + casefold) + is_reserved_safe + is_reserved_unsafe (the demo)
tests/test_glyph.py the two-way proof (look-alike bypass demonstrated, then caught; distinct names allowed)
tests/run_unicode.sh runs it in a pinned Python image
.github/workflows/  CI: the Unicode-normalization proof + shellcheck
```

## Limits (what this does and does not prove)

- **Normalize once, consistently, everywhere identity is decided.** Registration,
  login, uniqueness and reserved-name checks must all compare the *same*
  canonical form, and ideally store it. Normalizing in one place and not another
  reopens the gap.
- **NFKC is for identifiers, not for everything.** Do **not** NFKC-normalize
  passwords or secrets before hashing in a way that changes them inconsistently;
  if you normalize passwords, standards (e.g. PRECIS) suggest NFC — pick one and
  apply it at set and verify alike.
- **Confusables are a bigger set than NFKC folds.** Cross-script homoglyphs
  (Cyrillic `а` vs Latin `a`) look identical but do **not** collapse under NFKC;
  defending display-name spoofing needs a confusables/skeleton check (Unicode
  TR39) and/or a single-script policy on top of this.
- **`is_reserved_unsafe` is a teaching device** that must never ship.

## License

MIT — see [LICENSE](LICENSE).
