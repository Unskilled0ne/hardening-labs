# bulwark

Checks Terraform for insecure settings before it is applied.

There are two versions of the same setup. The checks must fail the [insecure one](terraform/insecure) and pass the [secure one](terraform/secure).

| Policy | Insecure | Secure | checkov ID |
|---|---|---|---|
| No public S3 buckets | `acl = "public-read"` | `acl = "private"` | CKV_AWS_20 |
| No SSH open to the internet | Port 22 from `0.0.0.0/0` | Port 22 from `10.0.1.0/24` | CKV_AWS_24 |
| Encrypted EBS volumes | `encrypted = false` | `encrypted = true` | CKV_AWS_3 |
| No wildcard IAM | `Action` and `Resource` set to `*` | Only the S3 actions needed | CKV_AWS_62 |

Each policy is checked by conftest, with [custom Rego rules](policy/terraform.rego), and by checkov. No AWS account is needed.

## Run

Requires Docker.

```bash
bash tests/run_policy.sh
```

## Limits

- It covers four common mistakes, not all AWS misconfigurations.
- It reads the Terraform files, not the plan, so values from variables or modules are not seen.
- The Terraform is an example and is never applied.

## License

[MIT](LICENSE)
