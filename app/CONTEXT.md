# app - the effectful edge

One job: carry out what `core/` decides.

| Path | Job |
|---|---|
| `src/io/` | HTTP, JSON-RPC and gRPC calls, webhook listener, files |
| `src/tui/` | terminal host: keys in, frames out, background replays |
| `src/main.blood` | subcommands and exit codes |

Rules: `../_shared/architecture.md`, `../_shared/cli-contract.md`.

## Check
`tests/e2e.sh` exits 0.
