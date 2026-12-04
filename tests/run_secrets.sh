#!/usr/bin/env bash
# keyward: prove Vault enforces least-privilege secrets access and serves
# encryption without ever handing over the key. Everything runs against a
# throwaway dev Vault on a private compose network (no host port).
#
#   app-read token   -> MAY read its own secret, MUST be denied elsewhere / on writes
#   app-crypto token -> MAY encrypt+decrypt with the key, MUST NOT export it
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
COMPOSE=(docker compose)
EXEC=(docker compose exec -T -e VAULT_ADDR=http://127.0.0.1:8200 -e VAULT_TOKEN=root vault)

cleanup() { "${COMPOSE[@]}" down -v >/dev/null 2>&1; }
trap cleanup EXIT

echo "== starting dev Vault =="
"${COMPOSE[@]}" up -d

echo "== waiting for Vault to report healthy =="
ready=""
for _ in $(seq 1 30); do
  if "${EXEC[@]}" vault status >/dev/null 2>&1; then ready=1; break; fi
  sleep 1
done
[[ -n "$ready" ]] || { echo "  Vault did not become ready"; "${COMPOSE[@]}" logs vault | tail -20; exit 1; }

echo "== configuring (policies, secrets, transit) =="
# Policies are bind-mounted at /policies; pipe the setup script in over stdin.
"${EXEC[@]}" sh < tests/setup.sh >/dev/null

# mint the two scoped tokens
APP_READ="$("${EXEC[@]}" vault token create -policy=app-read   -ttl=5m -field=token)"
APP_CRYPTO="$("${EXEC[@]}" vault token create -policy=app-crypto -ttl=5m -field=token)"

astok() { docker compose exec -T -e VAULT_ADDR=http://127.0.0.1:8200 -e VAULT_TOKEN="$1" vault "${@:2}"; }

PASS=0; FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS+1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL+1)); }

echo
echo "== least privilege (app-read) =="
if [[ "$(astok "$APP_READ" vault kv get -field=db_password secret/app/config 2>/dev/null)" == "s3cr3t-app" ]]; then
  ok "reads its own secret/app/config"
else bad "could not read its own allowed secret"; fi

if astok "$APP_READ" vault kv get secret/admin/root >/dev/null 2>&1; then
  bad "was allowed to read another team's secret"
else ok "denied reading secret/admin/root"; fi

if astok "$APP_READ" vault kv put secret/app/config x=y >/dev/null 2>&1; then
  bad "was allowed to write (read-only policy)"
else ok "denied writing to its own path (read-only)"; fi

ttl="$(astok "$APP_READ" vault token lookup -format=json 2>/dev/null | grep -o '"ttl": *[0-9]*' | grep -o '[0-9]*')"
if [[ -n "$ttl" && "$ttl" -gt 0 && "$ttl" -le 300 ]]; then
  ok "token is short-lived (ttl=${ttl}s <= 300)"
else bad "token TTL not within the expected lease (got '${ttl}')"; fi

echo
echo "== encryption as a service (app-crypto) =="
PT="$(printf 'card=4111111111111111' | base64)"
CT="$(astok "$APP_CRYPTO" vault write -field=ciphertext transit/encrypt/app plaintext="$PT" 2>/dev/null)"
if [[ "$CT" == vault:* ]]; then ok "encrypts via Vault (ciphertext is a Vault handle)"; else bad "encryption failed"; fi

BACK="$(astok "$APP_CRYPTO" vault write -field=plaintext transit/decrypt/app ciphertext="$CT" 2>/dev/null | base64 -d 2>/dev/null)"
if [[ "$BACK" == "card=4111111111111111" ]]; then ok "decrypts back to the original plaintext"; else bad "decrypt round-trip failed"; fi

if astok "$APP_CRYPTO" vault read transit/export/encryption-key/app >/dev/null 2>&1; then
  bad "was allowed to export the key material"
else ok "denied exporting the encryption key (material never leaves Vault)"; fi

echo
echo "=============================================="
echo " keyward secrets policy: ${PASS} passed, ${FAIL} failed"
echo "=============================================="
[[ "$FAIL" -eq 0 ]]
