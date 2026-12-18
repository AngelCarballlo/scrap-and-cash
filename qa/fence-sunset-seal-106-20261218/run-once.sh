#!/usr/bin/env bash
# First creation of one named read-only QA branch, and only on pinned Test.
set -euo pipefail
umask 077
export GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_COUNT=0
base=0907168e2a2c040916ec444f329c2ca4c07fb653
base_tree=058a986e71a1eb93af64142a1e85ea19e78e2042
candidate_tree=dfc451c4deb82b1cd57e346ced9063ba157e9afc
ref=refs/heads/nyx/qa-fence-sunset-seal-106-20261218
slug=AngelCarballlo/scrap-and-cash
[[ "${GITHUB_ACTIONS:-}" == true && "${GITHUB_REPOSITORY:-}" == "$slug" &&
   "${GITHUB_REF:-}" == "$ref" && "${GITHUB_EVENT_NAME:-}" == push &&
   "${GITHUB_RUN_ATTEMPT:-}" == 1 && "${GITHUB_SHA:-}" =~ ^[a-f0-9]{40}$ ]]
python3 -I - "${GITHUB_EVENT_PATH:?}" "$ref" "$GITHUB_SHA" <<'PY'
import json,sys
from pathlib import Path
p=Path(sys.argv[1])
assert p.is_file() and p.stat().st_size<=1_000_000,"Unexpected push event file"
e=json.loads(p.read_bytes())
assert e.get("ref")==sys.argv[2] and e.get("after")==sys.argv[3] and e.get("before")=="0"*40
assert e.get("created") is True and e.get("forced") is False and e.get("deleted") is False
PY
if [[ "$#" == 1 && "$1" == --check-trigger ]]; then
    printf '%s\n' 'Transport guard proof only; no rendering.'
    exit 0
fi
[[ "$#" == 0 ]]
source="$(realpath -e "${GITHUB_WORKSPACE:?}")"
temp="$(realpath -e "${RUNNER_TEMP:?}")"
[[ "$temp/" != "$source/"* && "$source/" != "$temp/"* ]]
name=fence-sunset-seal-106-20261218
here="$source/qa/$name"
job="$temp/$name"
mkdir -m 700 "$job" "$job/raw"
stage=checkout
report() {
    local rc=$?
    printf 'fence-sunset QA stage=%s exit=%s\n' "$stage" "$rc"
}
trap report EXIT
[[ "$(git -C "$source" rev-list -n1 --parents HEAD)" == "$GITHUB_SHA $base" ]]
[[ "$(git -C "$source" rev-parse "$base^{tree}")" == "$base_tree" ]]
git -C "$source" diff --quiet --
git -C "$source" diff --cached --quiet --
expected=(
  ".github/workflows/qa-scrapyard-$name.yml"
  "qa/$name/README.md"
  "qa/$name/capture.gd"
  "qa/$name/candidate.patch"
  "qa/$name/kit.sha256"
  "qa/$name/run-once.sh"
  "qa/$name/seal.py"
)
cmp <(printf 'A\t%s\n' "${expected[@]}" | LC_ALL=C sort) <(git -C "$source" diff --name-status --no-renames "$base" HEAD -- | LC_ALL=C sort)
(
    cd "$here"
    printf '%s  kit.sha256\n' "${QA_MANIFEST_SHA256:?}" | sha256sum --status --strict -c -
    sha256sum --status --strict -c kit.sha256
)
[[ "$(uname -m)" == x86_64 ]]
df -Pk "$job" | awk 'NR==2 { if ($4 < 819200) exit 1 }'
scratch="$(mktemp -d "$job/work.XXXXXXXX")"
test_head_is_base() {
    local line
    line="$(timeout --kill-after=3s 18s git -C "$source" ls-remote --exit-code origin refs/heads/test)"
    [[ "$line" == "$(printf '%s\trefs/heads/test' "$base")" ]]
}
stage=test-head-before
test_head_is_base
stage=candidate-index
(
    export GIT_INDEX_FILE="$scratch/candidate.index"
    git -C "$source" read-tree "$base"
    git -C "$source" apply --cached --check --whitespace=nowarn "$here/candidate.patch"
    git -C "$source" apply --cached --whitespace=nowarn "$here/candidate.patch"
    [[ "$(git -C "$source" write-tree)" == "$candidate_tree" ]]
    [[ "$(git -C "$source" rev-parse "$candidate_tree:scripts/main.gd")" == fe407613fcb81521f71f9e5a3cf1e13810d4a715 ]]
)
stage=runner-dependencies
# Signed stock Ubuntu packages, with fixed package names and a timeout.
if ! command -v xvfb-run >/dev/null || ! command -v xauth >/dev/null || ! dpkg-query -W -f='${db:Status-Abbrev}\n' libgl1-mesa-dri | grep -q '^ii '; then
    timeout --kill-after=5s 45s sudo apt-get -o Acquire::Retries=0 -qq update >"$job/dependencies.log" 2>&1
    timeout --kill-after=5s 45s sudo apt-get -o Acquire::Retries=0 -qy --no-install-recommends install xvfb xauth libgl1-mesa-dri >>"$job/dependencies.log" 2>&1
