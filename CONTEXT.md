# wirebench-tui - the pipeline

The flow in one line: capture the brief, pin the toolchain, plan the modules, build and test them, then review against the acceptance criteria.

| Stage | Job |
|---|---|
| `00_intake` | turn the brief into requirements |
| `01_context` | record toolchain, bindings, terminal |
| `02_plan` | fix modules, types, test map |
| `03_build` | implement and test the code |
| `04_review` | verify criteria, record the gaps |

The stages are kept locally and not published. Each stage's own `CONTEXT.md` holds its inputs, outputs and check.

Factory (stable, every run): `_shared/toolchain.md`, `_shared/architecture.md`, `_shared/design-system.md`, `_shared/cli-contract.md`
Product (new each run): each stage's `output/`; the code in `core/` and `app/`

Status is whatever exists: a stage is complete when its `output/` holds an artifact and its `check.md` says pass.
