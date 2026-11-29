# MoonBit native release fails for `#valtype` with a `V128` field

**Reproduced on Linux x64, Linux ARM64, macOS ARM64, and Windows x64.** `moon check` passes on all four runners. The native release C compiler rejects the generated code.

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

## GitHub Actions results

The CI run at commit `9541fcf` reproduced the type mismatch with GCC 13.3.0, Apple Clang 17.0.0, and MSVC 19.52.37029. All four runners printed `65535` in each of these controls. [Run and compiler logs](https://github.com/justjavac/moonbit-v128-valtype-native-repro/actions/runs/46213464991)

- Native debug with `moon run . --target native`
- Wasm release with `moon run . --target wasm --release`
- Native release after removing `#valtype`
