#!/usr/bin/env bash
# lintel: prove a hardened nginx sends the security response headers and the
# insecure baseline does not. Both run on a private compose network (no host
# port); the checker curls each by service name.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
COMPOSE=(docker compose)
CLIENT=curlimages/curl:8.11.1

# Headers every response should carry, with a substring each value must contain.
HEADERS=(
  "content-security-policy|default-src"
  "strict-transport-security|max-age="
  "x-content-type-options|nosniff"
  "x-frame-options|DENY"
  "referrer-policy|no-referrer"
  "permissions-policy|geolocation="
  "cross-origin-opener-policy|same-origin"
)

cleanup() { "${COMPOSE[@]}" down -v >/dev/null 2>&1; }
trap cleanup EXIT

echo "== starting insecure + hardened nginx =="
"${COMPOSE[@]}" up -d

CID="$("${COMPOSE[@]}" ps -q secure)"
NET="$(docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{end}}' "$CID")"

fetch() { docker run --rm --network "$NET" "$CLIENT" -s -D - -o /dev/null "http://$1/"; }

echo "== waiting for both to answer =="
ready=""
for _ in $(seq 1 30); do
  if fetch secure | grep -qi "^HTTP/" && fetch insecure | grep -qi "^HTTP/"; then ready=1; break; fi
  sleep 1
done
[[ -n "$ready" ]] || { echo "  servers did not become ready"; exit 1; }

SEC="$(fetch secure | tr -d '\r')"
INS="$(fetch insecure | tr -d '\r')"

PASS=0; FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS+1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL+1)); }

echo
echo "== hardened server: every security header present and correct =="
for entry in "${HEADERS[@]}"; do
  name="${entry%%|*}"; want="${entry#*|}"
  line="$(printf '%s\n' "$SEC" | grep -i "^${name}:" || true)"
  if [[ -n "$line" ]] && printf '%s' "$line" | grep -qi -- "$want"; then
    ok "$name present (${want}…)"
  else
    bad "$name missing or wrong on hardened server"
  fi
done

echo
echo "== insecure baseline: security headers absent =="
for entry in "${HEADERS[@]}"; do
  name="${entry%%|*}"
  if printf '%s\n' "$INS" | grep -qi "^${name}:"; then
    bad "$name unexpectedly present on insecure server"
  else
    ok "$name absent on insecure server (as expected)"
  fi
done

echo
echo "=============================================="
echo " lintel security headers: ${PASS} passed, ${FAIL} failed"
echo "=============================================="
[[ "$FAIL" -eq 0 ]]
