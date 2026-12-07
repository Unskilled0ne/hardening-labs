#!/usr/bin/env bash
# phalanx Kubernetes pod-security gates, proven two ways against real engines.
#
# Two Deployments differ only in security posture:
#   manifests/insecure  -> every gate MUST reject it
#   manifests/secure    -> every gate MUST pass
#
# Gate 1: conftest (custom OPA/Rego pod-security policies)
# Gate 2: kube-score, scoped to its security-essential checks (the checks that
#         need extra cluster objects — NetworkPolicy, PDB, anti-affinity — are
#         out of scope for a single-manifest lint and are ignored).
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
ROOT="$PWD"
CONFTEST=openpolicyagent/conftest:v0.56.0
KUBESCORE=zegl/kube-score:v1.19.0
KS_IGNORE=(--ignore-test pod-networkpolicy
           --ignore-test deployment-has-poddisruptionbudget
           --ignore-test deployment-has-host-podantiaffinity
           --ignore-test container-ephemeral-storage-request-and-limit
           --ignore-test container-image-pull-policy
           --ignore-test pod-probes)

PASS=0; FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS+1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL+1)); }

assert() {  # <name> <fail|pass> <cmd...>
  local name="$1" expect="$2"; shift 2
  "$@" >/dev/null 2>&1; local rc=$?
  if [[ "$expect" == fail && "$rc" -ne 0 ]]; then ok "$name rejected the insecure manifest (exit $rc)"
  elif [[ "$expect" == pass && "$rc" -eq 0 ]]; then ok "$name accepted the secure manifest"
  elif [[ "$expect" == fail ]]; then bad "$name did NOT reject the insecure manifest (exit $rc)"
  else bad "$name rejected the secure manifest (exit $rc)"; fi
}

conftest() { docker run --rm -v "$ROOT":/project "$CONFTEST" test -p policy "$1"; }
kubescore() { docker run --rm -i "$KUBESCORE" score "${KS_IGNORE[@]}" - < "$1"; }

echo "== Gate 1: conftest (custom pod-security policies) =="
assert "conftest" fail conftest manifests/insecure/deploy.yaml
assert "conftest" pass conftest manifests/secure/deploy.yaml

echo "== Gate 2: kube-score (security-essential checks) =="
assert "kube-score" fail kubescore manifests/insecure/deploy.yaml
assert "kube-score" pass kubescore manifests/secure/deploy.yaml

echo
echo "=============================================="
echo " phalanx manifest gates: ${PASS} passed, ${FAIL} failed"
echo "=============================================="
[[ "$FAIL" -eq 0 ]]
