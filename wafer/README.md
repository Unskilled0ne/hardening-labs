# wafer

**Session-cookie security flags, proven both ways in CI: the hardened cookie carries HttpOnly, Secure and SameSite; the baseline carries none.**

A session cookie without protective attributes is a standing risk: readable by
JavaScript (XSS → session theft), sent over plain HTTP, and attached to
cross-site requests (CSRF). `wafer` serves a session cookie two ways and proves
the difference on every push.

```
hardened  Set-Cookie: session=…; Path=/; HttpOnly; Secure; SameSite=Lax  → PROTECTED
insecure  Set-Cookie: session=…                                          → EXPOSED
```

## The attributes checked

| Attribute | Why it matters |
| :--- | :--- |
| `HttpOnly` | the cookie is not readable from JavaScript, so XSS can't exfiltrate the session |
| `Secure` | the cookie is only sent over HTTPS, never plaintext |
| `SameSite=Lax` | the cookie is not sent on cross-site subrequests, blunting CSRF |

The hardened config also scopes the cookie with `Path=/`.

## Run it

Requires Docker + the Compose plugin.

```bash
bash tests/run_cookies.sh
```

Expected tail:

```
 wafer cookie flags: 6 passed, 0 failed
```

## Layout

```
insecure/default.conf   session cookie with no attributes (the baseline)
secure/default.conf      session cookie with HttpOnly, Secure, SameSite, Path
docker-compose.yml       both servers on a private network, no host port
tests/run_cookies.sh     the two-way proof (attributes present vs absent)
.github/workflows/       CI: the cookie-flags proof + shellcheck
```

## Limits (what this does and does not prove)

- **Flags are necessary, not sufficient.** `HttpOnly`/`Secure`/`SameSite` reduce
  the impact of XSS and CSRF; they do not fix those bugs. Pair them with output
  encoding/CSP (see `lintel`) and anti-CSRF tokens where state changes.
- **`SameSite=Lax` vs `Strict` vs `None` is a design choice.** `Lax` is a sound
  default; `Strict` is stronger but breaks some cross-site navigations, and
  `None` (which *requires* `Secure`) is only for deliberate cross-site use. Pick
  per cookie.
- **`Secure` needs HTTPS to matter.** The attribute is asserted for presence
  here over a self-contained HTTP test; browsers only withhold the cookie from
  plaintext when it is set.
- **`__Host-`/`__Secure-` cookie name prefixes** add further hardening (exact
  host, path, Secure) and are a natural next step beyond the attributes shown.

## License

MIT — see [LICENSE](LICENSE).
