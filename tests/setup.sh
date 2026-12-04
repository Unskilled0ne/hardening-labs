#!/bin/sh
# Configure Vault inside the dev container: seed secrets, load the
# least-privilege policies, enable transit. Run as root token.
set -e
export VAULT_ADDR=http://127.0.0.1:8200

# KV v2 secrets for two teams
vault kv put secret/app/config   db_password=s3cr3t-app api_key=AKIA-app >/dev/null
vault kv put secret/admin/root   master=do-not-touch                     >/dev/null

# Least-privilege read policy + encryption-as-a-service policy
vault policy write app-read   /policies/app-read.hcl   >/dev/null
vault policy write app-crypto /policies/app-crypto.hcl >/dev/null

# Transit encryption key (the material never leaves Vault)
vault secrets enable transit >/dev/null 2>&1 || true
vault write -f transit/keys/app >/dev/null

echo "configured"
