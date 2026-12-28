# architecture - who decides, who acts

```
file ─▶ app/io/files ─▶ core/codec ─▶ core/engine ─▶ app/io/run ─▶ app/io/net ─▶ server
                            │              │
                            ▼              ▼
                     redact, diff ─▶ core/tui or core/report ─▶ screen, stdout, file
```

## Rules

1. `core/` has `caps: []` and no function with a `needs` clause. Time comes in as a number, randomness as a seed.
2. `app/` holds no decision that a test without sockets could check. Move it to `core/`.
3. Everything that is written, printed or shown passes `wb.codec.redact` first. There is no switch to export unmasked.
4. A missing `{{NAME}}` is an error on that request. Nothing is sent.
5. A bad record is reported with its line and left out. It never stops the file.
6. A failed request is a `ReplayResult` with `error` set, never a trap.
7. Files are replaced by temporary file and rename.
8. The listener binds 127.0.0.1 only.

## Modules

| Path | Job |
|---|---|
| `core/src/types.blood` | `Envelope`, `ReplayResult`, `DiffReport`, `Environment` |
| `core/src/codec/json.blood` | parse, canonical form, pretty form |
| `core/src/codec/template.blood` | `{{NAME}}` and its errors |
| `core/src/codec/redact.blood` | the masking policy |
| `core/src/codec/diff.blood` | JSON, header and line differences |
| `core/src/codec/envelope.blood` | one record as a JSON line |
| `core/src/codec/capture.blood` | streaming JSONL reader, sequence gaps |
| `core/src/codec/collection.blood` | format detection; `.http`, JSON, YAML, HAR |
| `core/src/engine/replay.blood` | queue, concurrency, pace, jitter, retry |
| `core/src/engine/baseline.blood` | run against saved run |
| `core/src/cli.blood`, `core/src/report.blood` | arguments, exit codes, reports |
| `core/src/tui/` | cell grid, state, renderer |
| `app/src/io/` | files, network, replay loop, listener |
| `app/src/tui/host.blood` | terminal, background worker, cancel |

## Redaction order

Masking happens after variables are filled in and before anything is compared, saved or drawn. So a secret that rotates between two runs is not drift, and a snapshot can be shared. Masking twice changes nothing.

What it covers: secret header names; secret keys at any depth, in any spelling (`access_token`, `accessToken`), also inside JSON held in a string; URL user info and query; form bodies; cut-off JSON; bearer and basic credentials in free text; the values of secret-named variables wherever they appear; and whatever `--redact` adds.
