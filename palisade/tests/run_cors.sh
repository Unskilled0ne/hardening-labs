#!/usr/bin/env bash
# palisade: prove the hardened CORS policy only reflects allowlisted origins and
# the insecure one dangerously reflects any origin with credentials. Both run on
# a private compose network (no host port); the checker sends Origin headers.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
COMPOSE=(docker compose)
CLIENT=curlimages/curl:8.11.1
TRUSTED="https://app.corp"
ATTACKER="https://evil.example"

cleanup() { "${COMPOSE[@]}" down -v >/dev/null 2>&1; }
trap cleanup EXIT

echo "== starting insecure + hardened CORS servers =="
"${COMPOSE[@]}" up -d
CID="$("${COMPOSE[@]}" ps -q secure)"
NET="$(docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{end}}' "$CID")"

# header value for Access-Control-Allow-Origin given <service> <origin>
acao()  { docker run --rm --network "$NET" "$CLIENT" -s -D - -o /dev/null -H "Origin: $2" "http://$1/" | tr -d '\r' | awk -F': ' 'tolower($1)=="access-control-allow-origin"{print $2}'; }
acac()  { docker run --rm --network "$NET" "$CLIENT" -s -D - -o /dev/null -H "Origin: $2" "http://$1/" | tr -d '\r' | awk -F': ' 'tolower($1)=="access-control-allow-credentials"{print $2}'; }
up() { docker run --rm --network "$NET" "$CLIENT" -s -o /dev/null -w '%{http_code}' -H "Origin: $TRUSTED" "http://$1/"; }

echo "== waiting for both to answer =="
ready=""
for _ in $(seq 1 30); do [[ "$(up secure)" == "200" && "$(up insecure)" == "200" ]] && { ready=1; break; }; sleep 1; done
[[ -n "$ready" ]] || { echo "  servers did not become ready"; exit 1; }

PASS=0; FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS+1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL+1)); }

echo
echo "== insecure server (demonstrates the risk) =="
[[ "$(acao insecure "$ATTACKER")" == "$ATTACKER" ]] && ok "insecure reflects the attacker origin (the vulnerability)" || bad "insecure did not reflect (unexpected)"
[[ "$(acac insecure "$ATTACKER")" == "true" ]] && ok "insecure allows credentials to the attacker origin" || bad "insecure did not send credentials (unexpected)"

echo
echo "== hardened server =="
[[ "$(acao secure "$TRUSTED")" == "$TRUSTED" ]] && ok "allowlisted origin is reflected" || bad "allowlisted origin was not reflected"
[[ "$(acac secure "$TRUSTED")" == "true" ]] && ok "credentials allowed for the allowlisted origin" || bad "credentials not allowed for allowlisted origin"
[[ -z "$(acao secure "$ATTACKER")" ]] && ok "attacker origin gets NO Access-Control-Allow-Origin" || bad "attacker origin was reflected: $(acao secure "$ATTACKER")"
[[ -z "$(acac secure "$ATTACKER")" ]] && ok "attacker origin gets NO Allow-Credentials" || bad "attacker origin got credentials"

echo
echo "=============================================="
echo " palisade cors policy: ${PASS} passed, ${FAIL} failed"
echo "=============================================="
[[ "$FAIL" -eq 0 ]]
