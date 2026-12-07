# lazaret

**A malware-scanning gate that proves — in CI — a real ClamAV engine flags a known-bad file and passes clean ones.**

`lazaret` runs the actual [ClamAV](https://www.clamav.net/) engine over an
upload/ingest tree and proves both directions on every push: the industry
-standard **EICAR** test file must be detected, and the benign samples must come
back clean.

```
EICAR test file   ─► ClamAV ─► Eicar-Test-Signature FOUND  → QUARANTINE (exit 1)
benign samples    ─► ClamAV ─► all OK                       → PASS (exit 0)
```

A scanner that fires on EICAR but also flags your real documents is useless; one
that stays quiet on everything is worse. lazaret shows the engine does both
correctly, against freshly updated signatures.

## About the test file

[EICAR](https://www.eicar.org/download-anti-malware-testfile/) is a 68-byte
string that every antivirus engine is designed to detect **on purpose**. It is
completely harmless — it is not malware and cannot do anything — it exists only
to prove a scanner is wired up and working. lazaret keeps it **base64-encoded**
([`samples/eicar.b64`](samples/eicar.b64)) and only decodes it *inside* the
scanner container, so nothing resembling malware is ever committed to the repo
or written to your host.

## Run it

Requires Docker. (The first run downloads ClamAV signatures via `freshclam`.)

```bash
bash tests/run_scan.sh
```

Expected tail:

```
 lazaret av scan: 3 passed, 0 failed
```

## Layout

```
samples/benign/      ordinary files that must scan clean
samples/eicar.b64    the EICAR test file, base64-encoded (decoded only in-container)
tests/run_scan.sh    the two-way proof (EICAR flagged, benign clean)
.github/workflows/   CI: the AV proof + shellcheck
```

## Limits (what this does and does not prove)

- **It proves integration, not detection coverage.** EICAR confirms the engine
  loads signatures and flags a known pattern; it says nothing about whether
  ClamAV would catch any *particular* real-world sample. Signature AV misses
  novel and packed malware — pair it with behavioural analysis (see the
  companion `specimen` and `effigy` repos).
- **Signatures are fetched at scan time (`freshclam`).** The test needs network
  on first run and the result tracks the live signature set; this is the honest
  way to run ClamAV, at the cost of a download. Air-gapped setups mirror the DB
  internally.
- **The samples are fixtures.** The benign set exercises the clean path; it is
  not a corpus. Real ingest scanning also enforces size/type limits, archive
  recursion bounds and a timeout, and quarantines rather than just reporting.

## License

MIT — see [LICENSE](LICENSE).
