# gasket

**A deep-merge that can't pollute `Object.prototype` — prototype pollution proven blocked both ways in CI.**

Prototype pollution is a JavaScript-specific bug with process-wide blast radius:
a deep-merge that copies keys like `__proto__` or `constructor.prototype` from
attacker-controlled JSON writes onto `Object.prototype`, so **every** object
suddenly carries the attacker's properties — flipping access-control flags,
poisoning defaults, sometimes reaching RCE. `gasket` shows a naive merge
**polluting every object**, then shows the safe merge refusing the dangerous
keys — on every push.

```
mergeUnsafe({}, {"__proto__": {"polluted": "yes"}})        ─► ({}).polluted === "yes"  → POLLUTION (the risk)
mergeSafe(  {}, {"__proto__": {"polluted": "yes"}})        ─► ({}).polluted undefined   → BLOCKED
mergeSafe(  {}, {"constructor": {"prototype": {…}}})        ─► ({}).polluted undefined   → BLOCKED
mergeSafe(  {a,c:{d}}, {b,c:{e}})                           ─► {a, c:{d,e}, b}           → OK
```

## How it works

[`gasket.js`](gasket.js):

- **`mergeSafe(target, source)`** — skips the forbidden keys `__proto__`,
  `constructor` and `prototype`, and copies only the source's **own**
  enumerable properties (`hasOwnProperty`). Inherited/polluting keys never get
  written, so `Object.prototype` is untouched.
- **`mergeUnsafe`** — a naive recursive merge, included only to demonstrate the
  pollution in the tests. The test cleans up `Object.prototype` between cases.

## Run it

Requires Docker.

```bash
bash tests/run_protopollute.sh
```

Expected tail:

```
 gasket prototype pollution: 5 passed, 0 failed
```

## Layout

```
gasket.js               mergeSafe (key-guarded) + mergeUnsafe (the demo)
tests/test_gasket.js    the two-way proof (pollution demonstrated, then blocked; benign merge works)
tests/run_protopollute.sh runs it in a pinned Node image
.github/workflows/      CI: the prototype-pollution proof + shellcheck
```

## Limits (what this does and does not prove)

- **A key blocklist is the floor, not the ceiling.** Stronger structural fixes:
  build result objects with `Object.create(null)` (no prototype to pollute),
  use a `Map` instead of a plain object for untrusted keys, or `Object.freeze`
  the prototypes you rely on. Prefer those where the data model allows.
- **Validate the shape, don't just merge.** A schema validator (ajv, zod) that
  rejects unexpected keys removes the merge-the-whole-body pattern that makes
  this class of bug possible (see the companion `stencil` mass-assignment repo).
- **It covers the own-key/forbidden-key vector.** Pollution can also arrive via
  `JSON.parse` reviver misuse, `lodash.set`-style path writes, or query-string
  parsers; apply the same guard at every sink that writes computed keys.
- **`mergeUnsafe` is a teaching device** that must never ship.

## License

MIT — see [LICENSE](LICENSE).
