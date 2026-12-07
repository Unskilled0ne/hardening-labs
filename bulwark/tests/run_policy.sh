#!/usr/bin/env bash
# bulwark policy-as-code gates, proven two ways against real engines.
#
# Two Terraform stacks differ only in security posture:
#   terraform/insecure  -> every gate MUST fail (planted violations)
#   terraform/secure    -> every gate MUST pass (remediated twin)
#
# Gate 1: conftest (OPA/Rego), custom policies in policy/
# Gate 2: checkov, scoped to the four built-in checks that map to the
#         planted violations, so the secure stack passes cleanly.
#
# Tools run from pinned images so a local run matches CI.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
ROOT="$PWD"

CONFTEST=openpolicyagent/conftest:v0.56.0
CHECKOV=bridgecrew/checkov:3.2.334
CKV_CHECKS="CKV_AWS_24,CKV_AWS_3,CKV_AWS_62,CKV_AWS_20"

PASS=0; FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS+1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL+1)); }

# assert <name> <fail|pass> <cmd...>
assert() {
  local name="$1" expect="$2"; shift 2
  "$@" >/dev/null 2>&1; local rc=$?
  if [[ "$expect" == fail && "$rc" -ne 0 ]]; then ok "$name tripped on the insecure stack (exit $rc)"
  elif [[ "$expect" == pass && "$rc" -eq 0 ]]; then ok "$name passed the secure stack"
  elif [[ "$expect" == fail ]]; then bad "$name did NOT trip on the insecure stack (exit $rc)"
  else bad "$name failed on the secure stack (exit $rc)"; fi
}

conftest() { docker run --rm -v "$ROOT":/project "$CONFTEST" "$@"; }
checkov()  { docker run --rm -v "$ROOT":/tf "$CHECKOV" "$@"; }

echo "== Gate 1: conftest (custom OPA/Rego policies) =="
assert "conftest" fail conftest test --parser hcl2 -p policy terraform/insecure/main.tf
assert "conftest" pass conftest test --parser hcl2 -p policy terraform/secure/main.tf

echo "== Gate 2: checkov (scoped built-in checks) =="
assert "checkov" fail checkov -d /tf/terraform/insecure --check "$CKV_CHECKS" --compact --quiet
assert "checkov" pass checkov -d /tf/terraform/secure   --check "$CKV_CHECKS" --compact --quiet

echo
echo "=============================================="
echo " bulwark policy gates: ${PASS} passed, ${FAIL} failed"
echo "=============================================="
[[ "$FAIL" -eq 0 ]]
