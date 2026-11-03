---
summary: "tpl-template-repo L0."
read_when:
  - "Read when you need tpl-template-repo l0."
type: "reference"
---

# tpl-template-repo (L0)

> **Frozen (AK decision 196, 2026-11-03):** fixes-only reference implementation until cutover to `core/genesis`; see AGENTS.md.

`core/tpl-template-repo` is the **L0 meta-template** that scaffolds **L1 template repos**.

First validated slice:
- one L1 profile: `template-repo`
- generated L1 repos include CI, hooks, contracts, and five L2 templates (`tpl-agent-repo`, `tpl-project-repo`, `tpl-monorepo`, `tpl-package`, `tpl-org-repo`)

## Operator entrypoint (setup + transition)

If you need one doc for "how do I create repos" and "how do I transition old repos":
- `docs/dev/README.md`
- wikilink: `[[docs/dev/README.md]]`

## Canonical tpl-project-repo map

For the detailed L0 -> L1 -> L2 file contract (deep review + what goes where):
- `copier-template/docs/dev/tpl-project-repo-file-contract.md`
- wikilink: `[[copier-template/docs/dev/tpl-project-repo-file-contract.md]]`

Repo-local work-items in generated `tpl-project-repo` / `tpl-monorepo` repos are now AK-first:
the generated work-items JSON file is a deterministic checked-in projection/mirror, and generated repos use plain installed `ak` for `ak work-items import|export|check`.
When repo-local task-scope snapshots are in play, the same public path fronts `ak task scope show|export`, and frozen `governance/task-scopes/AK-<TASK-ID>.snapshot.json` files are repo-consumption artifacts rather than hand-authored authority.
For the template-side brownfield migration/deprecation path, see `copier-template/docs/dev/task-scope-migration-playbook.md`.

## Canonical engineering contract map

For how `engineering-core` lane metadata, local overrides, and conditional companions such as `engineering-<lane>.ts-quality.md` propagate through generated repos:
- `copier-template/docs/dev/engineering-contract.md`
- wikilink: `[[copier-template/docs/dev/engineering-contract.md]]`

## Quickstart

Generate an L1 repo from L0:

```bash
./scripts/new-l1-from-copier.sh /tmp/holdingco \
  -d repo_slug=holdingco \
  -d l1_org_docs_profile=rich \
  -d l2_org_docs_default=compact \
  -d enable_community_pack=false \
  -d enable_release_pack=false \
  -d enable_vouch_gate=false \
  --defaults --overwrite
```

Set `-d l1_org_docs_profile=rich|compact` to choose how much org structure L1 repositories ship.
Set `-d l2_org_docs_default=compact|rich` to choose the default org-context depth L1 templates use for generated `tpl-project-repo` / `tpl-monorepo` repositories.
Set `-d enable_community_pack=true` for public/community-facing collaboration intake.
Set `-d enable_release_pack=true` for release-please/publish automation baseline.
Set `-d enable_vouch_gate=true` for trust-gated template lines.

## Multi-pass template suffix policy (`.jinja` vs `.j2`)

This repository runs two Copier passes with different template suffixes:

- **L0 -> L1 pass** uses `_templates_suffix: .jinja` (`./copier.yml`).
  - Files under `./copier-template/` that should render in this pass must use `.jinja`.
- **L1 -> L2 pass** uses `_templates_suffix: .j2` (each `./copier-template/copier/*/copier.yml`).
  - Files under `./copier-template/copier/` that should render in this pass must use `.j2`.

Pass-boundary rule:
- never place `.jinja` templates under `./copier-template/copier/`
- never place `.j2` templates directly under `./copier-template/` (outside `./copier-template/copier/`)

`bash ./scripts/check-l0-guardrails.sh` enforces this boundary to prevent accidental cross-pass suffix drift and fails if nested L2 files contain Jinja markers without the `.j2` suffix.

## Pi local session flow

