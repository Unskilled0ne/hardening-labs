# strata

Compares the SBOMs of two app versions to confirm that an update fixed a vulnerability.

The app updates PyYAML from 5.3.1 to 6.0.1. The test checks that:

1. CVE-2020-14343 is found before the update.
2. It is gone after the update.
3. The [SBOM comparison](tools/sbom_diff.py) shows the version change.
4. A [VEX statement](vex/pyyaml-not-affected.json) can mark the CVE as not affecting the app, with a reason.

syft creates the SBOMs and grype scans them. [`vex_apply.py`](tools/vex_apply.py) applies the VEX statement.

## Run

Requires Docker.

```bash
bash tests/run_supplychain.sh
```

## Limits

- `vex_apply.py` supports only part of OpenVEX. grype can read VEX files directly.
- The reason in a VEX statement is not checked against the code.
- Only one CVE is checked, so new advisories do not change the result.

## License

[MIT](LICENSE)
