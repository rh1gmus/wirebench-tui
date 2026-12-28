# cli-contract - commands, exit codes, file formats

`wirebench-tui --help` lists every option; its text is `core/src/cli.blood`. This file holds what scripts rely on.

## Exit codes

| Code | Meaning |
|---|---|
| 0 | done |
| 1 | usage or file error; nothing was compared |
| 2 | drift, only with `--fail-on-drift` |
| 3 | at least one request got no answer; wins over 2 |

A 4xx or 5xx answer is an answer. A request missing from the run is drift; one missing from the baseline is not.

## Streams

Reports go to standard output, everything else to standard error. With `--no-timing`, equal runs give equal bytes, except for headers such as `Date` that the server changes.

## Records

A capture is JSONL, one record a line:

```json
{"id":"a","timestamp":"…","protocol":"http","target":"http://…","headers":[["Accept","*/*"]],"body":"","meta":{"method":"GET"}}
```

- `protocol`: `http`, `grpc`, `jsonrpc` or `webhook`.
- `meta.response.status`, `meta.response.body` and `meta.response.header.NAME` hold a recorded answer.
- `meta.seq` numbers the records; a jump is reported.
- `meta.http_version: "2"` sends the request over HTTP/2.
- A saved run holds `{"envelope_id","status_code","latency_ms","headers","body","error"}` lines.
- Bytes that are not text are `base64:…`. A gRPC body has one base64 message per line.

## Collections

```http
@BASE_URL = http://localhost:8080
### list users
GET {{BASE_URL}}/users
```

`JSONRPC <url>` and `GRPC <host:port/pkg.Service/Method>` take the place of the method. JSON and YAML collections have `requests` and `environments`; see `fixtures/collection.yaml`.
