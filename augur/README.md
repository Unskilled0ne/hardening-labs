# augur

Tests an API against its own OpenAPI specification with [Schemathesis](https://schemathesis.readthedocs.io/).

There are two versions of the API. The test must fail the [broken one](api/vulnerable) and pass the [correct one](api/clean).

| Endpoint | Specification | Broken version | Found by |
|---|---|---|---|
| `GET /items/{item_id}` | 200 with `id` and `name` | Returns 500 | Status code check |
| `GET /health` | `status` is a string | Returns a number | Response schema check |

## Run

Requires Docker.

```bash
docker build -t augur .
docker run --rm augur
```

## Limits

- It checks that the API follows its specification, not authorisation or business logic.
- Anything missing from the specification is not tested.
- The random seed is fixed so that results are repeatable.

## License

[MIT](LICENSE)
