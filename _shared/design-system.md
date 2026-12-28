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
| `LINK` | `#c98bff` | names, keys, PATCH, non-HTTP protocols |
| `INFO` | `#5cb8ff` | PUT |

## Layout

Arranged like Postman, at the owner's request; the palette stays Blackice.

- Row 0: `◉ WIREBENCH`, activity and session counts; at the right the environment (`ENV: name ▾`) and `MASKED`.
- Left 28%: the list. A search box, the file as the collection, then one row per request: method, name, status code, mark.
- Right, from the top: the open request's name; the request line (method, target, Send button) with the resolved target under it; the request pane (40% of the rest); the response pane.
- Request tabs: Params, Headers, Body, Variables. Until one is chosen, the first with content is shown: body, then params, then headers.
- Response tabs: Body, Headers, Diff, Split. Status, time and size sit under them.
- At 100×30 and up, tabs have their own line with a `━` underline in `BRAND`. Below that they sit in the pane's border.
- Params, headers and variables are KEY │ VALUE tables, the key taking 34%.
- Last row: footer keys in `GO`, labels in `MUTE`, joined by ` · `. A notice or question takes its place in `WARN`.
- Smallest size 80×24. Below it only `need 80×24, have W×H` shows.

## Methods

GET `GO`, POST `WARN`, PUT `INFO`, PATCH `LINK`, DELETE `BAD`, others `MUTE`. The method's name is always written, so colour is never the only sign. `{{VARIABLES}}` in the request line are `WARN`.

## Marks

`·` not sent, `◌` running, `✓` answered, `!` refused, `✗` no answer, `=` same, `≠` drift. Each has its own shape, so colour is never the only sign.

## Rules

- The selected row is `BRAND` mixed 18% into `PANEL`, with `▌` in `BRAND`.
- The focused box has a `BRAND` border.
- Width counts terminal cells: wide characters take two.
