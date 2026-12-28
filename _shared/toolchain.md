# toolchain - what this machine and this Blood release can do

Verified by running it; the evidence is in `stages/01_context/output/context-report.md`.

| Thing | Value |
|---|---|
| Blood | 0.0.25, pre-alpha: no 1.0 stability promise |
| Host CPU | no AVX2, so `blood` runs through a QEMU wrapper and is slow |
| Build flag | `BLOOD_CPU=generic`, or the binary needs AVX2 |
| Packages | `tui`, `http`, `http.tls`, `grpc`, `yaml`, all from Blood's own source |

## Commands

| Do | Run from the root | Takes |
|---|---|---|
| test the pure code | `blood test core` | seconds |
| type-check everything | `blood check app` | 15 s; about 6 min with a cold cache |
| build | `BLOOD_CPU=generic blood build app -o wirebench-tui` | 4 to 8 min |
| test the binary | `tests/e2e.sh` | about 5 s |

`blood check` can pass where `blood build` refuses: ownership in the backend is checked only when building.

## Bindings

- **HTTP/1.1:** `http.ClientFetch`, one buffered request per connection.
- **HTTP/2:** `http.H2Socket`. No automatic fallback, so a request asks for it with `HTTP/2` on its first line.
- **gRPC:** `grpc.Channel`, unary and streaming. No reflection, so bodies are protobuf bytes in base64.
- **TLS:** 1.3 only, from `tls`, which has had no security audit.
- **Addresses:** IPv4 only.
- **Terminal:** `tui` over `terminal`: true colour with fallback, Kitty keys, resize, restore on exit and on signals.

## Language traps met here

- `let` is mutable, there are no imports, and names are written in full.
- A block's last expression is its value, even with `;`. Use `let _ = f()` for `()`.
- `assert x is .Ok(a)` does not keep `a`. Use `let .Ok(a) = x else { ... }`.
- A closure taking an `Option` and called inside a loop passes `check` and fails `build`. Use a `service` instead (`Progress` in `app/src/io/run.blood`).
- `scope_token()` borrowed by a `fork` inside a `loop` is refused. Give the scope its own function (`run_job` in `app/src/tui/host.blood`).
- A grant target may appear once per workspace; all grants sit in `workspace.blood`.
