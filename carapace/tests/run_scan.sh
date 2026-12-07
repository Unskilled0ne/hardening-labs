#!/usr/bin/env bash
# carapace container-hardening gates, proven two ways against real scanners.
#
# Two images build the same app and differ only in how they are built:
#   images/insecure  -> every scanner MUST reject it
#   images/secure    -> every scanner MUST accept it (multi-stage, pinned,
#                       distroless, non-root, no secrets)
#
# Scanners: hadolint (Dockerfile), trivy (OS CVEs + embedded secrets),
# dockle (CIS Docker benchmark). All pinned; local run == CI.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1

HADOLINT=hadolint/hadolint:v2.12.0
TRIVY=aquasec/trivy:0.58.0
DOCKLE=goodwithtech/dockle:v0.4.14
SOCK=/var/run/docker.sock

PASS=0; FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS+1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL+1)); }

assert() {  # <name> <fail|pass> <cmd...>
  local name="$1" expect="$2"; shift 2
  "$@" >/dev/null 2>&1; local rc=$?
  if [[ "$expect" == fail && "$rc" -ne 0 ]]; then ok "$name rejected the insecure image (exit $rc)"
  elif [[ "$expect" == pass && "$rc" -eq 0 ]]; then ok "$name accepted the secure image"
  elif [[ "$expect" == fail ]]; then bad "$name did NOT reject the insecure image (exit $rc)"
  else bad "$name rejected the secure image (exit $rc)"; fi
}

echo "== building both images =="
docker build -q -t carapace-insecure:scan -f images/insecure/Dockerfile . >/dev/null
docker build -q -t carapace-secure:scan   -f images/secure/Dockerfile   . >/dev/null

hadolint_f() { docker run --rm -i "$HADOLINT" hadolint - < "$1"; }
trivy_img()  { docker run --rm -v "$SOCK":"$SOCK" "$TRIVY" image --quiet \
                 --pkg-types os --scanners vuln,secret --severity HIGH,CRITICAL \
                 --exit-code 1 "$1"; }
dockle_img() { docker run --rm -v "$SOCK":"$SOCK" "$DOCKLE" --exit-code 1 --exit-level warn "$1"; }

echo "== Gate 1: hadolint (Dockerfile best practices) =="
assert "hadolint" fail hadolint_f images/insecure/Dockerfile
assert "hadolint" pass hadolint_f images/secure/Dockerfile

echo "== Gate 2: trivy (OS CVEs + embedded secrets, HIGH/CRITICAL) =="
assert "trivy" fail trivy_img carapace-insecure:scan
assert "trivy" pass trivy_img carapace-secure:scan

echo "== Gate 3: dockle (CIS Docker benchmark) =="
assert "dockle" fail dockle_img carapace-insecure:scan
assert "dockle" pass dockle_img carapace-secure:scan

echo
echo "=============================================="
echo " carapace scan gates: ${PASS} passed, ${FAIL} failed"
echo "=============================================="
[[ "$FAIL" -eq 0 ]]
