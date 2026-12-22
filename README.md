# hardening-labs

Fifteen small labs. Each compares an insecure setup with a fixed one and tests both.

Each lab has its own README and tests.

For Python code, see [appsec-gates](https://github.com/Unskilled0ne/appsec-gates).

## Build and supply chain

| Lab | Shows | CI |
|---|---|---|
| [`sigil`](sigil/) | SAST, secret scanning, vulnerable-dependency, SBOM and cosign signing gates | [![sigil](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/sigil.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/sigil.yml) |
| [`strata`](strata/) | SBOM diff, a CVE gone after a dependency bump, and an OpenVEX suppression | [![strata](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/strata.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/strata.yml) |
| [`carapace`](carapace/) | hadolint, trivy and dockle reject a careless image and accept a hardened one | [![carapace](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/carapace.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/carapace.yml) |
| [`bulwark`](bulwark/) | conftest/OPA and checkov tell insecure Terraform from its remediated twin | [![bulwark](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/bulwark.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/bulwark.yml) |
| [`phalanx`](phalanx/) | conftest and kube-score reject an insecure Deployment and pass a hardened one | [![phalanx](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/phalanx.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/phalanx.yml) |
| [`keyward`](keyward/) | Vault policies: an app reads only its own secret and encrypts without the key | [![keyward](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/keyward.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/keyward.yml) |

## HTTP edge

| Lab | Shows | CI |
|---|---|---|
| [`lintel`](lintel/) | CSP, HSTS and the other security headers are present on the hardened nginx | [![lintel](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/lintel.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/lintel.yml) |
| [`palisade`](palisade/) | CORS reflects only allowlisted origins; the misconfigured server reflects any | [![palisade](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/palisade.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/palisade.yml) |
| [`wafer`](wafer/) | HttpOnly, Secure and SameSite on the session cookie | [![wafer](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/wafer.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/wafer.yml) |
| [`weir`](weir/) | nginx rate limiting returns 429 on a burst, and why `return 200` disables it | [![weir](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/weir.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/weir.yml) |

## Application code

| Lab | Shows | CI |
|---|---|---|
| [`augur`](augur/) | Schemathesis flags a spec-breaking API and clears a conformant one | [![augur](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/augur.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/augur.yml) |
| [`gasket`](gasket/) | a deep merge that blocks prototype pollution (Node) | [![gasket](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/gasket.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/gasket.yml) |
| [`glyph`](glyph/) | NFKC + casefold stops look-alike Unicode names bypassing a reserved-name check | [![glyph](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/glyph.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/glyph.yml) |
| [`splinter`](splinter/) | libFuzzer + ASan finds a planted overflow and stays clean on the fix | [![splinter](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/splinter.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/splinter.yml) |
| [`lazaret`](lazaret/) | ClamAV flags the EICAR file and passes benign samples | [![lazaret](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/lazaret.yml/badge.svg)](https://github.com/Unskilled0ne/hardening-labs/actions/workflows/lazaret.yml) |

## Running a lab locally

Run each lab from its own directory:

```sh
cd weir
bash tests/run_ratelimit.sh
```

The commands are in each lab's README. All need Docker.

## License

[MIT](LICENSE)
