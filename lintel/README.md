# lintel

**HTTP security headers, proven both ways in CI: the hardened server carries them, the baseline does not.**

The quickest web-hardening win is a good set of response headers — and the
easiest thing to get wrong is assuming they are there. `lintel` serves the same
page from two nginx configs and proves, on every push, that the hardened one
sends the security headers with the right values and the insecure baseline
sends none of them.

```
hardened nginx  ─► CSP, HSTS, nosniff, DENY, Referrer-Policy, Permissions-Policy, COOP  → PRESENT
insecure nginx  ─► (none of the above)                                                  → ABSENT
```

## The headers checked

| Header | Hardened value (substring asserted) | Why |
| :--- | :--- | :--- |
| `Content-Security-Policy` | `default-src 'self'; object-src 'none'; frame-ancestors 'none'` | contain XSS / clickjacking blast radius |
| `Strict-Transport-Security` | `max-age=31536000; includeSubDomains` | force HTTPS on return visits |
| `X-Content-Type-Options` | `nosniff` | stop MIME-type sniffing |
| `X-Frame-Options` | `DENY` | legacy clickjacking defence |
| `Referrer-Policy` | `no-referrer` | don't leak URLs to third parties |
| `Permissions-Policy` | `geolocation=(), camera=(), microphone=()` | switch off unused browser features |
| `Cross-Origin-Opener-Policy` | `same-origin` | isolate the browsing context |

The hardened config also sets `server_tokens off` so nginx does not advertise
its version.

## Run it

Requires Docker + the Compose plugin.

```bash
bash tests/run_headers.sh
```

Expected tail:

```
 lintel security headers: 14 passed, 0 failed
```

## Layout

```
insecure/default.conf   nginx with no security headers (the baseline)
secure/default.conf      nginx with the vetted header set + server_tokens off
docker-compose.yml       both servers on a private network, no host port
tests/run_headers.sh     the two-way proof (present on hardened, absent on baseline)
.github/workflows/       CI: the headers proof + shellcheck
```

## Limits (what this does and does not prove)

- **Headers are a floor, not a ceiling.** They reduce the blast radius of other
  bugs; they do not fix XSS, CSRF or injection themselves. A CSP in particular
  is only as strong as its policy — `default-src 'self'` here is a sane start,
  but a real CSP is tuned per app (and ideally nonce/hash-based, not
  `'unsafe-inline'`).
- **HSTS needs HTTPS to matter.** The header is asserted for presence here over
  plain HTTP for a self-contained test; browsers only honour it on an HTTPS
  response, and preloading is a separate opt-in.
- **It checks presence and a value substring, not grading.** It proves the
  server emits the headers it should; tools like Mozilla Observatory or
  securityheaders.com grade nuance (CSP strength, `preload`, `report-to`) that a
  presence check does not.
- **The page is a fixture.** The configs exist to prove the header policy; a
  real site applies the same headers across all routes and static assets.

## License

MIT — see [LICENSE](LICENSE).