- Start session with: `read @next_session_prompt.md`
- End session with: `/commit` (project-local template at `.pi/prompts/commit.md`)
- Capture raw session notes in `./diary/` (repo-local KES rule)
- Crystallize via KES flow: `Session output -> diary/ -> docs/learnings/ -> tips/meta/`

## Deterministic ROCS launcher (agent-safe)

Use the wrapper instead of ad-hoc inline scripting:

```bash
./scripts/rocs.sh version
./scripts/rocs.sh validate --repo .
```

Resolution order (automatic):
1. explicit `ROCS_BIN`
2. vendored `./tools/rocs-cli`
3. this repo if it is `rocs-cli`
4. workspace core `~/ai-society/core/rocs-cli`
5. `rocs` on `PATH`

Diagnostics:

```bash
./scripts/rocs.sh --doctor
./scripts/rocs.sh --which
```

## Agent Kernel command flow

Use plain installed `ak` when operating on repo-local AK tasks or task-scope snapshots:

```bash
ak task show 546
ak task scope show <TASK-ID>
mkdir -p governance/task-scopes && ak task scope export <TASK-ID> > governance/task-scopes/AK-<TASK-ID>.snapshot.json
```

Author explicit task scope in AK. Frozen `governance/task-scopes/AK-<TASK-ID>.snapshot.json` files are repo-consumption exports; hand-authored `AK-*.json` manifests are transitional scaffolding only.

## AK launcher distribution simplification

Generic copied AK launcher/build bundles are being removed from templates, fixtures, and generated repos.
The public/operator path is plain installed `ak`, and template guidance should stay aligned to that surface rather than preserving copied repo-local launcher-resolution logic.

## Organization docs profiles (L1 vs L2)

- `l1_org_docs_profile=rich` (default): generated L1 repositories include a richer `docs/org/` structure for organization-level governance and strategy artifacts.
- `l1_org_docs_profile=compact`: generated L1 repositories keep only a compact org baseline.
- `l2_org_docs_default=compact` (default): generated L1 templates default generated `tpl-project-repo` / `tpl-monorepo` repositories to a compact org-context snapshot.
- `l2_org_docs_default=rich`: generated L1 templates default generated `tpl-project-repo` / `tpl-monorepo` repositories to a richer org-context pack.

Generated `tpl-project-repo` / `tpl-monorepo` repositories can still override with `-d org_docs_profile=compact|rich` at generation time.

## Community pack (optional by profile)

When `enable_community_pack=true`, generated L1 template repositories include:
- `.github/ISSUE_TEMPLATE/` issue forms
- `.github/pull_request_template.md`
- `CODE_OF_CONDUCT.md`
- `SUPPORT.md`

Defaults stay conservative (`false`) for internal/private template lines.

## Release pack (optional by profile)

When `enable_release_pack=true`, generated L1 template repositories include:
- release workflows (`release-please`, `release-check`, `publish`)
- release metadata (`.release-please-config.json`, `.release-please-manifest.json`)
- baseline release/security docs (`CHANGELOG.md`, `SECURITY.md`)
- release helper scripts (`scripts/release/check.sh`, `scripts/release/publish.sh`)

Defaults stay conservative (`false`) and should be enabled when repository governance requires release automation.
Current L2 archetypes (`tpl-agent-repo`, `tpl-org-repo`, `tpl-project-repo`, `tpl-monorepo`) still inherit `enable_community_pack`, `enable_release_pack`, and `enable_vouch_gate` as compatibility metadata only; they do not scaffold extra L2 overlay files yet.

Run full L0 validations:

```bash
bash ./scripts/check-l0.sh
```

Optional focused checks:

```bash
bash ./scripts/check-supply-chain.sh
bash ./scripts/check-l0-generation.sh
bash ./scripts/check-l0-adversarial.sh
bash ./scripts/check-l0-fixtures.sh
```

## Recursion policy (bounded)

Layer map:
- **L0**: `tpl-template-repo`
- **L1**: template repos generated from L0
- **L2**: product repos generated from L1 templates

Allowed edges:
- `L0 -> L1`
- `L1 -> L2`

Forbidden edges:
- `L1 -> L0`
- `L2 -> L1`
- any cycle

