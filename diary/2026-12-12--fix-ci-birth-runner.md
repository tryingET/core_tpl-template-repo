---
summary: "AK10365: restore the hosted birth sandbox after the ubuntu-latest image changed."
read_when:
  - "Changing the GitHub-hosted runner for either L0 birth path."
type: "reference"
---

# 2026-12-12 — Keep both birth jobs on Ubuntu 24.04

## What I found

`ubuntu-latest` moved between the green parent run (41620547236, Ubuntu
24.04 image 20261025.353.1, bubblewrap 0.9.0) and run 48928065296 (Ubuntu
26.04 image 20261129.15.1, bubblewrap 0.11.1). All six workers in the latter
failed the UID-map probe before any of the 33 slots ran. This isolates an
image compatibility boundary, not a particular kernel or package defect.

## What changed

- Select `ubuntu-24.04` for serial and candidate jobs. Keep the aggregate,
  which does not provision a birth sandbox, on its existing runner.
- Assert both labels and require the sandbox step unconditionally before
  checks. The contracts failed on each rolling label independently and
  passed under the pinned Copier 9.11.1 harness after the change.
- Leave the AppArmor rule, real bwrap smoke test, slot schedule, evidence
  retention and aggregate unchanged. No host-wide security policy change.

## How to verify

A local smoke test cannot establish hosted compatibility. Require the full
local gate followed by all six hosted workers, 33 successful slot runs and
uploads, and the correlated aggregate for the exact pushed commit. Keep the
run receipt in AK; do not infer success from provisioning alone.
