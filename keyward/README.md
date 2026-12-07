# keyward

**Least-privilege secrets on Vault, proven in CI: an app reads only its own secrets, and encrypts without ever holding the key.**

Secrets managers are only as good as the policies in front of them. `keyward`
stands up a Vault, loads two least-privilege policies, and proves — on every
push — that the boundaries actually hold, both the allows and the denies.

```
app-read token    ─► read secret/app/config      → ALLOW
                   ─► read secret/admin/root      → DENY (403)
                   ─► write secret/app/config     → DENY (403, read-only)
                   ─► token lease                 → short-lived (≤ 5m)

app-crypto token  ─► encrypt via transit/app      → ALLOW (ciphertext is a Vault handle)
                   ─► decrypt via transit/app      → ALLOW (round-trips)
                   ─► export the key material      → DENY (403, key never leaves Vault)
```

## The two policies

Least privilege — read only, own path only
([`policies/app-read.hcl`](policies/app-read.hcl)):

```hcl
path "secret/data/app/*" {
  capabilities = ["read"]
}
```

Encryption as a service — use the key, never see it
([`policies/app-crypto.hcl`](policies/app-crypto.hcl)):

```hcl
path "transit/encrypt/app" { capabilities = ["update"] }
path "transit/decrypt/app" { capabilities = ["update"] }
```

With Vault's **transit** engine the application sends plaintext and gets back a
`vault:v1:…` ciphertext handle; the key stays inside Vault, so a breach of the
app host never yields the key. The policy grants encrypt/decrypt but not
`export`, and CI proves the export attempt is refused.

## Run it

Requires Docker + the Compose plugin.

```bash
bash tests/run_secrets.sh
```

Expected tail:

```
 keyward secrets policy: 7 passed, 0 failed
```

## Layout

```
policies/app-read.hcl    least-privilege read policy
policies/app-crypto.hcl  encrypt/decrypt-only policy (no key export)
tests/setup.sh           seeds secrets, loads policies, enables transit
tests/run_secrets.sh     the proof (allows AND denies, for both tokens)
docker-compose.yml       Vault (dev mode) on a private network, no host port
.github/workflows/       CI: the secrets proof + shellcheck
```

## Limits (what this does and does not prove)

- **Dev-mode Vault is a fixture, not a deployment.** It runs in memory, starts
  unsealed, and uses a known root token so the test is self-contained. A real
  Vault is sealed, backed by persistent storage, uses auto-unseal/HSM, and no
  human holds a root token. This repo proves *policy behaviour*, not production
  operation.
- **It demonstrates authorization, not authentication.** Tokens are minted
  directly from the root token for brevity. In production the app would obtain a
  short-lived token through an auth method (AppRole, Kubernetes, JWT/OIDC, cloud
  IAM) — that identity layer is out of scope here.
- **The policies and secrets are examples.** They show the shape — one path per
  consumer, read-only where possible, encrypt/decrypt without export — to copy
  and tighten, not a complete policy set.
- **Short-lived tokens here are 5-minute leases** to keep the test fast; real
  TTLs and renewal/revocation are tuned per workload, and dynamic backends (DB,
  PKI, cloud) issue credentials that expire automatically.

## License

MIT — see [LICENSE](LICENSE).
