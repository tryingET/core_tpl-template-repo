#!/usr/bin/env bash
# Real uv, two installed Python minors, no workspace core or network access.
# Usage: bash tests/rocs-python-isolation.sh 3.12 3.14
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
pin=${1:?supply the core Python minor}
other=${2:?supply a conflicting Python minor}
[[ $pin != "$other" ]]
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
core=$root/core
consumer=$root/consumer
mkdir -p "$core/src/rocs_cli" "$consumer/scripts" "$consumer/local" "$root/home"
cd "$consumer"
# Resolve installed interpreters before isolating HOME and uv's cache.
pinned=$(uv python find --offline --no-python-downloads --system "$pin")
conflict=$(uv python find --offline --no-python-downloads --system "$other")
mkdir "$root/bin"
ln -s "$pinned" "$root/bin/python$pin"
run=(env -i "HOME=$root/home" "PATH=$root/bin:$PATH" "TMPDIR=$root" UV_OFFLINE=1
    UV_PYTHON_DOWNLOADS=never "UV_CACHE_DIR=$root/cache" "ROCS_CORE_PROJECT=$core")
printf '%s\n' "$pin" > "$core/.python-version"
cat > "$core/pyproject.toml" <<'EOF'
[project]
name = "rocs-cli"
version = "0.4.4"
requires-python = ">=3.10"
dependencies = ["missing-offline"]
[tool.uv.sources]
missing-offline = { path = "missing-offline" }
EOF
mkdir "$core/missing-offline"
printf '[project]\nname="missing-offline"\nversion="1.0"\n' > "$core/missing-offline/pyproject.toml"
"${run[@]}" uv lock --project "$core"
rm -r "$core/missing-offline"
"${run[@]}" uv venv --python "$pinned" "$core/.venv"
touch "$core/.venv/preserve-me"
cp "$core/.venv/pyvenv.cfg" "$root/original.cfg"

for source in copier-template fixtures/l2/tpl-{agent-repo,monorepo,org-repo,project-repo}; do
    cp "$repo/$source/scripts/rocs.sh" scripts/rocs.sh
    if "${run[@]}" UV_PYTHON="$conflict" sh scripts/rocs.sh validate --repo . > "$root/log" 2>&1; then
        echo "expected missing offline dependency to block $source" >&2
        exit 1
    fi
    grep -q 'missing-offline' "$root/log" || { cat "$root/log" >&2; exit 1; }
    if [[ ! -f $core/.venv/preserve-me ]] || ! cmp "$root/original.cfg" "$core/.venv/pyvenv.cfg"; then
        cat "$root/log" >&2
        echo "$source replaced the core environment" >&2
        exit 1
    fi
done
# A company hook may export its own override. Check the actual environment at
# the exec boundary as well as quoting and forwarding of caller arguments.
cat > "$root/bin/uv" <<'EOF'
#!/usr/bin/env bash
set -eu
[[ ! -v UV_PYTHON && $ROCS_OUTPUT_ROOT == company ]]
expected=(run --frozen --project "$ROCS_CORE_PROJECT" python -m rocs_cli validate --repo 'two words')
[[ $# == ${#expected[@]} ]]
for arg in "${expected[@]}"; do [[ $1 == "$arg" ]]; shift; done
EOF
chmod +x "$root/bin/uv"
cp "$repo/copier-template/scripts/rocs.sh" scripts/rocs.sh
printf 'UV_PYTHON=consumer\nROCS_OUTPUT_ROOT=company\n' > local/rocs.env
"${run[@]}" sh scripts/rocs.sh validate --repo 'two words'
printf 'ok: core venv, company settings and launcher arguments preserved\n'
