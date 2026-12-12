#!/usr/bin/env bash
# Checks the TypeScript indent override in queries/ against real code.
#
# Usage: scripts/ts-indent/check.sh [--raw] <project dir>
#   The *.ts and *.tsx files in <project dir> are the test corpus.
#   By default a copy is formatted with biome first, with the same flags as
#   conform's biome formatter. --raw uses the files as they are.
#
# Runs harness.lua twice: with nvim-treesitter's own queries, then with this
# config's override. Prints how many lines get the wrong indent each time.
# Exits 1 when a line is right upstream but wrong with the override, or when
# a line in fixtures/ is wrong with the override. The fixtures hold one
# example of each CHANGED rule, so every rule is tested on any corpus.
# Warns when upstream ecma/indents.scm is not the file the override copied.
#
# Run it after nvim-treesitter updates, and after you edit queries/.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
config=$(cd "$here/../.." && pwd)
ts=${NVIM_TREESITTER:-$HOME/.local/share/nvim/lazy/nvim-treesitter}
copied_sha=f1d506f5dd8079717187afb84e9c9cac951de3496f4dbbdae8750cd01c2740d5

raw=0
if [[ ${1:-} == --raw ]]; then
  raw=1
  shift
fi
src=${1:?usage: check.sh [--raw] <project dir>}

upstream_sha=$(shasum -a 256 "$ts/runtime/queries/ecma/indents.scm" | cut -d' ' -f1)
if [[ $upstream_sha != "$copied_sha" ]]; then
  echo "WARN upstream ecma/indents.scm changed. Copy it to queries/ecma/ again,"
  echo "     apply the CHANGED blocks, and update the sha in both files."
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/corpus"
find "$src" -type f \( -name '*.ts' -o -name '*.tsx' \) ! -name '*.d.ts' \
  ! -path '*/node_modules/*' ! -path '*/dist/*' -print0 |
  while IFS= read -r -d '' f; do
    rel=${f#"$src"/}
    cp "$f" "$work/corpus/${rel//\//_}"
  done
for f in "$here"/fixtures/*; do
  cp "$f" "$work/corpus/fixture_$(basename "$f")"
done

if [[ $raw == 0 ]]; then
  biome format --write --indent-style space --indent-width 2 "$work/corpus" >/dev/null 2>&1 ||
    echo "WARN biome could not format some files. They are measured as they are."
fi

measure() { # $1 = name, $2 = 1 to use the config override
  local extra=()
  [[ $2 == 1 ]] && extra=(--cmd "set rtp^=$config")
  CONFIG=$2 CORPUS="$work/corpus" OUT="$work/$1.txt" nvim --headless -u NONE \
    ${extra[@]+"${extra[@]}"} --cmd "set rtp+=$ts,$ts/runtime" -c "luafile $here/harness.lua" \
    >/dev/null 2>&1 || {
    echo "FAIL harness error ($1):"
    cat "$work/$1.txt"
    exit 2
  }
  awk -v n="$1" 'NR<=2 { printf "%-9s %-6s wrong %5d / %d\n", n, $1, $2, $3 }' "$work/$1.txt"
}

measure upstream 0
measure config 1

keys() { awk 'NR>2 { print $1, $2 }' "$1" | sort; }
comm -13 <(keys "$work/upstream.txt") <(keys "$work/config.txt") >"$work/new.txt"
count=$(wc -l <"$work/new.txt" | tr -d ' ')
if [[ $count != 0 ]]; then
  echo "FAIL $count lines are right upstream but wrong with the override:"
  while read -r kind at; do grep -F "$kind $at " "$work/config.txt" || true; done <"$work/new.txt"
  exit 1
fi
echo "OK   no line got worse"

if grep -q ' fixture_' "$work/config.txt"; then
  echo "FAIL fixture lines are wrong with the override:"
  grep ' fixture_' "$work/config.txt"
  exit 1
fi
echo "OK   all fixture lines right"