## Guardrails encoded in this repo

- `scripts/check-l0-guardrails.sh`: validates required artifacts + recursion policy + contract presence.
- `scripts/check-l0-generation.sh`: renders a sample L1 repo, runs its checks, and verifies idempotency.
- `scripts/check-l1-ontology-gate.sh`: exercises the L1 full-CI manifest refusal and positive controls through the real entrypoint; the ROCS consumer checks include it.
- `scripts/check-l0-adversarial.sh`: stress-tests operator surfaces (git worktrees, lane bootstrap adoption previews, migration portability, deep repo census).
- `contracts/layer-contract.yml`: canonical L0 contract DSL for layer transitions.

L1 `scripts/ci/full.sh` permits the empty or `.gitkeep`-only tracked ontology skeleton without a manifest.
Once the index tracks any other ontology path, a missing, deleted or renamed `manifest.yaml` in that directory
is an error, not a successful ROCS skip. The index must be readable; a non-repository or corrupt index refuses.
An unmaterialized gitlink and a symlinked manifest also refuse.
Local untracked content does not establish a committed ontology or prove a fold; adoption still requires
its ownership receipts and strict checks against the committed source tree.

## Adoption + release operations

- Governed L1 contract refresh:
  ```bash
  # Existing brownfield L1: install and commit the map plus census attestation first.
  ./scripts/preview-l1-diff.sh /path/to/softwareco --bootstrap-map --evidence-ref evidence:<ID>
  ./scripts/propagate-l1-template.sh /path/to/softwareco --bootstrap-map --evidence-ref evidence:<ID> --apply
  git -C /path/to/softwareco add contracts/template-ownership.yml contracts/template-ownership-state.json contracts/template-ownership-adoption.json
  git -C /path/to/softwareco commit -m 'chore: admit L1 ownership census'

  # Read-only look first: render exactly what a refresh would produce (target untouched,
  # clean L0 required), e.g. for template-propagator's `report l1-refresh-preview`.
  ./scripts/render-l1.sh /path/to/softwareco /path/to/fresh-render-dir

  # Template-propagator emits canonical 01-plan.json, then explicit apply writes pending state.
  ./scripts/preview-l1-diff.sh /path/to/softwareco
  ./scripts/propagate-l1-template.sh /path/to/softwareco \
    --plan-sha256 <sha256-of-01-plan.json> --wave-id <wave-id> --apply
  # Commit applied_pending_receipt + files, run both L1 gates, and record the
  # controller-defined l1_contract_refresh_v1 AK evidence on the target-repo wave task.
  ./scripts/propagate-l1-template.sh /path/to/softwareco \
    --finalize-task AK-<TARGET-WAVE-TASK> --plan-artifact /path/to/01-plan.json --apply
  ```
  The source map at `copier-template/contracts/template-ownership.yml` renders into each L1 and preserves company-owned policy bytes while classifying every incoming L0-rendered path. Brownfield bootstrap records target-specific evidence and hashes under a durable `adopting` state before the map can authorize replacement; a missing attestation or post-census drift fails closed. Apply transitions only to `applied_pending_receipt`; establishment requires target-repo AK evidence bound to the applied commit, clean L0 commit, map, canonical plan, wave, executor, and passing L1 gates. The ownership plan governs apply; the subsequent whole-tree comparison is diagnostic only. Target-only local paths and nested child repos are never deleted by this add/update refresh.
  - Tree-layout ontology: ownership map `/2` makes `ontology/**` explicitly company-owned, including the empty `.gitkeep` that L0 renders at birth. Ordinary refresh never replaces, recreates or retires company ontology, and cannot silently grant or reclaim that class. Existing readers are upgraded through a receipted, ownership-preserving preparatory refresh; the map-only forward transfer and proof-bound `reverse-plan` action then use the normal plan/apply/evidence/finalize lifecycle. Reverse requires the original empty placeholder only and refuses residual ignored content. See `docs/dev/l1-ontology-ownership.md` for executable preparation and forward/reverse contracts. This is L0 capability, not real L1 adoption or holdingco O1 rehearsal.
  - Owner-gitlink ontology: an L1 whose `ontology` is a committed gitlink (adopted through a receipted ownership transition) is rendered with `l1_ontology_layout=gitlink`, derived from the target's index and recorded in `.copier-answers.yml`. That layout drops `ontology/**` from `template_owned`, makes `.gitmodules` and `ontology` agent-owned, and renders no `ontology/` files. The refresh admits it only when the active, provenance-validated map already agent-owns both paths, the gitlink is committed, and `.gitmodules` declares exactly one submodule at `ontology`; the plan shows `preserve-gitlink: ontology`. Gitlinks stay opaque: any gitlink under a template-owned path, or a template path inside a gitlink, refuses. An ordinary refresh over an established v2 transition state keeps that transition provable: it writes `ai-society.template-ownership-state/3` (the v1 refresh lifecycle plus a mandatory `inherited_transition` binding of `transition_task_id`, `decision_id`, `evidence_id`, `plan_sha256`, `executor`, `applied_commit`, the v2 state-only `final_commit`, and the sha256 of the replaced v2 state bytes), carries that binding verbatim through later refreshes, and re-proves it on every plan, apply, finalize and validation with the same AK evidence and Git history checks as the v2 state itself; it refuses when the binding cannot be produced or verified, or when the incoming map drops a company-owned pattern. Pre-v3 readers refuse the new schema rather than ignore the binding. A done transition task is verified through its pinned evidence record, because AK clears `claimed_by` on completion: that evidence must be the passing `l1_ownership_transition_v1` record for the task, carry the state's executor and canonical plan hash, and predate `completed_at`; plan/apply/finalize still require the live claim.
  - Retirements: `contracts/l1-template-retirements.json` (L0-owned) lists the template paths L0 stopped rendering, each with the L0 commit and reason that retired it. The plan prints a `retire-rule:` summary per entry and a `retire:` line per path; apply deletes exactly those paths and nothing else. Each candidate must be template-owned by the active and incoming maps, a tracked regular file whose index and worktree bytes equal HEAD, outside any symlinked ancestor, and not rendered by L0 again; untracked, dirty, symlink, gitlink or company-owned matches refuse the refresh. Census (`adopting`) refreshes skip manifest retirements.
