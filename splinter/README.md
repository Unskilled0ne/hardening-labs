# splinter

Finds a buffer overflow in C code with libFuzzer and AddressSanitizer.

```c
unsigned char len = data[0];
char buf[16];
memcpy(buf, data + 1, len);   // overflow when len > 16
```

The fuzzer must crash the [vulnerable parser](src/parse.c) and find nothing in the [fixed one](src/parse_fixed.c) after one million runs. The fix checks the length before copying.

## Run

Requires Docker.

```bash
docker run --rm -v "$PWD":/w -w /w \
  silkeh/clang@sha256:f5ce959d91f059acf5a4b3f1c19f46713c4b2881c7d7cd1d5143ca1d1412277f \
  bash tests/run_fuzz.sh
```

## Limits

- Finding no crash does not prove that the code has no bugs.
- Runs are short. Real fuzzing takes much longer.
- Logic errors that do not crash are not found.

## License

[MIT](LICENSE)
