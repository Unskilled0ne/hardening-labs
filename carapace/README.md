# carapace

**Container image hardening, proven by scanners that must reject the sloppy image and accept the hardened one.**

`carapace` builds the same tiny service two ways and runs three real scanners
against both. The point isn't to run the scanners — it's to prove they can tell
a hardened image from a careless one:

- [`images/insecure/`](images/insecure) — `debian:latest`, root, apt cruft, a shell, a secret baked into `ENV`
- [`images/secure/`](images/secure) — multi-stage build, pinned-by-digest bases, a static binary on **distroless nonroot**, no shell, no package manager, no secrets

Every gate must **reject the insecure image and accept the secure one**. CI runs
all three scanners on every push.

```
                              insecure image      secure image
hadolint (Dockerfile)         DL3007/3008 → FAIL  clean → PASS
trivy (OS CVEs + secrets)     CVEs + AWS key → FAIL  0 → PASS
dockle (CIS benchmark)        FATAL creds/root → FAIL  clean → PASS
```

## The gates

| Scanner | Checks | Insecure trips on | Secure passes because |
|---|---|---|---|
| hadolint | Dockerfile best practice | `FROM …:latest`, unpinned `apt`, no `--no-install-recommends` | pinned digest, no package manager |
| trivy | OS-package CVEs + secret scan (HIGH/CRITICAL) | vulnerable `debian:latest` packages, AWS key in `ENV` | distroless → 0 OS packages, no secrets |
| dockle | CIS Docker Benchmark | credential in `ENV` (CIS-DI-0010), last user root (CIS-DI-0001), apt caches | non-root user, no secrets, minimal layers |

## Run it

Requires Docker (the scanners read the Docker socket).

```bash
bash tests/run_scan.sh
```

Expected tail:

```
 carapace scan gates: 6 passed, 0 failed
```

## Layout

```
app/                  a tiny stdlib-only Go service (no external modules)
images/insecure/      the careless Dockerfile
images/secure/        the hardened, pinned, distroless Dockerfile
tests/run_scan.sh     the two-way proof (insecure must fail, secure must pass)
.github/workflows/    CI: the gates + shellcheck
```

## Limits (what this does and does not prove)

- **The trivy gate is scoped to OS packages + secrets, on purpose.** trivy also
  scans the embedded Go binary against the Go **stdlib** advisory feed, and there
  is essentially always a pending stdlib CVE not yet in any released Go — so
  gating the hardened image on stdlib would be a moving target that hardening
  cannot close by itself. The gate asserts what distroless actually controls
  (zero HIGH/CRITICAL **OS-package** vulnerabilities and no embedded secrets);
  the language-level findings are real and worth tracking by keeping the pinned
  Go builder current, but they are not a clean pass/fail oracle.
- **Scanner results track live feeds.** trivy resolves against its vulnerability
  and secret databases at scan time; the insecure image fails comfortably, but
  exact counts shift as advisories land.
- **The embedded key is fabricated** test data that matches trivy's and dockle's
  AWS detectors — not a credential for any real system.
- **The app is a placeholder** to give both images something to run; carapace is
  about how the image is built, not what it does.

## License

MIT — see [LICENSE](LICENSE).
