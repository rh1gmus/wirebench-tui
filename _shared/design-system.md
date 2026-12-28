# design-system - RS Blackice, as in btwalk

The brief (`PLAN.md`, section 3) names a grey palette. The owner then asked for the look of `/btwalk`, so this palette replaces it. The source is `/btwalk/app/internal/tui/render.go`; the values live in `core/src/tui/frame.blood`.

| Name | Hex | Use |
|---|---|---|
| `BG` | `#06040a` | screen |
| `PANEL` | `#0e0a17` | boxes |
| `LINE` | `#2b1d45` | borders, separators |
| `BRAND` | `#a53cff` | focus, selection, running |
| `GO` | `#4dff91` | good, keys in the footer |
| `WARN` | `#ffb84d` | drift, refusals, questions |
| `BAD` | `#ff5c7a` | failures, secrets shown |
| `MUTE` | `#8f80b0` | labels, metadata |
| `INK` | `#e4dcf5` | text |
| `BRIGHT` | `#f3ecff` | titles |
| `LINK` | `#c98bff` | methods, names |

## Layout

- Row 0: `◉ WIREBENCH`, then pills for environment and activity, then the file and `MASKED` at the right.
- Four tiles (requests, replayed, drift, selected) when the screen is at least 100×30. Below that the panes get the rows.
- Left 28%: the list. Right: request over response, half each.
- Last row: footer keys in `GO`, labels in `MUTE`, joined by ` · `. A notice or question takes its place in `WARN`.
- Smallest size 80×24. Below it only `need 80×24, have W×H` shows.

## Marks

`·` not sent, `◌` running, `✓` answered, `!` refused, `✗` no answer, `=` same, `≠` drift. Each has its own shape, so colour is never the only sign.

## Rules

- The selected row is `BRAND` mixed 18% into `PANEL`, with `▌` in `BRAND`.
- The focused box has a `BRAND` border.
- Width counts terminal cells: wide characters take two.
