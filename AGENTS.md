# wirebench-tui

Offline-first Linux TUI workbench that inspects, edits, replays and diffs HTTP, gRPC, JSON-RPC and webhook captures, written in Blood. What leaves it: the `wirebench-tui` binary.

## Where things live

| Folder | What it holds |
|---|---|
| `stages/` | the staged pipeline, in execution order |
| `_shared/` | factory: toolchain, architecture, design system, CLI contract |
| `_templates/` | blank contract starters |
| `_tools/` | workspace checks (`links.py`) |
| `core/` | pure Blood package (`caps: []`): codec, engine, TUI state and renderer |
| `app/` | effectful Blood package: network, files, CLI, terminal host |
| `fixtures/` | sample captures, collections and environments |
| `tests/` | end-to-end script and its local mock servers |
| `docs/` | screenshots for the README |

The original brief is [PLAN.md](PLAN.md).

## Route by what just happened

| If | Go to | Then stop at |
|---|---|---|
| the brief changed | [00_intake](stages/00_intake/CONTEXT.md) | its check |
| intake passed, or the toolchain changed | [01_context](stages/01_context/CONTEXT.md) | its check |
| context passed | [02_plan](stages/02_plan/CONTEXT.md) | its check |
| plan passed | [03_build](stages/03_build/CONTEXT.md) | its check |
| build passed | [04_review](stages/04_review/CONTEXT.md) | its check |
| changing pure code | [core](core/CONTEXT.md) | `blood test core` |
| changing I/O, CLI or the terminal host | [app](app/CONTEXT.md) | `tests/e2e.sh` |
| changing how it looks | [design system](_shared/design-system.md) | render tests in `core/` |
| asked for status | scan `stages/*/output/` and any `check.md` | report what exists |

## The one rule

Nothing moves to the next stage until the last one's check passes. Sockets, clocks and files are touched only in `app/`.
