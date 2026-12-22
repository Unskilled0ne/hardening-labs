# sigil

Security checks for a build pipeline: code, secrets, dependencies, SBOM and signing.

There are two sample apps. The checks must fail the [vulnerable one](samples/vulnerable) and pass the [clean one](samples/clean).

| Check | Tool | Finds in the vulnerable app |
|---|---|---|
| Code | semgrep, with [custom rules](policy/semgrep/rules.yaml) | Unsafe `yaml.load`, `shell=True`, `eval()` |
| Secrets | gitleaks | Hardcoded AWS key (fake) |
| Dependencies | grype | Old versions of requests, PyYAML and Jinja2 |

syft creates an SBOM and cosign signs it. The test also checks that a modified SBOM is rejected.

In GitHub Actions, the SBOM is signed with the workflow's identity through Sigstore, so no signing key is stored.

## Run

Requires Docker.

```bash
bash tests/run_gates.sh
```

## Limits

- It does not show that these tools find every problem.
- Dependency results change as the vulnerability database is updated.
- Only high and critical dependency issues fail the check.
- Signing without a stored key works only in CI. Local runs use a temporary key.

## License

[MIT](LICENSE)
