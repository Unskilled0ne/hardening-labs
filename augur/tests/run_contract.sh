#!/usr/bin/env bash
# augur contract gate: fuzz each API against its own OpenAPI schema with
# Schemathesis and assert the contract holds. Two apps differ only in whether
# they honour their spec:
#   api.vulnerable.app  -> Schemathesis MUST find violations (gate fails)
#   api.clean.app       -> Schemathesis MUST pass (gate holds)
#
# Schemathesis loads each app in-process (ASGI), so the proof is deterministic
# and needs no running server.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1

ST=(schemathesis run --checks all --experimental=openapi-3.1 --hypothesis-seed=0 /openapi.json --app)

PASS=0; FAIL=0
echo "== fuzzing the VULNERABLE API (must find contract violations) =="
if "${ST[@]}" api.vulnerable.app:app; then
  echo "  FAIL: Schemathesis found no violations in the vulnerable API"; FAIL=$((FAIL+1))
else
  echo "  PASS: Schemathesis flagged the vulnerable API's contract violations"; PASS=$((PASS+1))
fi

echo
echo "== fuzzing the CLEAN API (must conform) =="
if "${ST[@]}" api.clean.app:app; then
  echo "  PASS: the clean API conforms to its contract"; PASS=$((PASS+1))
else
  echo "  FAIL: Schemathesis flagged the clean API"; FAIL=$((FAIL+1))
fi

echo
echo "=============================================="
echo " augur contract gate: ${PASS} passed, ${FAIL} failed"
echo "=============================================="
[[ "$FAIL" -eq 0 ]]
