# phalanx

Checks Kubernetes manifests for insecure settings before deployment.

There are two versions of the same Deployment. The checks must reject the [insecure one](manifests/insecure) and accept the [secure one](manifests/secure).

| Control | Insecure | Secure |
|---|---|---|
| Privileged container | `privileged: true` | `privileged: false` |
| Privilege escalation | Not set | `allowPrivilegeEscalation: false` |
| User | Root | Non-root, ID 10001 |
| Root filesystem | Writable | Read-only |
| Capabilities | Default | All dropped |
| Image | `nginx:latest` | Pinned tag and digest |
| Resource limits | None | CPU and memory |
| Host files | `hostPath: /` | `emptyDir` only |

conftest checks all of these with [custom Rego rules](policy/kubernetes.rego), and kube-score checks most of them again. No cluster is needed.

## Run

Requires Docker.

```bash
bash tests/run_lint.sh
```

## Limits

- It checks files only. A cluster also needs admission control, such as Kyverno.
- kube-score checks that need other objects, such as a NetworkPolicy, are turned off.
- It does not cover the full Pod Security Standards.

## License

[MIT](LICENSE)
