# weir

Rate limiting with nginx.

The test sends 20 requests at once to two endpoints.

| Endpoint | Limit | Result |
|---|---|---|
| `/ok.txt` | 1 request per second, burst of 4 | About 5 succeed, the rest get 429 |
| `/open.txt` | None | All succeed |

The configuration is in [`conf/default.conf`](conf/default.conf).

**Note:** nginx does not rate limit a location that uses `return 200`, because `return` runs before `limit_req`. The endpoints serve files for this reason.

## Run

Requires Docker with Compose.

```bash
bash tests/run_ratelimit.sh
```

## Limits

- Limits are per IP address. Users behind one address share a limit, and a botnet can avoid it.
- Recovery after a burst is not tested.

## License

[MIT](LICENSE)
