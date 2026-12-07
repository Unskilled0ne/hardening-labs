# bulwark

**Infrastructure-as-code policy gates, proven to tell secure Terraform from insecure.**

`bulwark` enforces security policy on Terraform *before* it is applied, and
proves each policy against two stacks that differ only in security posture:

- [`terraform/insecure/`](terraform/insecure) — one planted violation per policy
- [`terraform/secure/`](terraform/secure) — the remediated twin

Every gate must **fail the insecure stack and pass the secure one**. CI runs both
engines on every push — no mocks.

```
                        insecure stack     secure stack
conftest (OPA/Rego)     4 denials → FAIL   0 denials → PASS
checkov (scoped)        4 failed  → FAIL   4 passed  → PASS
```

## Policies

| Policy | conftest (custom Rego) | checkov (built-in) | Insecure plants | Secure fixes |
|---|---|---|---|---|
| No public S3 ACLs | ✓ | CKV_AWS_20 | `acl = "public-read"` | `acl = "private"` |
| No SSH open to the world | ✓ | CKV_AWS_24 | ingress `22` from `0.0.0.0/0` | ingress from `10.0.1.0/24` |
| EBS encrypted at rest | ✓ | CKV_AWS_3 | `encrypted = false` | `encrypted = true` |
| No wildcard IAM | ✓ | CKV_AWS_62 | `Action/Resource = "*"` | scoped `s3:GetObject/PutObject` |

Custom policies: [`policy/terraform.rego`](policy/terraform.rego). conftest parses
the HCL directly (`--parser hcl2`) so no cloud credentials or `terraform plan` are
needed. checkov is scoped to the four check IDs that map to the planted issues, so
the secure stack passes cleanly rather than tripping unrelated best-practice checks.

## Run it locally

Requires Docker. Every tool runs from a pinned image, so a local run matches CI.

```bash
bash tests/run_policy.sh
```

Expected tail:

```
 bulwark policy gates: 4 passed, 0 failed
```

## Layout

```
terraform/insecure/   stack with one planted violation per policy
terraform/secure/     remediated twin
policy/terraform.rego custom OPA/Rego policies for conftest
tests/run_policy.sh   the two-way proof (insecure must fail, secure must pass)
.github/workflows/    CI: the policy gates + shellcheck
```

## Pinned engine versions

conftest `v0.56.0` · checkov `3.2.334`. GitHub Actions pinned by commit SHA.

## Limits (what this does and does not prove)

- **It proves policy *efficacy*, not catalogue completeness.** Each gate is shown
  to catch its planted class and clear the remediated twin. It is not a claim to
  cover every AWS misconfiguration.
- **conftest evaluates HCL statically**, not a resolved `terraform plan`. Values
  hidden behind variables, modules, or data sources are not seen; a
  plan-JSON-based evaluation would be the next layer for dynamic values.
- **The checkov gate is scoped to four checks** on purpose, to keep the two-way
  proof deterministic. checkov's full ruleset flags many more best-practice items
  (versioning, logging, replication) that the minimal samples do not implement;
  running unscoped is useful for triage but is not a clean pass/fail oracle.
- **The Terraform is illustrative** (no provider credentials, not applied); it
  exists to exercise the policies, not to stand up real infrastructure.

## License

MIT — see [LICENSE](LICENSE).