fi
stage=engine
engine=Godot_v4.8-stable_linux.x86_64
bin_hash=df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --max-time 45 --max-filesize 70000000 \
    "https://github.com/godotengine/godot/releases/download/4.8-stable/$engine.zip" -o "$scratch/godot.zip" >"$job/engine.log" 2>&1
printf '%s  %s\n' "$bin_hash" "$scratch/godot.zip" | sha256sum --strict -c - >>"$job/engine.log" 2>&1
unzip -p "$scratch/godot.zip" "$engine" >"$scratch/godot"
chmod 0700 "$scratch/godot"
[[ "$("$scratch/godot" --version)" == 4.8.stable.official.6b1d9928d ]]

for arm in A B; do
    stage="source-$arm"
    project="$scratch/$arm"
    mkdir "$project"
    tree="$base_tree"
    [[ "$arm" == A ]] || tree="$candidate_tree"
    git -C "$source" archive --format=tar "$tree" | tar -xf - -C "$project"
    install -m 600 "$here/capture.gd" "$project/tools/qa_fence_sunset_seal_106.gd"
    private="$scratch/private-$arm"
    mkdir -p "$private"/{home,data,cache,config,runtime,tmp}
    stage="import-$arm"
    (
        ulimit -c 0
        ulimit -f 32768
        timeout --kill-after=5s 70s env -i PATH=/usr/bin:/bin LANG=C.UTF-8 HOME="$private/home" XDG_DATA_HOME="$private/data" \
          XDG_CONFIG_HOME="$private/config" XDG_CACHE_HOME="$private/cache" XDG_RUNTIME_DIR="$private/runtime" TMPDIR="$private/tmp" \
          "$scratch/godot" --headless --audio-driver Dummy --path "$project" --editor --import
    ) >"$job/import-$arm.log" 2>&1
    if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$job/import-$arm.log"; then exit 1; fi
    for layout in compact wide; do
        size=1056x594
        [[ "$layout" != compact ]] || size=320x568
        group="$arm-$layout"
        stage="render-$group"
        mkdir "$job/raw/$group"
        session="$private/$group"
        mkdir -p "$session"/{home,data,config,cache,runtime,tmp}
        (
            ulimit -c 0
            ulimit -f 16384
            timeout --kill-after=5s 50s env -i PATH=/usr/bin:/bin LANG=C.UTF-8 HOME="$session/home" XDG_DATA_HOME="$session/data" \
              XDG_CONFIG_HOME="$session/config" XDG_CACHE_HOME="$session/cache" XDG_RUNTIME_DIR="$session/runtime" TMPDIR="$session/tmp" \
              LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 \
              xvfb-run --auto-servernum --server-args='-screen 0 1280x1024x24 -nolisten tcp' \
              "$scratch/godot" --path "$project" --audio-driver Dummy --display-driver x11 --rendering-method gl_compatibility \
              --resolution "$size" --fixed-fps 60 --script res://tools/qa_fence_sunset_seal_106.gd -- "$job/raw/$group" "$layout" "$arm" native-post-draw
        ) >"$job/render-$group.log" 2>&1
        if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$job/render-$group.log"; then exit 1; fi
        grep -Fxq "SUNSET_QA_OK $arm $layout native-post-draw" "$job/render-$group.log"
    done
done
stage=test-head-after
test_head_is_base
stage=seal
python3 -I "$here/seal.py" "$job"
stage=stale-at-acceptance
test_head_is_base
stage=awaits-independent-visual-judgment
