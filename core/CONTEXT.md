# core - the pure package

One job: every decision the workbench makes, with no way to touch the outside world. `caps: []` in `package.blood` and the absence of `needs` clauses enforce it.

| Folder | Job |
|---|---|
| `src/codec/` | parse, interpolate, redact, diff, serialize |
| `src/engine/` | replay queue, retry and pacing state, baseline comparison |
| `src/tui/` | theme, cell frame, view state, renderer |

Rules: `../_shared/architecture.md`; for `src/tui/` also `../_shared/design-system.md`.

## Check
`blood test core` passes, and `grep -rn 'needs {' core/src` prints nothing.
