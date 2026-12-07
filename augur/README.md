# augur

**API contract testing that proves it catches a spec-breaking API and clears a conformant one.**

`augur` fuzzes an API against its own OpenAPI schema with
[Schemathesis](https://schemathesis.readthedocs.io/) and proves the gate works
both ways on two APIs that share one spec but differ in whether they honour it:

- [`api/vulnerable/`](api/vulnerable) — endpoints that violate their own contract
- [`api/clean/`](api/clean) — the remediated twin

The gate must **fail the vulnerable API and pass the clean one.** CI runs it on
every push. Schemathesis loads each app in-process (ASGI), so there is no server
to flake and the run is deterministic (fixed Hypothesis seed).

```
vulnerable API  ─► schemathesis ─► contract violations found → FAIL
clean API       ─► schemathesis ─► conforms                   → PASS
```

## What it checks

Schemathesis derives test cases from the OpenAPI schema and runs its full check
suite — including **response-schema conformance**, **status-code conformance**
and **server errors (5xx)** — against every operation.

| Endpoint | Documented | Vulnerable app does | Caught by |
|---|---|---|---|
| `GET /items/{item_id}` | 200 `{id:int, name:str}` | returns an undocumented **500** | status-code conformance / server error |
| `GET /health` | 200 `{status:str}` | returns `{status: 123}` (wrong type) | response-schema conformance |

The clean app returns exactly what each endpoint advertises, so every generated
case conforms.

## Run it

Requires Docker.

```bash
docker build -t augur .
docker run --rm augur
```

Expected tail:

```
 augur contract gate: 2 passed, 0 failed
```

## Layout

```
api/vulnerable/app.py   FastAPI app that breaks its own contract
api/clean/app.py        the conformant twin
tests/run_contract.sh   the two-way proof (vulnerable must fail, clean must pass)
Dockerfile              FastAPI + Schemathesis, pinned
.github/workflows/      CI: the contract gate + shellcheck
```

## Limits (what this does and does not prove)

- **It proves contract conformance, not business-logic security.** Schemathesis
  finds where an API deviates from its declared schema (wrong status, wrong
  shape, unhandled 5xx) and injects malformed inputs; it does not reason about
  authorization logic, tenant isolation, or whether a *documented* behaviour is
  itself unsafe. Those need targeted tests on top.
- **Coverage is schema-driven.** Operations, parameters and types the spec does
  not describe are not explored; the quality of the fuzzing is bounded by the
  quality of the OpenAPI document.
- **The run is pinned for determinism.** A fixed Hypothesis seed and pinned tool
  versions make CI stable; widening the example budget or varying the seed will
  explore more and is the right move when hunting for new defects.
- **The APIs are minimal fixtures** — two endpoints to exercise the gate, not a
  real service.

## License

MIT — see [LICENSE](LICENSE).
