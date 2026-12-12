#!/usr/bin/env sh
# ROCS consumer-model guardrails for the L2 templates (split out of check-l0-guardrails.sh
# to keep that file within its line budget). Asserts the pinned-core ROCS launcher (no
# vendored bundle), the cleanup -> validate -> build CI gate, ROCS output ignores,
# LF-only launcher/CI scripts, and workspace ref defaults.
set -eu

repo_root="$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$repo_root"

fail() {
	echo "error: $*" >&2
	exit 1
}

assert_file() {
	path="$1"
	[ -f "$path" ] || fail "missing required file: $path"
}

assert_exec() {
	path="$1"
	[ -x "$path" ] || fail "expected executable file: $path"
}

assert_dir() {
	path="$1"
	[ -d "$path" ] || fail "missing required directory: $path"
}

assert_absent() {
	path="$1"
	[ ! -e "$path" ] || fail "legacy path must be absent: $path"
}

assert_contains() {
	path="$1"
	needle="$2"
	label="$3"
	grep -qF -- "$needle" "$path" || fail "$label (missing '$needle' in $path)"
}

assert_not_contains() {
	path="$1"
	needle="$2"
	label="$3"
	if grep -qF -- "$needle" "$path"; then
		fail "$label (found '$needle' in $path)"
	fi
}


