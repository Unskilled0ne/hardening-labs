# splinter

**Coverage-guided fuzzing that finds a planted memory bug and proves the fix holds — in CI.**

`splinter` fuzzes a toy length-prefixed parser with **libFuzzer + AddressSanitizer**
and proves the loop both ways on two versions of the same function:

- [`src/parse.c`](src/parse.c) — one planted **stack-buffer-overflow** (no bounds check)
- [`src/parse_fixed.c`](src/parse_fixed.c) — the bounds-checked fix

The gate must **find a crash in the vulnerable parser and stay clean on the
fixed one.** CI runs it on every push.

```
vulnerable parser  ─► libFuzzer + ASan ─► stack-buffer-overflow found → FAIL (as intended)
fixed parser       ─► libFuzzer + ASan ─► 1,000,000 runs, no crash     → PASS
```

A fuzzing harness that never finds the known bug is not exercising the code; one
that flags the fixed code is a false alarm. `splinter` shows the harness does
both correctly.

## The bug

```c
unsigned char len = data[0];
char buf[16];
memcpy(buf, data + 1, len);   // overflow when len > 16
```

The fixed version clamps `len` to both the available input and `sizeof(buf)`
before the copy. AddressSanitizer reports the overflow with the offending
variable and offset; libFuzzer writes the crashing input as a `crash-*`
artifact.

## Run it

Requires Docker.

```bash
docker run --rm -v "$PWD":/w -w /w \
  silkeh/clang@sha256:f5ce959d91f059acf5a4b3f1c19f46713c4b2881c7d7cd1d5143ca1d1412277f \
  bash tests/run_fuzz.sh
```

Expected tail:

```
 splinter fuzz: 2 passed, 0 failed
```

## Layout

```
src/parse.c         the parser with a planted stack-buffer-overflow
src/parse_fixed.c   the bounds-checked fix
fuzz/fuzz_parse.c   the libFuzzer entry point (LLVMFuzzerTestOneInput)
tests/run_fuzz.sh   the two-way proof (bug must be found, fix must hold)
.github/workflows/  CI: the fuzz proof (pinned clang container) + shellcheck
```

## Limits (what this does and does not prove)

- **"Fix holds" means a bounded run found nothing, not a proof of correctness.**
  The fixed parser survives one million iterations under ASan; that is strong
  evidence against this bug class, not a guarantee the function is free of all
  defects. Fuzzing shows the presence of bugs, not their absence.
- **The budget is tuned for a fast, deterministic CI run** (fixed seed, capped
  runs/time). The planted overflow is found in milliseconds; real campaigns run
  far longer, with a seed corpus and a dictionary, to reach deeper states.
- **ASan + libFuzzer catch memory-safety and crash bugs**, not logic errors that
  neither crash nor corrupt memory; those need differential or property testing.
- **The parser is a minimal fixture** chosen to exercise the harness, not a real
  file format.

## License

MIT — see [LICENSE](LICENSE).
