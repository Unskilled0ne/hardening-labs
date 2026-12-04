# palisade

**A CORS policy that proves both ways in CI: the hardened server reflects only allowlisted origins, the misconfigured one reflects anybody.**

The dangerous CORS pattern is easy to write and hard to notice: reflect the
request's `Origin` back in `Access-Control-Allow-Origin` and set
`Access-Control-Allow-Credentials: true`. That lets **any** website read a
logged-in victim's authenticated responses. `palisade` runs that anti-pattern
next to a correct allowlist and proves the difference on every push.

```
                                Origin: https://evil.example   Origin: https://app.corp
insecure server                 ACAO: https://evil.example ⚠    ACAO: https://app.corp
  (reflects everything + creds)  ACAC: true                 ⚠
hardened server                 (no CORS headers)               ACAO: https://app.corp
  (allowlist only)                                              ACAC: true
```

## How it works

The hardened config ([`secure/default.conf`](secure/default.conf)) uses an nginx
`map` so `Access-Control-Allow-Origin` echoes the `Origin` **only** when it is on
the allowlist, and `Access-Control-Allow-Credentials` is sent only for those
origins. An unknown origin receives no CORS headers at all, so the browser
blocks the cross-origin read. It also sets `Vary: Origin` so caches don't serve
one origin's CORS response to another.

The insecure config ([`insecure/default.conf`](insecure/default.conf)) reflects
`$http_origin` unconditionally with credentials — included to prove the risk is
real before showing the fix.

## Run it

Requires Docker + the Compose plugin.

```bash
bash tests/run_cors.sh
```

Expected tail:

```
 palisade cors policy: 6 passed, 0 failed
```

## Layout

```
insecure/default.conf   reflects any Origin + credentials (the anti-pattern)
secure/default.conf      map-based allowlist, credentials only for allowed origins
docker-compose.yml       both servers on a private network, no host port
tests/run_cors.sh        the two-way proof (allowlist reflected, attacker refused)
.github/workflows/       CI: the CORS proof + shellcheck
```

## Limits (what this does and does not prove)

- **Never pair `Allow-Origin: *` or origin-reflection with
  `Allow-Credentials: true`.** The whole point is that credentials require an
  explicit, exact origin. palisade proves the allowlist is exact; keep the list
  itself small and reviewed.
- **CORS is a browser control, not an authorization boundary.** It governs what
  *browser* JavaScript on another origin may read; it does nothing against a
  server-side client or a direct request. Authentication and authorization still
  have to be enforced on every request.
- **Preflight (`OPTIONS`) and method/header allowlists** are part of a complete
  CORS policy; this repo focuses on the origin/credentials decision that is most
  often dangerously wrong. Extend the same `map` approach to methods/headers.
- **The allowlist here is a fixture.** Real deployments source it from
  configuration per environment; the point is the *shape* (exact echo from an
  allowlist, never blanket reflection) and a test that proves it.

## License

MIT — see [LICENSE](LICENSE).
