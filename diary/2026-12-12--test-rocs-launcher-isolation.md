---
summary: "AK10366: guard the ROCS launcher’s interpreter boundary without another Python installation."
read_when:
  - "Changing the L1 or L2 ROCS launcher or its company hook."
type: "reference"
---

# 2026-12-12 — Check launcher isolation automatically

## What I did

- Added a disposable `uv` probe to `scripts/check-l0-rocs-consumer.sh`, already run by L0 guardrails. It exercises L1 with and without a company hook and the four L2 sources with their default pin substituted. Neither shared core nor network is needed.
- Checked that `UV_PYTHON` is absent, unrelated `ROCS_OUTPUT_ROOT` survives, and the complete `run --frozen --project …` invocation preserves a space-containing path, a spaced argument and an empty argument.
- Replayed the separate real offline probe with Python 3.12 and 3.14 in both orders. The pinned venv survived failed dependency resolution in each case.

## What surprised me

The prior guard passed when L1 and its fixture both leaked the override. Removing isolation at L1 or L2, moving the unset before the company hook, or adding a stray argument now fails in disposable mutant copies.

## Pattern

Keep ordinary checks at the exec boundary. Keep the two-interpreter, failed-sync rehearsal separate for machines with both minors already installed.
