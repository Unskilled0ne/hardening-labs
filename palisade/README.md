# palisade

Compares a safe CORS configuration with an unsafe one.

The unsafe server accepts any origin and allows credentials, so any website can read a logged-in user's data. The safe server accepts only approved origins.

| Server | `https://evil.example` | `https://app.corp` |
|---|---|---|
| [Unsafe](insecure/default.conf) | Allowed, with credentials | Allowed |
| [Safe](secure/default.conf) | No CORS headers | Allowed, with credentials |

The safe server also sends `Vary: Origin`, so caches do not mix up responses.

## Run

Requires Docker with Compose.

```bash
bash tests/run_cors.sh
```

## Limits

- CORS applies only to browsers. The server must still check authentication and authorisation.
- Preflight requests, methods and headers are not covered.
- The list of approved origins is an example.

## License

[MIT](LICENSE)
