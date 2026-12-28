<div align="center">

# 🩸 wirebench-tui

**Postman's layout, in your terminal, on your own files.**

*A keyboard-first API workbench, built in Blood.*

![version](https://img.shields.io/badge/version-0.1.0-8B0000)
![language](https://img.shields.io/badge/built%20in-Blood-B00020)
![platform](https://img.shields.io/badge/platform-Linux%20x86--64-0B0D10)
![protocols](https://img.shields.io/badge/protocols-4-D29922)
![license](https://img.shields.io/badge/license-GPL--3.0-6E7681)

</div>

---

Send HTTP, gRPC, JSON-RPC and webhook requests, replay whole captures, and see exactly what changed between two runs.

![The workbench: requests on the left, the request line and tabs above the response](docs/workbench.svg)

- **Offline-first.** No account, no cloud, no sync. It reads files you already have and talks only to the servers in them.
- **Four protocols, one list.** HTTP/1.1 and HTTP/2, gRPC, JSON-RPC, and webhooks recorded on your machine.
- **Drift is the point.** Every replay is compared with a baseline, a recorded answer or the last run. JSON is compared by path, not by line.
- **Secrets stay masked.** Tokens, passwords and keys are hidden on screen, in saves, in exports and in reports.
- **Made for CI too.** The same engine runs headless, with JSON or JUnit reports and fixed exit codes.

> [!NOTE]
> [Blood](https://github.com/anomalyco/blood) is a pre-alpha language. Read [the limits](#limits) before you rely on it.

## Quick start

You need the Blood toolchain (built and tested with 0.0.25).

```sh
git clone git@github.com:rh1gmus/wirebench-tui.git
cd wirebench-tui
BLOOD_CPU=generic blood build app -o wirebench-tui   # takes a few minutes
```

Try it against the bundled mock server. Every credential in the fixtures is made up.

```sh
python3 tests/mock.py 8099 8098 &
./wirebench-tui fixtures/api.http
```

Press `R` to send everything, `j` and `k` to look around, `?` for help, `q` to quit.

## See what changed

Send a request twice and press `d`. The answers are compared field by field, and headers that always differ, such as `Date`, are ignored.

![A side-by-side diff of two answers to the same request](docs/diff.svg)

Each request carries a mark, so a long list reads at a glance:

| `·` | `◌` | `✓` | `!` | `✗` | `=` | `≠` |
|---|---|---|---|---|---|---|
| not sent | running | answered | refused | no answer | same | drift |

## Keys

| Key | Does |
|---|---|
| `r` / `R` | send this request / the whole list |
| `c` | cancel a running replay |
| `j` `k` `↑` `↓` | move, or scroll the pane |
| `Tab` | next pane |
| `←` `→` | next tab in the pane |
| `1` `2` `3` `4` | Params, Headers, Body, Variables |
| `d` | body, diff, side-by-side diff |
| `v` | raw or pretty body |
| `i` | edit the request |
| `e` / `n` | edit the environment / switch to the next one |
| `/` `p` `f` | filter by text, protocol, status |
| `m` | show or mask secrets |
| `s` / `x` | save the results / export the requests, both masked |

Edits last for the session. Your files change only when you save or export over them.

## Write a collection

A `.http` file is enough:

```http
@BASE_URL = http://localhost:8080
@API_TOKEN = your-token

### list users
GET {{BASE_URL}}/users?active=true
Authorization: Bearer {{API_TOKEN}}

### add numbers
JSONRPC {{BASE_URL}}/rpc

{"jsonrpc": "2.0", "id": 1, "method": "add", "params": [2, 3]}
```

A request with an unset variable is never sent; the workbench names the variable instead.

It also opens `.json` and `.yaml` collections with several environments ([example](fixtures/collection.yaml)), `.har` files, and `.jsonl` captures. A damaged line in a capture is reported and skipped.

## Use it in CI

Save a run you trust, then fail the build when the API drifts from it:

```sh
wirebench-tui replay --input api.http --save baseline.jsonl
wirebench-tui replay --input api.http --baseline baseline.jsonl --fail-on-drift --junit > report.xml
```

| Exit code | Meaning |
|---|---|
| 0 | done |
| 1 | usage or file error |
| 2 | drift, with `--fail-on-drift` |
| 3 | a request got no answer |

A 4xx or 5xx is still an answer. Skip fields that always change with `--ignore '$.items[*].etag'`.

## The other commands

```sh
# Record webhooks on 127.0.0.1
wirebench-tui listen --output hooks.jsonl --port 8787

# Compare two saved runs without sending anything
wirebench-tui diff --baseline old.jsonl --actual new.jsonl --fail-on-drift

# Write a copy of a capture without its secrets
wirebench-tui redact --input capture.jsonl --output clean.jsonl
```

`wirebench-tui --help` lists every option.

## How masking works

Masking covers secret headers, JSON keys at any depth, URL queries and user info, form bodies, and the values of variables with secret names. Add your own with `--redact NAME` or `--redact '$.path'`.

It runs before anything is compared, so a token that rotates between two runs does not count as drift. `m` shows secrets on screen; no option exports them.

It works from names and patterns, so check a file before you share it. gRPC bodies are the main exception: they are opaque bytes and are **not masked**.

## Limits

- **TLS:** 1.3 only, through a Blood library that has had no security audit.
- **Network:** IPv4 only. HTTP/2 is used only when the request asks for it.
- **gRPC:** no reflection or `.proto` support, so bodies are protobuf in base64. Streaming sends every message first and then reads.
- **Webhooks:** they are masked as they are recorded, so a replayed one fails its signature check.
- **Terminal:** at least 80×24. Tested in tmux; other terminals have not been checked.

## Inside

| Folder | What it holds |
|---|---|
| [`core/`](core/CONTEXT.md) | every decision: parsing, masking, diffing, replay, screen. It has no access to the network, files or clock, and the compiler enforces that |
| [`app/`](app/CONTEXT.md) | the effects: sockets, files, command line, terminal |
| [`fixtures/`](fixtures) | sample collections and captures |
| [`tests/`](tests) | end-to-end script and mock servers |

```sh
blood test core   # pure tests, in seconds
tests/e2e.sh      # drives the built binary; needs python3, curl and tmux
```

More: [architecture](_shared/architecture.md), [CLI contract](_shared/cli-contract.md), [design system](_shared/design-system.md).

## License

[GPL-3.0](LICENSE)
