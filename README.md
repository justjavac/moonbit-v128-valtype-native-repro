# MoonBit native release fails for `#valtype` with a `V128` field

**The `native` C backend fails to compile this reproducer in release mode on all four CI runners.** `moon check --target native` passes on each runner.

## GitHub Actions results

All rows use the same source and release mode. **Pass** means the program built and printed `65535`.

| Backend | Linux x64 | Linux ARM64 | macOS ARM64 | Windows x64 |
| --- | --- | --- | --- | --- |
| `native` (C) | C compile error | C compile error | C compile error | C compile error |
| `llvm` (experimental) | Pass | Disabled in toolchain | Pass | Pass |
| `wasm` | Pass | Pass | Pass | Pass |
| `wasm-gc` | Pass | Pass | Pass | Pass |

On Linux ARM64, `moon check --target llvm` passed and the release build reported `LLVM backend is disabled`. Native debug and native release with `#valtype` removed both printed `65535` on every runner. CI tested commit `e79c235`. [CI run and raw diagnostics](https://github.com/justjavac/moonbit-v128-valtype-native-repro/actions/runs/46215134334)

## Reproduce

Run from the repository root with Moon `0.1.20261127` and moonc `v1.0.0-rc1+b11cf1d76-nightly`. The program returns a `#valtype` tuple struct with `V128` and `Int32` fields from a non-inlined function. The expected output is `65535`. [Minimal reproducer](main.mbt)

```sh
moon check --target native --deny-warn
moon build --target native --release
```

## What the C compiler rejects

The generated struct stores the field as `moonbit_v128_storage_t`. The initializer supplies a `moonbit_v128_t` directly, and the field read assigns the storage struct directly to a vector variable. MSVC reports both conversions as C2440.

```text
error C2440: 'initializing': cannot convert from 'moonbit_v128_t' to 'uint64_t'
error C2440: '=': cannot convert from 'moonbit_v128_storage_t' to 'moonbit_v128_t'
```
