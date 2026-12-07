#!/usr/bin/env bash
# wafer: prove the hardened server's session cookie carries HttpOnly, Secure and
# SameSite and the insecure one carries none. Both on a private compose network
# (no host port); the checker reads the Set-Cookie header.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
COMPOSE=(docker compose)
CLIENT=curlimages/curl:8.11.1

cleanup() { "${COMPOSE[@]}" down -v >/dev/null 2>&1; }
trap cleanup EXIT

echo "== starting insecure + hardened servers =="
"${COMPOSE[@]}" up -d
CID="$("${COMPOSE[@]}" ps -q secure)"
NET="$(docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{end}}' "$CID")"

setcookie() { docker run --rm --network "$NET" "$CLIENT" -s -D - -o /dev/null "http://$1/" | tr -d '\r' | grep -i '^set-cookie:'; }

echo "== waiting for both to answer =="
ready=""
for _ in $(seq 1 30); do setcookie secure >/dev/null 2>&1 && setcookie insecure >/dev/null 2>&1 && { ready=1; break; }; sleep 1; done
[[ -n "$ready" ]] || { echo "  servers did not become ready"; exit 1; }

SEC="$(setcookie secure)"
INS="$(setcookie insecure)"
echo "    secure:   $SEC"
echo "    insecure: $INS"

PASS=0; FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS+1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL+1)); }

echo
echo "== hardened cookie has the protective attributes =="
for attr in "HttpOnly" "Secure" "SameSite=Lax"; do
  if printf '%s' "$SEC" | grep -qi -- "$attr"; then ok "hardened cookie has $attr"; else bad "hardened cookie missing $attr"; fi
done

echo
echo "== insecure cookie lacks them =="
for attr in "HttpOnly" "Secure" "SameSite"; do
  if printf '%s' "$INS" | grep -qi -- "$attr"; then bad "insecure cookie unexpectedly has $attr"; else ok "insecure cookie lacks $attr (as expected)"; fi
done

echo
echo "=============================================="
echo " wafer cookie flags: ${PASS} passed, ${FAIL} failed"
echo "=============================================="
[[ "$FAIL" -eq 0 ]]
