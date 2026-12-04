#!/usr/bin/env bash
# lazaret antivirus gate: prove a real ClamAV engine flags the EICAR test file
# and passes the benign samples.
#
#   samples/eicar.b64  -> decoded to a file at scan time -> MUST be detected
#   samples/benign/*   -> MUST all come back clean
#
# The EICAR string is the industry-standard, harmless antivirus test pattern;
# it is kept base64-encoded and only materialised inside the scanner container,
# so nothing that looks like malware is ever written to the host or committed.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
IMG=clamav/clamav:1.4.2_base

PASS=0; FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS+1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL+1)); }

echo "== updating signatures (freshclam) and scanning =="
# One container: refresh the DB, decode EICAR, scan each tree, print rc markers.
OUT="$(docker run --rm -v "$PWD/samples":/samples:ro "$IMG" sh -c '
  freshclam --quiet 2>/dev/null || true
  mkdir -p /scan/eicar
  base64 -d /samples/eicar.b64 > /scan/eicar/sample.bin
  echo "--- EICAR ---"
  clamscan --no-summary --infected /scan/eicar/; echo "EICAR_RC=$?"
  echo "--- BENIGN ---"
  clamscan --no-summary --recursive /samples/benign/; echo "BENIGN_RC=$?"
')"
echo "$OUT" | sed 's/^/    /'

echo
if echo "$OUT" | grep -q "Eicar-Test-Signature FOUND"; then ok "ClamAV detected the EICAR test file"; else bad "EICAR was not detected"; fi
if echo "$OUT" | grep -q "EICAR_RC=1"; then ok "scanner exits non-zero on the malicious tree"; else bad "scanner did not report an infection on EICAR"; fi
if echo "$OUT" | grep -q "BENIGN_RC=0"; then ok "benign samples scanned clean (exit 0)"; else bad "a benign sample was flagged"; fi

echo
echo "=============================================="
echo " lazaret av scan: ${PASS} passed, ${FAIL} failed"
echo "=============================================="
[[ "$FAIL" -eq 0 ]]
