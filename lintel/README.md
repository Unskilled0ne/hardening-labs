# lintel

Compares an nginx server with security headers to one without them.

| Header | Value | Purpose |
|---|---|---|
| `Content-Security-Policy` | `default-src 'self'; object-src 'none'; frame-ancestors 'none'` | Limits XSS and clickjacking |
| `Strict-Transport-Security` | `max-age=31536000; includeSubDomains` | Forces HTTPS |
| `X-Content-Type-Options` | `nosniff` | Stops content type guessing |
| `X-Frame-Options` | `DENY` | Stops clickjacking in old browsers |
| `Referrer-Policy` | `no-referrer` | Hides the URL from other sites |
| `Permissions-Policy` | `geolocation=(), camera=(), microphone=()` | Turns off unused browser features |
| `Cross-Origin-Opener-Policy` | `same-origin` | Isolates the page from other windows |

The [hardened configuration](secure/default.conf) also hides the nginx version.

## Run

Requires Docker with Compose.

```bash
bash tests/run_headers.sh
```

## Limits

- Headers reduce the impact of bugs such as XSS. They do not fix them.
- The test uses HTTP. Browsers apply HSTS only over HTTPS.
- A real Content Security Policy must be adapted to the application.

## License

[MIT](LICENSE)
