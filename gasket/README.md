# gasket

A JavaScript deep merge that is safe from prototype pollution.

Merging untrusted JSON can write to `Object.prototype` through keys such as `__proto__`. Every object in the process is then affected.

| Call | Input | Result |
|---|---|---|
| `mergeUnsafe` | `__proto__` | Every object is polluted |
| `mergeSafe` | `__proto__` | Blocked |
| `mergeSafe` | `constructor.prototype` | Blocked |
| `mergeSafe` | Normal nested object | Merged |

`mergeSafe` skips `__proto__`, `constructor` and `prototype`, and copies only the object's own properties. The code is in [`gasket.js`](gasket.js).

## Run

Requires Docker.

```bash
bash tests/run_protopollute.sh
```

## Limits

- Only merging is covered. Other code that writes keys from user input needs the same check.
- Validating input against a schema, or using `Map` or `Object.create(null)`, is a stronger fix.
- `mergeUnsafe` exists only for the test.

## License

[MIT](LICENSE)
