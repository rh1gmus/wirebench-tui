#!/usr/bin/env bash
# End-to-end checks of the built binary against tests/mock.py. Loopback only.
# Needs python3, curl and tmux. Usage: tests/e2e.sh [path to wirebench-tui]
set -u
cd "$(dirname "$0")/.."
BIN=$(realpath "${1:-./wirebench-tui}")
T=$(mktemp -d)
SOCK="wirebench-e2e-$$"
PASS=0 FAIL=0
export TERM=xterm-256color COLORTERM=truecolor

python3 tests/mock.py 8099 8098 >"$T/mock.log" 2>&1 &
MOCK=$!
cleanup() { kill "$MOCK" 2>/dev/null; tmux -L "$SOCK" kill-server 2>/dev/null; rm -rf "$T"; }
trap cleanup EXIT
for _ in $(seq 50); do grep -q ready "$T/mock.log" && break; sleep 0.1; done

ok() { if [ "$2" = "$3" ]; then PASS=$((PASS + 1)); else FAIL=$((FAIL + 1)); echo "FAIL $1: expected [$2], got [$3]"; fi; }
has() { if grep -qF -- "$2" "$3"; then PASS=$((PASS + 1)); else FAIL=$((FAIL + 1)); echo "FAIL $1: no [$2] in:"; head -40 "$3"; fi; }
hasnt() { if grep -qE -- "$2" "$3"; then FAIL=$((FAIL + 1)); echo "FAIL $1: found [$2] in:"; grep -nE -- "$2" "$3" | head -5; else PASS=$((PASS + 1)); fi; }
run() { timeout 60 "$BIN" "$@" >"$T/out" 2>"$T/err"; echo $?; }
SECRETS='tok-fixture|fixture-key|fixture-hunter2|fixture-card|fixturesignature|server-secret'

# --- replay ---
ok "replay exits 0" 0 "$(run replay --input fixtures/api.http --json --no-timing --save "$T/base.jsonl")"
ok "replay json" "5 0 200 201 404 200 200" "$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d["summary"]["total"], d["summary"]["failed"], *[r["status_code"] for r in d["results"]])' "$T/out")"
hasnt "replay output is masked" "$SECRETS" "$T/out"
hasnt "saved run is masked" "$SECRETS" "$T/base.jsonl"
has "json-rpc answered" '\"result\": 5' "$T/base.jsonl"
has "grpc echoed" 'base64:CgVoZWxsbw==' "$T/base.jsonl"
ok "same run, no drift" 0 "$(run replay --input fixtures/api.http --no-timing --baseline "$T/base.jsonl" --fail-on-drift)"
cp "$T/out" "$T/first"
ok "again" 0 "$(run replay --input fixtures/api.http --no-timing --baseline "$T/base.jsonl" --fail-on-drift)"
ok "equal runs give equal output" "" "$(diff "$T/first" "$T/out")"
curl -s -XPOST http://127.0.0.1:8099/drift >/dev/null
ok "drift exits 2" 2 "$(run replay --input fixtures/api.http --no-timing --baseline "$T/base.jsonl" --fail-on-drift --save "$T/new.jsonl" --junit)"
ok "junit is xml" "testsuite" "$(python3 -c 'import sys,xml.etree.ElementTree as e; print(e.parse(sys.argv[1]).getroot().tag)' "$T/out")"
ok "drift without the flag exits 0" 0 "$(run replay --input fixtures/api.http --baseline "$T/base.jsonl")"
curl -s -XPOST http://127.0.0.1:8099/drift >/dev/null
ok "no answer exits 3" 3 "$(run replay --input fixtures/collection.yaml --env broken)"
has "unset variable is named" 'NOT_SET' "$T/out"
ok "timeout exits 3" 3 "$(printf 'GET http://127.0.0.1:8099/slow\n' >"$T/slow.http"; run replay --input "$T/slow.http" --timeout 300)"
ok "pacing holds" 1 "$(s=$(date +%s%N); run replay --input fixtures/capture.jsonl --pace 300 >/dev/null; echo $(( ($(date +%s%N) - s) / 1000000 >= 600 )))"

