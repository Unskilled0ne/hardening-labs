# lazaret

Scans uploaded files with [ClamAV](https://www.clamav.net/).

The scanner must detect the EICAR test file and pass normal files.

[EICAR](https://www.eicar.org/download-anti-malware-testfile/) is a harmless file that antivirus programs detect on purpose. It is stored as [base64](samples/eicar.b64) and decoded only inside the container.

## Run

Requires Docker. The first run downloads the ClamAV signatures.

```bash
bash tests/run_scan.sh
```

## Limits

- It shows that scanning works, not how much real malware ClamAV detects.
- Signature scanning misses new and packed malware.
- Size limits, archive limits and quarantine are not included.

## License

[MIT](LICENSE)
