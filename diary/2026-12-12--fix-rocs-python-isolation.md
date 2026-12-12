---
summary: "AK10266: isolate the shared ROCS interpreter selection from consumer UV_PYTHON."
read_when:
  - "Diagnosing a replaced workspace rocs-cli venv after an offline consumer build."
type: "reference"
---

# 2026-12-12 — ROCS interpreter isolation

A consumer selecting Python 3.14 replaced a disposable 3.12 core venv before a
frozen, offline sync failed on a missing dependency. Version checks alone did
not protect the existing environment. Unset only UV_PYTHON at the handoff to
uv, after any company settings; the core keeps its own Python selection.

`bash tests/rocs-python-isolation.sh 3.12 3.14` reproduced the replacement
before the fix. Afterward the original marker and pyvenv.cfg survived the
same failure for L1 and all four rendered L2 launchers. Also passed with
3.13/3.12, a company hook override, and a multiword argument. The separate
probe keeps the existing hash-sealed generation checks intact. The ROCS
consumer guard and ShellCheck passed. No fleet refresh or shared core change.
