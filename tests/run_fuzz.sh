#!/usr/bin/env bash
# splinter memory-safety proof: fuzz a toy parser with libFuzzer + AddressSanitizer
# two ways. The parser has one planted stack-buffer-overflow; the fixed variant
# is bounds-checked.
#   src/parse.c        -> the fuzzer MUST find a crash (ASAN report)
#   src/parse_fixed.c  -> a bounded run MUST stay clean
#
# Runs inside the pinned clang image.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
CFLAGS=(-g -O1 "-fsanitize=fuzzer,address")
BUDGET=(-runs=2000000 -max_total_time=30 -seed=1)
WORK="$(mktemp -d)"

PASS=0; FAIL=0
echo "== building fuzzers (clang, libFuzzer + ASan) =="
clang "${CFLAGS[@]}" src/parse.c       fuzz/fuzz_parse.c -o "$WORK/fuzz_vuln"
clang "${CFLAGS[@]}" src/parse_fixed.c fuzz/fuzz_parse.c -o "$WORK/fuzz_fixed"

echo
echo "== vulnerable parser (a crash MUST be found) =="
if ( cd "$WORK" && ./fuzz_vuln "${BUDGET[@]}" ) >"$WORK/vuln.log" 2>&1; then
  echo "  FAIL: no crash found in the vulnerable parser"; FAIL=$((FAIL+1))
else
  if grep -qiE "stack-buffer-overflow|AddressSanitizer" "$WORK/vuln.log"; then
    echo "  PASS: ASan caught the overflow"
    grep -iE "ERROR: AddressSanitizer|overflows this variable|SUMMARY" "$WORK/vuln.log" | sed 's/^/        /' | head -3
    PASS=$((PASS+1))
  else
    echo "  FAIL: fuzzer exited non-zero but no ASan report found"; FAIL=$((FAIL+1))
  fi
fi

echo
echo "== fixed parser (a bounded run MUST stay clean) =="
if ( cd "$WORK" && ./fuzz_fixed -runs=1000000 -max_total_time=20 -seed=1 ) >"$WORK/fixed.log" 2>&1; then
  echo "  PASS: no crash after the bounded run"; PASS=$((PASS+1))
else
  echo "  FAIL: the fixed parser still crashed"; tail -5 "$WORK/fixed.log" | sed 's/^/        /'; FAIL=$((FAIL+1))
fi

rm -rf "$WORK"
echo
echo "=============================================="
echo " splinter fuzz: ${PASS} passed, ${FAIL} failed"
echo "=============================================="
[[ "$FAIL" -eq 0 ]]
