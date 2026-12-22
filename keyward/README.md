# keyward

HashiCorp Vault policies that give each application only the access it needs.

| Token | Action | Result |
|---|---|---|
| `app-read` | Read its own secret | Allowed |
| `app-read` | Read the admin secret | Denied |
| `app-read` | Change its own secret | Denied |
| `app-crypto` | Encrypt and decrypt | Allowed |
| `app-crypto` | Export the encryption key | Denied |

The policies are [`app-read.hcl`](policies/app-read.hcl) and [`app-crypto.hcl`](policies/app-crypto.hcl). Encryption uses Vault's transit engine, so the key never leaves Vault. The read token lasts five minutes at most.

## Run

Requires Docker with Compose.

```bash
bash tests/run_secrets.sh
```

## Limits

- Vault runs in development mode with a known root token. This is not a production setup.
- Tokens are created directly. A real application would log in through AppRole, Kubernetes or OIDC.
- The secrets are examples.

## License

[MIT](LICENSE)
