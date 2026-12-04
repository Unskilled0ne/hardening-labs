#!/usr/bin/env bash
# weir: prove nginx rate-limiting throttles a burst on /ok.txt (excess -> 429) while
# the unthrottled /open.txt endpoint serves every request. Runs on a private compose
# network (no host port); a load generator fires a quick burst from one client.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
COMPOSE=(docker compose)
CLIENT=curlimages/curl:8.11.1
N=20

cleanup() { "${COMPOSE[@]}" down -v >/dev/null 2>&1; }
trap cleanup EXIT

echo "== starting nginx =="
"${COMPOSE[@]}" up -d
CID="$("${COMPOSE[@]}" ps -q web)"
NET="$(docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{end}}' "$CID")"

one() { docker run --rm --network "$NET" "$CLIENT" -s -o /dev/null -w '%{http_code}' "http://web$1"; }

echo "== waiting for nginx =="
ready=""
for _ in $(seq 1 30); do [[ "$(one /open.txt)" == "200" ]] && { ready=1; break; }; sleep 1; done
[[ -n "$ready" ]] || { echo "  nginx did not become ready"; exit 1; }

# Fire N requests as fast as possible against each endpoint, in one container,
# so the whole burst lands inside well under a second (deterministic throttling).
burst() { # <path> -> prints one status code per line
  docker run --rm --network "$NET" "$CLIENT" sh -c \
    'for i in $(seq 1 '"$N"'); do curl -s -o /dev/null -w "%{http_code}\n" "http://web'"$1"'"; done'
}

API="$(burst /ok.txt)"
OPEN="$(burst /open.txt)"

api_200="$(printf '%s\n' "$API"  | grep -c '^200$' || true)"
api_429="$(printf '%s\n' "$API"  | grep -c '^429$' || true)"
open_200="$(printf '%s\n' "$OPEN" | grep -c '^200$' || true)"
open_429="$(printf '%s\n' "$OPEN" | grep -c '^429$' || true)"

PASS=0; FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS+1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL+1)); }

echo
echo "== rate-limited /ok.txt (burst of $N) =="
echo "    200=$api_200  429=$api_429"
[[ "$api_429" -gt 0 ]] && ok "excess requests were throttled (429 seen)" || bad "no request was throttled"
[[ "$api_200" -gt 0 ]] && ok "the allowed burst still got through (200 seen)" || bad "no request succeeded"
[[ "$api_200" -lt "$N" ]] && ok "not all $N requests were served (limit enforced)" || bad "every request was served (no limit)"

echo
echo "== unthrottled /open.txt (burst of $N) =="
echo "    200=$open_200  429=$open_429"
[[ "$open_200" -eq "$N" ]] && ok "all $N requests served" || bad "expected all $N served, got $open_200"
[[ "$open_429" -eq 0 ]] && ok "nothing throttled on the open endpoint" || bad "open endpoint throttled $open_429 request(s)"

echo
echo "=============================================="
echo " weir rate limiting: ${PASS} passed, ${FAIL} failed"
echo "=============================================="
[[ "$FAIL" -eq 0 ]]