- Contributing guide: `CONTRIBUTING.md`
- Release/compatibility policy: `docs/release-compatibility-policy.md`
- L1 rollout playbook: `docs/l1-adoption-playbook.md`
- L2 transition playbook: `docs/l2-transition-playbook.md`
- Profile governance policy (internal vs public bundles): `docs/profile-governance-policy.md`
- Supply-chain policy: `docs/supply-chain-policy.md`
- Vouch `.td` primer: `docs/vouch-td-primer.md`
- Feature matrix (AI Society L0/L1/L2 vs pi template): `docs/feature-matrix-l0-l1-l2-vs-pi-template.md`
- Solo-builder cadence: `docs/solo-builder-operating-cadence.md`
- L0 contribution workflow: `CONTRIBUTING.md`
- Refresh deterministic fixtures:
  ```bash
  bash ./scripts/sync-l0-fixtures.sh
  ```

## Structure baseline (L1 vs L2)

To reduce drift with richer template ecosystems:
- generated **L1 template repositories** seed baseline folders: `docs/`, `examples/`, `external/`, `ontology/`, `policy/`, `src/`, `tests/`
- generated **L1 template repositories** also seed git baseline files: `.github/`, `.githooks/`, `.gitignore`, `.gitattributes`
- generated **L2 repositories** are archetype/profile-specific (from `tpl-agent-repo`, `tpl-org-repo`, `tpl-project-repo`, `tpl-monorepo`, `tpl-package`) and do not all ship identical folder/git baselines; GitHub assets are profile-gated (`enable_community_pack`, `enable_release_pack`, `enable_vouch_gate`)

Use `fixtures/` plus `bash ./scripts/check-l0-fixtures.sh` for the exact rendered baseline contract.