cat >"$T/h2.http" <<'H'
### two messages
GRPC 127.0.0.1:8098/echo.Echo/Chat

CgVoZWxsbw==
CgV3b3JsZA==

### plain http/2
POST http://127.0.0.1:8098/anything HTTP/2

hello over h2

### bad grpc body
GRPC 127.0.0.1:8098/echo.Echo/Say

not base64!
H
ok "http/2 and grpc streams" 3 "$(run replay --input "$T/h2.http" --json)"
ok "their answers" "base64:CgVoZWxsbw==|base64:CgV3b3JsZA== hello-over-h2 200 0" "$(python3 -c 'import json,sys; r=json.load(open(sys.argv[1]))["results"]; print(r[0]["body"].replace("\n","|"), r[1]["body"].replace(" ","-"), r[1]["status_code"], r[2]["status_code"])' "$T/out")"
has "grpc body error" 'not base64' "$T/out"

# --- diff ---
ok "diff drift exits 2" 2 "$(run diff --baseline "$T/base.jsonl" --actual "$T/new.jsonl" --fail-on-drift)"
has "diff names the path" '$.users[0].name' "$T/out"
ok "diff json exits 0" 0 "$(run diff --baseline "$T/base.jsonl" --actual "$T/new.jsonl" --json)"
ok "diff json counts" 1 "$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["summary"]["drift"])' "$T/out")"
ok "ignored path is no drift" 0 "$(run diff --baseline "$T/base.jsonl" --actual "$T/new.jsonl" --fail-on-drift --ignore '$.users[*].name')"
ok "missing result is drift" 2 "$(head -3 "$T/base.jsonl" >"$T/short.jsonl"; run diff --baseline "$T/base.jsonl" --actual "$T/short.jsonl" --fail-on-drift)"

# --- damaged input, redact, usage ---
ok "damaged capture still replays" 0 "$(run replay --input fixtures/damaged.jsonl)"
has "corrupt line reported" 'damaged.jsonl:2:' "$T/err"
has "cut-off line reported" 'damaged.jsonl:6:' "$T/err"
has "good records kept" '3 replayed, 0 failed' "$T/out"
head -c 3000000 /dev/urandom >"$T/noise.jsonl"
ok "noise exits 1" 1 "$(run replay --input "$T/noise.jsonl")"
for f in api.http collection.yaml capture.jsonl damaged.jsonl; do
    ok "redact $f" 0 "$(run redact --input "fixtures/$f" --output "$T/clean-$f.jsonl")"
    hasnt "redact $f leaves nothing" "$SECRETS" "$T/clean-$f.jsonl"
done
ok "no such file exits 1" 1 "$(run replay --input "$T/absent")"
ok "bad flag exits 1" 1 "$(run replay --bogus)"
ok "tui without a terminal exits 1" 1 "$(run fixtures/api.http </dev/null)"
ok "help exits 0" 0 "$(run --help)"
ok "unwritable output exits 1" 1 "$(run redact --input fixtures/api.http --output "$T/no/such/dir")"

# --- listen ---
timeout 30 "$BIN" listen --output "$T/hooks.jsonl" --port 8787 --limit 2 2>"$T/listen.err" &
L=$!
for _ in $(seq 50); do grep -q listening "$T/listen.err" && break; sleep 0.1; done
ok "listen answers" 200 "$(curl -s -o /dev/null -w '%{http_code}' -H 'X-Hub-Signature-256: fixturesignature' -d '{"event":"paid","password":"fixture-hunter2"}' 'http://127.0.0.1:8787/hook/a?token=fixture-key-9')"
ok "listen takes any method" 200 "$(curl -s -o /dev/null -w '%{http_code}' -X DELETE http://127.0.0.1:8787/other)"
wait "$L"; ok "listen stops at the limit" 0 $?
ok "two records" 2 "$(wc -l <"$T/hooks.jsonl")"
has "webhook body kept" 'paid' "$T/hooks.jsonl"
hasnt "webhook secrets masked" "$SECRETS" "$T/hooks.jsonl"

timeout --preserve-status -s INT 1 "$BIN" listen --output "$T/hooks.jsonl" --port 8787 2>/dev/null; ok "ctrl-c stops listen with 0" 0 $?

