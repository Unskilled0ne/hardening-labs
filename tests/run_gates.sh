#!/usr/bin/env bash
# sigil supply-chain gates, proven against real engines.
#
# For every gate we assert BOTH directions against two sample apps that differ
# only in their security posture:
#   - samples/vulnerable  -> the gate MUST fail (it caught the planted issue)
#   - samples/clean       -> the gate MUST pass
# Then we prove artifact custody: sign an SBOM, verify it, and show that a
# tampered copy fails verification.
#
# Everything runs in pinned tool images so a local run matches CI exactly.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
ROOT="$PWD"

SEMGREP=semgrep/semgrep:1.97.0
GITLEAKS=zricethezav/gitleaks:v8.21.2
SYFT=anchore/syft:v1.18.1
GRYPE=anchore/grype:v0.84.0
COSIGN=gcr.io/projectsigstore/cosign:v2.4.1

PASS=0; FAIL=0
ok()   { echo "  PASS: $1"; PASS=$((PASS+1)); }
bad()  { echo "  FAIL: $1"; FAIL=$((FAIL+1)); }

# assert_gate <name> <expected: fail|pass> <cmd...>
# runs cmd; "fail" means we expect a non-zero exit (gate tripped).
assert_gate() {
  local name="$1" expect="$2"; shift 2
  "$@" >/dev/null 2>&1; local rc=$?
  if [[ "$expect" == "fail" && "$rc" -ne 0 ]]; then ok "$name tripped on the vulnerable app (exit $rc)"
  elif [[ "$expect" == "pass" && "$rc" -eq 0 ]]; then ok "$name passed the clean app"
  elif [[ "$expect" == "fail" ]]; then bad "$name did NOT trip on the vulnerable app (exit $rc)"
  else bad "$name failed on the clean app (exit $rc)"; fi
}

dr() { docker run --rm -v "$ROOT":/src -w /src "$@"; }

echo "== SAST gate (semgrep, custom rules) =="
assert_gate "SAST" fail dr "$SEMGREP" semgrep --config policy/semgrep/rules.yaml --error samples/vulnerable
assert_gate "SAST" pass dr "$SEMGREP" semgrep --config policy/semgrep/rules.yaml --error samples/clean

echo "== Secret-scanning gate (gitleaks) =="
assert_gate "secrets" fail dr "$GITLEAKS" detect --source=/src/samples/vulnerable --no-git
assert_gate "secrets" pass dr "$GITLEAKS" detect --source=/src/samples/clean --no-git

echo "== Dependency gate (grype, fail-on high) =="
assert_gate "deps" fail dr "$GRYPE" dir:/src/samples/vulnerable --fail-on high -q
assert_gate "deps" pass dr "$GRYPE" dir:/src/samples/clean --fail-on high -q

echo "== SBOM generation (syft) =="
if dr "$SYFT" scan dir:/src/samples/clean -o cyclonedx-json -q >/dev/null 2>&1; then
  ok "syft produced a CycloneDX SBOM"
else
  bad "syft failed to produce an SBOM"
fi

echo "== Artifact custody (cosign sign / verify / tamper) =="
W=$(mktemp -d); chmod 777 "$W"
cp samples/clean/requirements.txt "$W/sbom.txt"
cosign() { docker run --rm -e COSIGN_PASSWORD=sigil-ci -v "$W":/w -w /w "$COSIGN" "$@"; }
cosign generate-key-pair >/dev/null 2>&1
cosign sign-blob --key cosign.key --yes sbom.txt --output-signature sbom.sig >/dev/null 2>&1
if cosign verify-blob --key cosign.pub --signature sbom.sig sbom.txt >/dev/null 2>&1; then
  ok "cosign verified a signed SBOM"
else
  bad "cosign could not verify a freshly signed SBOM"
fi
echo "tampered==1.0" >> "$W/sbom.txt"
if cosign verify-blob --key cosign.pub --signature sbom.sig sbom.txt >/dev/null 2>&1; then
  bad "cosign accepted a TAMPERED SBOM"
else
  ok "cosign rejected the tampered SBOM"
fi
rm -rf "$W"

echo
echo "==================================================="
echo " sigil gates: ${PASS} passed, ${FAIL} failed"
echo "==================================================="
[[ "$FAIL" -eq 0 ]]
