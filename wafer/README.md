# wafer

Compares a protected session cookie with an unprotected one.

| Attribute | Purpose |
|---|---|
| `HttpOnly` | JavaScript cannot read the cookie |
| `Secure` | The cookie is sent only over HTTPS |
| `SameSite=Lax` | The cookie is left out of most cross-site requests |

The [hardened server](secure/default.conf) sets all three. The [insecure one](insecure/default.conf) sets none.

## Run

Requires Docker with Compose.

```bash
bash tests/run_cookies.sh
```

## Limits

- These attributes reduce the impact of XSS and CSRF. They do not fix them.
- The test checks that the attributes are present, not how browsers behave.
- The `__Host-` prefix is not used.

## License

[MIT](LICENSE)