# --- the workbench, in a real terminal ---
tm() { tmux -L "$SOCK" "$@"; }
shot() { tm capture-pane -p -t w >"$T/screen"; }
until_shows() { for _ in $(seq 80); do shot; grep -qF -- "$2" "$T/screen" && break; sleep 0.1; done; has "$1" "$2" "$T/screen"; }
open_tui() { # width height args...
    local w=$1 h=$2; shift 2
    tm kill-server 2>/dev/null
    tm -f /dev/null new-session -d -s w -x "$w" -y "$h" "cd $T; $BIN $*; echo exit=\$?; stty -a | grep -oE -- '-?(icanon|echo)\b' | tr '\n' ' '; sleep 60"
}
for size in "80 24" "120 36" "200 50"; do
    # shellcheck disable=SC2086
    open_tui $size "$PWD/fixtures/api.http"
    until_shows "$size opens" 'REQUESTS'
    ok "$size every row drawn" "${size#* }" "$(wc -l <"$T/screen")"
    hasnt "$size masked" "$SECRETS" "$T/screen"
    tm send-keys -t w R
    until_shows "$size replays the list" '404'
    until_shows "$size goes idle" 'IDLE'
    tm send-keys -t w s
    until_shows "$size asks for a file" 'save masked results to'
    tm send-keys -t w C-u; tm send-keys -t w -l "saved.jsonl"; tm send-keys -t w Enter
    until_shows "$size saves" 'wrote 5 results'
    hasnt "$size save is masked" "$SECRETS" "$T/saved.jsonl"
    curl -s -XPOST http://127.0.0.1:8099/drift >/dev/null
    tm send-keys -t w g; tm send-keys -t w r
    until_shows "$size marks drift" '≠'
    tm send-keys -t w d
    until_shows "$size shows the diff" 'Grace'
    hasnt "$size diff is masked" "$SECRETS" "$T/screen"
    curl -s -XPOST http://127.0.0.1:8099/drift >/dev/null
    tm send-keys -t w q
    until_shows "$size quits cleanly" 'exit=0'
    has "$size terminal restored" ' icanon' <(sed 's/^/ /' "$T/screen")
    has "$size echo restored" ' echo' "$T/screen"
    hasnt "$size alternate screen left" 'REQUESTS' "$T/screen"
done

open_tui 120 36 "$PWD/fixtures/collection.yaml"
until_shows "environments" 'ENV: local'
tm send-keys -t w n
until_shows "next environment" 'ENV: broken'
until_shows "preview follows it" '127.0.0.1:9/users'
tm resize-window -t w -x 80 -y 24; sleep 0.4
until_shows "resize redraws" '└────'
ok "resized frame" 24 "$(wc -l <"$T/screen")"
tm resize-window -t w -x 60 -y 20
until_shows "too small says so" 'need 80×24'
tm resize-window -t w -x 200 -y 50
until_shows "grows back" 'W I R E B E N C H'
tm send-keys -t w C-c
until_shows "ctrl-c quits" 'exit=0'

open_tui 80 24 "$T/slow.http"
until_shows "slow file opens" 'REQUESTS'
tm send-keys -t w r
until_shows "request in flight" 'REPLAYING'
tm send-keys -t w c
until_shows "cancel frees it" 'IDLE'
tm send-keys -t w r
until_shows "can send again" 'REPLAYING'
S=$(date +%s%N); tm send-keys -t w q
until_shows "quit during a request" 'exit=0'
ok "quit does not wait for the answer" 1 "$(( ($(date +%s%N) - S) / 1000000 < 2500 ))"

open_tui 80 24 "$T/slow.http"
until_shows "opens for the signal test" 'REQUESTS'
P=$(tm list-panes -t w -F '#{pane_pid}'); kill -TERM "$(pgrep -P "$P" -f wirebench-tui | head -1)"
until_shows "SIGTERM ends it" 'exit='
has "SIGTERM restores the terminal" ' echo' "$T/screen"
hasnt "SIGTERM leaves the alternate screen" 'REQUESTS' "$T/screen"

echo "e2e: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
