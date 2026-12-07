#!/usr/bin/env bash
# strata: prove a dependency bump's effect on the vulnerability posture, and
# prove a VEX statement is honoured. Scoped to one stable, well-known advisory
# (CVE-2020-14343 / GHSA-8q59-q68h-6hv4 in PyYAML 5.3.1) so the result does not
# drift as the vulnerability database grows.
#
#   SBOM(before) + grype -> the advisory is PRESENT   (vulnerable)
#   SBOM(after)  + grype -> the advisory is GONE       (remediated by the bump)
#   sbom_diff            -> reports pyyaml 5.3.1 -> 6.0.1
#   vex_apply(before)    -> the advisory is SUPPRESSED with a justification
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
ADVISORY="GHSA-8q59-q68h-6hv4"
W="$PWD"
SYFT=(docker run --rm -v "$W":/w anchore/syft:v1.18.1)
GRYPE=(docker run --rm -v "$W":/w anchore/grype:v0.80.2)
PY=(docker run --rm -v "$W":/w -w /w python:3.12-slim python3 -I)
OUT="$W/.out"; mkdir -p "$OUT"

PASS=0; FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS+1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL+1)); }

echo "== generating SBOMs (syft) =="
"${SYFT[@]}" -q "dir:/w/app/before" -o syft-json=/w/.out/before.sbom.json >/dev/null
"${SYFT[@]}" -q "dir:/w/app/after"  -o syft-json=/w/.out/after.sbom.json  >/dev/null

echo "== scanning SBOMs (grype) =="
"${GRYPE[@]}" -q "sbom:/w/.out/before.sbom.json" -o json >"$OUT/before.grype.json" 2>/dev/null
"${GRYPE[@]}" -q "sbom:/w/.out/after.sbom.json"  -o json >"$OUT/after.grype.json"  2>/dev/null

echo
echo "== vulnerability delta across the bump =="
if grep -q "$ADVISORY" "$OUT/before.grype.json"; then ok "before: $ADVISORY present (vulnerable)"; else bad "before: $ADVISORY was not detected"; fi
if grep -q "$ADVISORY" "$OUT/after.grype.json"; then bad "after: $ADVISORY still present"; else ok "after: $ADVISORY gone (remediated by the bump)"; fi

echo
echo "== SBOM diff =="
DIFF="$("${PY[@]}" tools/sbom_diff.py .out/before.sbom.json .out/after.sbom.json)"
echo "$DIFF" | sed 's/^/    /'
if echo "$DIFF" | grep -qiE "changed[[:space:]]+pyyaml 5.3.1 -> 6.0.1"; then ok "diff reports pyyaml 5.3.1 -> 6.0.1"; else bad "diff did not report the pyyaml bump"; fi

echo
echo "== VEX applied to the vulnerable scan =="
VEXOUT="$("${PY[@]}" tools/vex_apply.py .out/before.grype.json vex/pyyaml-not-affected.json)"; VRC=$?
echo "$VEXOUT" | sed 's/^/    /'
if echo "$VEXOUT" | grep -A2 "suppressed by VEX" | grep -q "$ADVISORY"; then ok "VEX suppressed $ADVISORY with a justification"; else bad "VEX did not suppress $ADVISORY"; fi
if [[ "$VRC" -eq 0 ]]; then ok "no high/critical findings remain active after VEX"; else bad "high/critical findings still active after VEX (rc=$VRC)"; fi

rm -rf "$OUT"
echo
echo "=============================================="
echo " strata supply-chain: ${PASS} passed, ${FAIL} failed"
echo "=============================================="
[[ "$FAIL" -eq 0 ]]
