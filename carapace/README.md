# carapace

Builds the same service as an insecure and a hardened container image, then scans both.

The scanners must reject the [insecure image](images/insecure) and accept the [hardened one](images/secure).

| Scanner | Checks | Finds in the insecure image |
|---|---|---|
| hadolint | Dockerfile | `latest` tag, unpinned packages |
| trivy | OS packages and secrets | Known vulnerabilities, AWS key in `ENV` |
| dockle | CIS Docker Benchmark | Credential in `ENV`, runs as root |

The hardened image uses a multi-stage build, pinned base images and distroless. It runs as a non-root user and has no shell or package manager.

## Run

Requires Docker. The scanners use the Docker socket.

```bash
bash tests/run_scan.sh
```

## Limits

- trivy checks OS packages and secrets here, not the Go standard library.
- The number of findings changes as vulnerability databases are updated.
- The AWS key is fake.

## License

[MIT](LICENSE)