assert_yaml_default() {
	path="$1"
	section="$2"
	expected="$3"
	label="$4"
	actual="$(awk -v section="$section:" '''
		$0 == section { inside = 1; next }
		inside && /^[^[:space:]]/ { exit }
		inside && $1 == "default:" {
			sub(/^[[:space:]]*default:[[:space:]]*/, "")
			gsub(/^"|"$/, "")
			print
			exit
		}
	''' "$path")"
	[ "$actual" = "$expected" ] || fail "$label (found ${actual:-<missing>} in $path)"
}

assert_files_equal() {
	left="$1"
	right="$2"
	label="$3"

	set +e
	git diff --no-index --quiet -- "$left" "$right"
	status=$?
	set -e

	if [ "$status" -eq 0 ]; then
		return
	fi
	if [ "$status" -eq 1 ]; then
		echo "error: $label" >&2
		git --no-pager diff --no-index -- "$left" "$right" >&2 || true
		exit 1
	fi

	fail "$label (diff command failed)"
}

for tpl in tpl-project-repo tpl-monorepo tpl-package; do
	assert_yaml_default "copier-template/copier/$tpl/copier.yml" kernel_ontology_ref '<repo:core/ontology-kernel@v0.5.0>' "$tpl should default core ontology refs to the protected release tag"
	assert_contains "copier-template/copier/$tpl/copier.yml" 'default: "<repo:{{ company_slug }}/ontology@main>"' "$tpl should default company ontology refs to workspace repo locators"
	assert_not_contains "copier-template/copier/$tpl/copier.yml" "<gitlab:" "$tpl must not default to legacy gitlab locators rejected by rocs-cli"
done
assert_file "copier-template/copier/tpl-monorepo/ontology/manifest.yaml.j2"
assert_file "copier-template/copier/tpl-monorepo/ontology/src/system4d.yaml.j2"
assert_contains "copier-template/copier/tpl-monorepo/ontology/manifest.yaml.j2" '{{ kernel_ontology_ref }}' "tpl-monorepo manifest must layer the core ontology"
assert_contains "copier-template/copier/tpl-monorepo/ontology/manifest.yaml.j2" '{{ company_ontology_ref }}' "tpl-monorepo manifest must layer the company ontology"

# ROCS launcher: runs the workspace rocs-cli core checkout pinned by rocs_cli_version;
# no vendored tools/rocs-cli bundle and no uvx/PATH fallbacks.
rocs_expected_pin="0.4.4"
rocs_launcher_source="copier-template/copier/tpl-project-repo/scripts/rocs.sh.j2"
assert_contains "$rocs_launcher_source" 'rocs_cli_pin="{{ rocs_cli_version }}"' "ROCS launcher must render the rocs_cli_version pin"
assert_contains "$rocs_launcher_source" 'core="${ROCS_CORE_PROJECT:-$HOME/ai-society/core/rocs-cli}"' "ROCS launcher must default to the workspace rocs-cli core"
assert_contains "$rocs_launcher_source" 'exec uv run --frozen --project "$core" python -m rocs_cli "$@"' "ROCS launcher must run the pinned core through uv run --frozen"
assert_contains "$rocs_launcher_source" 'ROCS_WORKSPACE_ROOT="$HOME/ai-society"' "ROCS launcher must fall back to the ai-society workspace root"
assert_contains "$rocs_launcher_source" '[ ! -d "$ws/${ref#*/}" ]' "ROCS launcher must mirror rocs-cli workspace discovery incl. the prefix case"
assert_contains "$rocs_launcher_source" 'ROCS_RESOLVE_REFS="${ROCS_RESOLVE_REFS:-1}"' "ROCS launcher must resolve workspace refs by default"
assert_contains "$rocs_launcher_source" "--doctor)" "ROCS launcher must keep a --doctor mode"
for forbidden in uvx ROCS_ALLOW_PATH_FALLBACK tools/rocs-cli ROCS_BIN; do
	assert_not_contains "$rocs_launcher_source" "$forbidden" "ROCS launcher must not keep legacy fallbacks"
done
if grep -nE '\{%|\{#' "$rocs_launcher_source" >/dev/null; then
	fail "ROCS launcher contains Jinja block/comment delimiters: $rocs_launcher_source"
fi
for tpl in tpl-project-repo tpl-agent-repo tpl-org-repo tpl-monorepo; do
	assert_absent "copier-template/copier/$tpl/tools/rocs-cli"
	assert_yaml_default "copier-template/copier/$tpl/copier.yml" rocs_cli_version "$rocs_expected_pin" "$tpl must pin rocs-cli $rocs_expected_pin"
	if [ "$tpl" != "tpl-project-repo" ]; then
		assert_files_equal "$rocs_launcher_source" "copier-template/copier/$tpl/scripts/rocs.sh.j2" "ROCS launcher must be identical in $tpl"
	fi
done
for rocs_launcher in \
	fixtures/l2/tpl-project-repo/scripts/rocs.sh \
	fixtures/l2/tpl-agent-repo/scripts/rocs.sh \
	fixtures/l2/tpl-org-repo/scripts/rocs.sh \
	fixtures/l2/tpl-monorepo/scripts/rocs.sh \
	fixtures/matrix/tpl-project-repo/python/scripts/rocs.sh \
	fixtures/matrix/tpl-monorepo/root/scripts/rocs.sh; do
	assert_contains "$rocs_launcher" "rocs_cli_pin=\"$rocs_expected_pin\"" "rendered ROCS launcher must carry the rendered pin"
	assert_absent "$(dirname -- "$(dirname -- "$rocs_launcher")")/tools/rocs-cli"
done
for rocs_launcher in fixtures/l1/template-repo/copier/tpl-project-repo/scripts/rocs.sh.j2 fixtures/l1/template-repo/copier/tpl-monorepo/scripts/rocs.sh.j2; do
	assert_files_equal "$rocs_launcher_source" "$rocs_launcher" "L1 fixture ROCS launcher must match the L0 source"
done

# L1 root ROCS launcher: same pinned-core model (pin kept equal to the L2 default), plus
# company settings from the target-only local/rocs.env; root full CI runs
# cleanup -> validate -> build.
l1_rocs_launcher="copier-template/scripts/rocs.sh"
assert_contains "$l1_rocs_launcher" "rocs_cli_pin=\"$rocs_expected_pin\"" "L1 ROCS launcher must pin the L2 rocs_cli_version default"
for needle in \
	'core="${ROCS_CORE_PROJECT:-$HOME/ai-society/core/rocs-cli}"' \
	'exec uv run --frozen --project "$core" python -m rocs_cli "$@"' \
	'ROCS_RESOLVE_REFS="${ROCS_RESOLVE_REFS:-1}"' \
	'[ ! -d "$ws/${ref#*/}" ]' \
	'. "$repo/local/rocs.env"'; do
	assert_contains "$l1_rocs_launcher" "$needle" "L1 ROCS launcher must follow the pinned-core model"
done
for forbidden in uvx ROCS_ALLOW_PATH_FALLBACK tools/rocs-cli ROCS_BIN; do
	assert_not_contains "$l1_rocs_launcher" "$forbidden" "L1 ROCS launcher must not keep legacy fallbacks"
done
assert_files_equal "$l1_rocs_launcher" "fixtures/l1/template-repo/scripts/rocs.sh" "L1 fixture ROCS launcher must match the L0 source"
l1_full="copier-template/scripts/ci/full.sh"
cleanup_line="$(grep -n './scripts/rocs.sh cleanup --repo .' "$l1_full" | head -n 1 | cut -d: -f1)"
validate_line="$(grep -n './scripts/rocs.sh validate --repo .' "$l1_full" | head -n 1 | cut -d: -f1)"
build_line="$(grep -n './scripts/rocs.sh build --repo .' "$l1_full" | head -n 1 | cut -d: -f1)"
[ -n "$cleanup_line" ] && [ -n "$validate_line" ] && [ -n "$build_line" ] &&
	[ "$cleanup_line" -lt "$validate_line" ] && [ "$validate_line" -lt "$build_line" ] ||
	fail "L1 root full CI must run ROCS cleanup -> validate -> build in order"
if grep -nE -- '--clean|rm -rf[^#]*ontology/dist' "$l1_full" | grep -v '^[0-9]*:[[:space:]]*#' | grep -q .; then
	fail "L1 root full CI must not wipe ROCS outputs (--clean or rm): $l1_full"
fi
assert_contains "$l1_full" "ontology manifest may not be a symlink" "L1 root full CI must reject a symlinked ontology manifest"
assert_contains "$l1_full" "ontology is not materialized" "L1 root full CI must fail on an unmaterialized owner-gitlink ontology"
# Staged-file UBS pre-commit (company-neutral port of softwareco b46f03a/e8d3851).
for tpl in tpl-project-repo tpl-monorepo; do
	assert_exec "copier-template/copier/$tpl/.githooks/pre-commit.j2"
	assert_exec "copier-template/copier/$tpl/scripts/install-hooks.sh"
	assert_file "copier-template/copier/$tpl/.githooks/README.md"
	assert_contains "copier-template/copier/$tpl/.githooks/pre-commit.j2" 'staged="${UBS_STAGED:-$HOME/ai-society/{{ company_slug }}/scripts/ubs-staged.sh}"' "$tpl pre-commit must parameterise the UBS helper location"
	assert_not_contains "copier-template/copier/$tpl/.githooks/pre-commit.j2" "softwareco" "$tpl pre-commit must stay company-neutral"
	assert_contains "copier-template/copier/$tpl/copier.yml" './scripts/install-hooks.sh' "$tpl must enable hooks for new copies"
	assert_contains "copier-template/copier/$tpl/.gitattributes" ".githooks/* text eol=lf" "$tpl must force LF on git hooks"
	assert_contains "copier-template/scripts/install-hooks.sh" "copier/$tpl/.githooks/pre-commit.j2" "L1 install-hooks must normalize the $tpl pre-commit executable bit"
done
for tpl in tpl-project-repo tpl-monorepo; do
	assert_absent "copier-template/copier/$tpl/governance/work-items.json.j2"
done

# ROCS CI gate: cleanup -> validate -> build, never a destructive --clean/rm of ontology/dist,
# and ROCS outputs stay untracked.
for tpl in tpl-project-repo tpl-agent-repo tpl-org-repo tpl-monorepo; do
	full_sh="copier-template/copier/$tpl/scripts/ci/full.sh"
	assert_contains "$full_sh" "./scripts/rocs.sh cleanup --repo ." "$tpl full CI must clean managed ROCS outputs through the launcher"
	assert_contains "$full_sh" "./scripts/rocs.sh validate --repo . \$rocs_ref_mode_args" "$tpl full CI must validate through the sealed launcher"
	assert_contains "$full_sh" "./scripts/rocs.sh build --repo . \$rocs_ref_mode_args" "$tpl full CI must build through the sealed launcher"
	assert_contains "$full_sh" 'main-strict | branch-ci) rocs_ref_mode_args="--workspace-ref-mode strict"' "$tpl full CI must pin strict workspace ref matching under CI profiles"
	if grep -nE -- '--clean|rm -rf[^#]*ontology/dist' "$full_sh" | grep -v '^[0-9]*:[[:space:]]*#' | grep -q .; then
		fail "$tpl full CI must not wipe ontology/dist (--clean or rm): $full_sh"
	fi
	assert_not_contains "$full_sh" "--resolve-refs" "$tpl full CI should rely on the sealed launcher's default ref resolution"
	validate_line="$(grep -n 'rocs.sh validate' "$full_sh" | head -n 1 | cut -d: -f1)"
	build_line="$(grep -n 'rocs.sh build' "$full_sh" | head -n 1 | cut -d: -f1)"
	cleanup_line="$(grep -n 'rocs.sh cleanup' "$full_sh" | head -n 1 | cut -d: -f1)"
	[ "$cleanup_line" -lt "$validate_line" ] && [ "$validate_line" -lt "$build_line" ] || fail "$tpl full CI must run ROCS cleanup -> validate -> build in order"
	assert_file "copier-template/copier/$tpl/.gitignore"
	assert_contains "copier-template/copier/$tpl/.gitignore" "/ontology/dist/" "$tpl must gitignore generated ROCS outputs"
	assert_file "copier-template/copier/$tpl/.gitattributes"
	for lf_pattern in "*.sh text eol=lf" "scripts/rocs.sh text eol=lf" "scripts/ci/*.sh text eol=lf"; do
		assert_contains "copier-template/copier/$tpl/.gitattributes" "$lf_pattern" "$tpl must force LF on ROCS launcher and CI scripts"
	done
done
for rocs_gitignore in \
	fixtures/l2/tpl-project-repo/.gitignore \
	fixtures/l2/tpl-agent-repo/.gitignore \
	fixtures/l2/tpl-org-repo/.gitignore \
	fixtures/l2/tpl-monorepo/.gitignore \
	fixtures/matrix/tpl-project-repo/python/.gitignore \
	fixtures/matrix/tpl-monorepo/root/.gitignore; do
	assert_contains "$rocs_gitignore" "/ontology/dist/" "rendered L2 repo must gitignore generated ROCS outputs"
done
assert_contains "copier-template/.gitignore" "/ontology/dist/" "generated L1 must gitignore its ROCS outputs"
assert_contains "copier-template/.gitignore" "/*/ontology/dist/" "generated L1 must keep lane-root ROCS outputs ignored after lane re-includes"
if git ls-files | grep -E '(^|/)ontology/dist/' | grep -q .; then
	fail "ROCS generated outputs (ontology/dist) must not be tracked"
fi

# Behavioural: a failing ROCS step must fail full.sh. Calling the gate as an if-condition
# disables set -e inside it, so a failed validate followed by a passing build once exited 0.
probe_root="$(mktemp -d "${TMPDIR:-/tmp}/l0-rocs-gate-probe.XXXXXX")"
trap 'rm -rf "$probe_root"' EXIT

# Observe the actual exec boundary without a second Python minor, downloads or
# a shared venv. tests/rocs-python-isolation.sh separately exercises real uv.
consumer="$probe_root/consumer"
core="$probe_root/pinned core"
mkdir -p "$probe_root/bin" "$consumer/scripts" "$consumer/local" "$core/src/rocs_cli"
printf 'version = "%s"\n' "$rocs_expected_pin" >"$core/pyproject.toml"
cat >"$probe_root/bin/uv" <<'EOF'
#!/bin/sh
set -eu
[ "${UV_PYTHON+x}" != x ] || { echo 'UV_PYTHON reached uv' >&2; exit 1; }
[ "$#" = 11 ]
for arg in run --frozen --project "$HOME/pinned core" python -m rocs_cli validate --repo 'two words' ''; do
	[ "$1" = "$arg" ]
	shift
done
printf '%s\n' "$ROCS_OUTPUT_ROOT"
EOF
chmod +x "$probe_root/bin/uv"
probe_launcher() {
	result="$(env -i HOME="$probe_root" PATH="$probe_root/bin:$PATH" \
		ROCS_CORE_PROJECT="$core" UV_PYTHON=consumer ROCS_OUTPUT_ROOT=caller \
		sh "$consumer/scripts/rocs.sh" validate --repo 'two words' '')" || fail "$1: ROCS launcher isolation or arguments"
	[ "$result" = "$2" ] || fail "$1: expected uv invocation with ROCS_OUTPUT_ROOT=$2"
}
for tpl in tpl-project-repo tpl-agent-repo tpl-org-repo tpl-monorepo; do
	sed "s/{{ rocs_cli_version }}/$rocs_expected_pin/g" "copier-template/copier/$tpl/scripts/rocs.sh.j2" >"$consumer/scripts/rocs.sh"
	probe_launcher "$tpl" caller
done
cp "$l1_rocs_launcher" "$consumer/scripts/rocs.sh"
probe_launcher L1 caller
printf 'UV_PYTHON=company\nROCS_OUTPUT_ROOT=company\n' >"$consumer/local/rocs.env"
probe_launcher L1-company company

for tpl in tpl-project-repo tpl-agent-repo tpl-org-repo tpl-monorepo; do
	for failing in none cleanup validate; do
		probe="$probe_root/$tpl-$failing"
		mkdir -p "$probe/scripts/ci" "$probe/ontology"
		cp "copier-template/copier/$tpl/scripts/ci/full.sh" "$probe/scripts/ci/full.sh"
		# Every other script full.sh calls is a passing no-op, so only the ROCS steps decide.
		for helper in $(grep -oE '\./scripts/[A-Za-z0-9_./-]+' "$probe/scripts/ci/full.sh" | sort -u); do
			case "$helper" in ./scripts/rocs.sh | ./scripts/ci/full.sh) continue ;; esac
			mkdir -p "$(dirname "$probe/$helper")"
			printf '#!/bin/sh\nexit 0\n' >"$probe/$helper"
			chmod +x "$probe/$helper"
		done
		for sibling in "copier-template/copier/$tpl/scripts/ci/"*; do
			name="$(basename "$sibling")"
			[ "$name" = full.sh ] && continue
			printf '#!/bin/sh\nexit 0\n' >"$probe/scripts/ci/$name"
			chmod +x "$probe/scripts/ci/$name"
		done
		printf '#!/bin/sh\nexit 0\n' >"$probe/scripts/ci/fast.sh"
		printf 'schema_version: 1\n' >"$probe/ontology/manifest.yaml"
		printf '#!/bin/sh\n[ "$1" = "%s" ] && exit 7\nexit 0\n' "$failing" >"$probe/scripts/rocs.sh"
		chmod +x "$probe/scripts/ci/full.sh" "$probe/scripts/ci/fast.sh" "$probe/scripts/rocs.sh"
		git -C "$probe" init -q
		if (cd "$probe" && env -u GIT_DIR -u GIT_WORK_TREE -u GIT_INDEX_FILE sh ./scripts/ci/full.sh) >"$probe.log" 2>&1; then
			[ "$failing" = none ] || fail "$tpl full CI exits 0 when rocs.sh $failing fails (see the gate shape in copier-template/copier/$tpl/scripts/ci/full.sh)"
		else
			# Positive control: with every step passing, the probe itself must pass, so the checks above cannot pass vacuously.
			[ "$failing" != none ] || fail "$tpl full CI gate probe fails with a passing rocs.sh: $(tail -n 3 "$probe.log")"
		fi
	done
done

sh "$repo_root/scripts/check-l1-ontology-gate.sh"

echo "ok: l0 rocs consumer model"
