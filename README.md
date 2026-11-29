# Native release code generation fails for a V128 field in a MoonBit value type

A `#valtype` tuple struct containing a `V128` and an `Int32` causes MoonBit to emit invalid C for the native release build. The executable constructs the value type in a non-inlined function, reads both fields, and prints the bitmask plus the integer field. It needs only the bundled `moonbitlang/core/simd` package. [main.mbt](main.mbt)

## Reproduce

Use a MoonBit toolchain that includes `moonbitlang/core/simd`. Run these commands from the repository root.

```sh
moon version --all
moon check --target native --deny-warn
moon build --target native --release
```

**Expected.** The release build succeeds. Running the executable prints `65535` because all sixteen byte lanes have their high bit set and the integer field is zero.

**Actual.** The MoonBit check passes. The native release build fails when GCC compiles the generated C.

```text
error: incompatible types when initializing type ‘long unsigned int’ using type ‘moonbit_v128_t’ {aka ‘__m128i’}
error: incompatible types when assigning to type ‘moonbit_v128_t’ {aka ‘__m128i’} from type ‘moonbit_v128_storage_t’
```

The emitted struct declares the vector field as `moonbit_v128_storage_t`. Construction supplies a `moonbit_v128_t` directly to the storage-field initializer. The field read assigns the storage struct directly to a vector variable. Clang also rejects the emitted C.

## Control runs

Both commands print `65535` with the reproduction source as written.

```sh
moon run . --target native
moon run . --target wasm --release
```

Removing just the `#valtype` line also lets `moon run . --target native --release` print `65535`.

## GitHub Actions results

The 2026-11-29 run at commit `9541fcf` used Moon `0.1.20261127` (`e7779a8`) and moonc `v1.0.0-rc1+b11cf1d76-nightly` on every runner. All four jobs reproduced the generated-C type mismatch in native release. Each control printed `65535`. [Run and diagnostic artifacts](https://github.com/justjavac/moonbit-v128-valtype-native-repro/actions/runs/46213464991)

| Runner | C compiler | Native check | Native release | Native debug | Wasm release | Native release without `#valtype` |
| --- | --- | --- | --- | --- | --- | --- |
| Linux x64 (`ubuntu-24.04`) | GCC 13.3.0 | Passed | Reproduced | `65535` | `65535` | `65535` |
| Linux ARM64 (`ubuntu-24.04-arm`) | GCC 13.3.0 | Passed | Reproduced | `65535` | `65535` | `65535` |
| macOS ARM64 (`macos-15`) | Apple Clang 17.0.0 | Passed | Reproduced | `65535` | `65535` | `65535` |
| Windows x64 (`windows-latest`) | MSVC 19.52.37029 | Passed | Reproduced (C2440) | `65535` | `65535` | `65535` |

GCC and Apple Clang report incompatible vector and storage types. MSVC reports the same conversion errors as C2440. The workflow treats matching C diagnostics as a successful reproduction and saves the raw build logs for each runner.

## Original local reproduction

- Moon `0.1.20261126` (`ccd306a`) and moonc `v1.0.0-rc1+3c0520448` (2026-11-26)
- Linux x86-64 on WSL2, kernel `6.6.87.2-microsoft-standard-WSL2`
- GCC `13.3.0` for the native build and Clang `18.1.3` for a syntax check of the emitted C
