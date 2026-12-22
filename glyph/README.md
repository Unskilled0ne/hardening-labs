# glyph

Stops look-alike usernames, such as `ａdmin` in place of `admin`.

Names are normalised with Unicode NFKC and case folding before they are compared.

| Input | Simple check | Safe check |
|---|---|---|
| `ａdmin` (fullwidth a) | Allowed | Blocked |
| `ADMIN`, `Admin` | Blocked | Blocked |
| `alice` | Allowed | Allowed |

The code is in [`glyph.py`](glyph.py).

## Run

Requires Docker.

```bash
bash tests/run_unicode.sh
```

## Limits

- Letters from other alphabets, such as Cyrillic `а`, are not caught. That needs a confusables check (Unicode TR39).
- Registration, login and uniqueness checks must all use the same normalised name.
- The unsafe function exists only for the test.

## License

[MIT](LICENSE)
