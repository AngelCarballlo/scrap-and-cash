#!/usr/bin/env bash
# Prepared only. No remote writes: capture from two exact trees in runner temp.
set -euo pipefail
umask 077
export GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_COUNT=0
base=54ad1a72c18d08035503b83a520311cbbc8084ad
base_tree=dfc451c4deb82b1cd57e346ced9063ba157e9afc
candidate_tree=1190b6a32c76594d6df80586898af8aec0d12e77
slug=AngelCarballlo/scrap-and-cash
name=pallet-v7-107-20261218
ref="refs/heads/nyx/qa-$name"
stage=TRIGGER
report() {
    local rc=$?
    if [[ "$rc" != 0 ]]; then
        printf 'PALLET_QA_FAILED %s\n' "$stage" >&2
    fi
}
trap report EXIT

[[ "${GITHUB_ACTIONS:-}" == true && "${GITHUB_REPOSITORY:-}" == "$slug" &&
   "${GITHUB_REF:-}" == "$ref" && "${GITHUB_EVENT_NAME:-}" == push &&
   "${GITHUB_RUN_ATTEMPT:-}" == 1 && "${GITHUB_SHA:-}" =~ ^[0-9a-f]{40}$ ]]
python3 -I - "${GITHUB_EVENT_PATH:?}" "$ref" "$GITHUB_SHA" >/dev/null 2>&1 <<'PY'
import json,stat,sys
from pathlib import Path
p=Path(sys.argv[1])
s=p.lstat()
if not stat.S_ISREG(s.st_mode) or not 0 < s.st_size <= 1_000_000:
    sys.exit(1)
data=p.read_bytes()
e=json.loads(data)
if not (len(data)==s.st_size and type(e) is dict and e.get("ref")==sys.argv[2] and
        e.get("after")==sys.argv[3] and e.get("before")=="0"*40 and e.get("created") is True
        and e.get("forced") is False and e.get("deleted") is False):
    sys.exit(1)
PY
if [[ "$#" == 1 && "$1" == --check-trigger ]]; then
    printf '%s\n' 'PALLET_QA_TRIGGER_VALID'
    exit 0
fi
stage=CHECKOUT
source="$(realpath -e "${GITHUB_WORKSPACE:?}")"
test_head_is_base() {
    local line
    line="$(timeout --kill-after=3s 18s git -C "$source" ls-remote --exit-code origin refs/heads/test 2>/dev/null)"
    [[ "$line" == "$(printf '%s\trefs/heads/test' "$base")" ]]
}
if [[ "$#" == 1 && "$1" == --check-test-head ]]; then
    stage=STALE_TEST
    test_head_is_base
    printf '%s\n' 'PALLET_QA_HEAD_VALID'
    exit 0
fi
[[ "$#" == 0 ]]
temp="$(realpath -e "${RUNNER_TEMP:?}")"
[[ "$temp/" != "$source/"* && "$source/" != "$temp/"* ]]
here="$source/qa/$name"
job="$temp/$name"
mkdir -m 700 "$job" "$job/raw"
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
cmp -s <(printf 'A\t%s\n' "${expected[@]}" | LC_ALL=C sort) <(git -C "$source" diff --name-status --no-renames "$base" HEAD -- | LC_ALL=C sort)
(
    cd "$here"
    printf '%s  kit.sha256\n' "${QA_MANIFEST_SHA256:?}" | sha256sum --status --strict -c -
    sha256sum --status --strict -c kit.sha256
)
stage=STALE_TEST
test_head_is_base
stage=RUNNER_REQUIREMENTS
[[ "$(uname -m)" == x86_64 ]]
for tool in xvfb-run Xvfb xauth unzip sha256sum; do
    command -v "$tool" >/dev/null
done
dpkg-query -W -f='${db:Status-Abbrev}\n' libgl1-mesa-dri 2>/dev/null | grep -q '^ii '
df -Pk "$job" | awk 'NR==2 { if ($4 < 819200) exit 1 }'
scratch="$(mktemp -d "$job/work.XXXXXXXX")"

stage=CANDIDATE_TREE
object_source="$(git -C "$source" rev-parse --path-format=absolute --git-path objects)"
export GIT_OBJECT_DIRECTORY="$scratch/objects" GIT_ALTERNATE_OBJECT_DIRECTORIES="$object_source"
mkdir "$GIT_OBJECT_DIRECTORY"
(
    export GIT_INDEX_FILE="$scratch/candidate.index"
    git -C "$source" read-tree "$base"
    git -C "$source" apply --cached --check --whitespace=nowarn "$here/candidate.patch"
    git -C "$source" apply --cached --whitespace=nowarn "$here/candidate.patch"
    [[ "$(git -C "$source" write-tree)" == "$candidate_tree" ]]
    [[ "$(git -C "$source" rev-parse "$candidate_tree:scripts/main.gd")" == fe407613fcb81521f71f9e5a3cf1e13810d4a715 ]]
    [[ "$(git -C "$source" rev-parse "$candidate_tree:scripts/wrecks.gd")" == 76fa092b2fdb44c91025db8d41884bcba9bf6876 ]]
) >"$job/tree.log" 2>&1

stage=ENGINE_PIN
engine=Godot_v4.8-stable_linux.x86_64
zip_hash=df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --max-time 45 --max-filesize 70000000 \
    "https://github.com/godotengine/godot/releases/download/4.8-stable/$engine.zip" -o "$scratch/godot.zip" >"$job/engine.log" 2>&1
printf '%s  %s\n' "$zip_hash" "$scratch/godot.zip" | sha256sum --strict -c - >>"$job/engine.log" 2>&1
unzip -p "$scratch/godot.zip" "$engine" >"$scratch/godot"
chmod 0700 "$scratch/godot"
[[ "$("$scratch/godot" --version)" == 4.8.stable.official.6b1d9928d ]]

for arm in A B; do
    stage="IMPORT_$arm"
    project="$scratch/$arm"
    mkdir "$project"
    tree="$base_tree"
    [[ "$arm" == A ]] || tree="$candidate_tree"
    git -C "$source" archive --format=tar "$tree" | tar -xf - -C "$project"
    install -m 0600 "$here/capture.gd" "$project/tools/qa_cemetery_pallet_v7.gd"
    private="$scratch/private-$arm"
    mkdir -p "$private"/{home,data,cache,config,runtime,tmp}
    (
        ulimit -c 0
        ulimit -f 65536
        timeout --kill-after=5s 70s env -i PATH=/usr/bin:/bin LANG=C.UTF-8 TZ=UTC HOME="$private/home" XDG_DATA_HOME="$private/data" \
          XDG_CONFIG_HOME="$private/config" XDG_CACHE_HOME="$private/cache" XDG_RUNTIME_DIR="$private/runtime" TMPDIR="$private/tmp" \
          "$scratch/godot" --headless --audio-driver Dummy --path "$project" --editor --import
    ) >"$job/import-$arm.log" 2>&1
    if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$job/import-$arm.log"; then exit 1; fi
    for layout in wide compact; do
        if [[ "$arm" == A && "$layout" == compact ]]; then continue; fi
        size=1056x594
        [[ "$layout" != compact ]] || size=320x568
        group="$arm-$layout"
        case "$group" in
            A-wide) stage=CAPTURE_A_WIDE;;
            B-wide) stage=CAPTURE_B_WIDE;;
            B-compact) stage=CAPTURE_B_COMPACT;;
            *) exit 1;;
        esac
        mkdir "$job/raw/$group"
        session="$private/$group"
        mkdir -p "$session"/{home,data,config,cache,runtime,tmp}
        (
            ulimit -c 0
            ulimit -f 32768
            timeout --kill-after=5s 55s env -i PATH=/usr/bin:/bin LANG=C.UTF-8 TZ=UTC HOME="$session/home" XDG_DATA_HOME="$session/data" \
              XDG_CONFIG_HOME="$session/config" XDG_CACHE_HOME="$session/cache" XDG_RUNTIME_DIR="$session/runtime" TMPDIR="$session/tmp" \
              LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 \
              xvfb-run --auto-servernum --server-args='-screen 0 1280x1024x24 -nolisten tcp' \
              "$scratch/godot" --path "$project" --audio-driver Dummy --display-driver x11 --rendering-method gl_compatibility \
              --resolution "$size" --fixed-fps 60 --script res://tools/qa_cemetery_pallet_v7.gd -- "$job/raw/$group" "$layout" "$arm" native-post-draw
        ) >"$job/render-$group.log" 2>&1
        if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$job/render-$group.log"; then exit 1; fi
        grep -Fxq "PALLET_QA_OK $arm $layout native-post-draw" "$job/render-$group.log"
    done
done
stage=STALE_TEST
test_head_is_base
stage=SEAL
if ! python3 -I "$here/seal.py" "$job" >"$job/seal.log" 2>&1; then
    # Forward one fixed enum line, never the contents of a receipt or raw engine output.
    grep -Em1 '^PALLET_QA_REJECT (JOB|A-wide|B-wide|B-compact|h-A-old|h-B-old|h-B-intact|h-B-open|v-B-intact|v-B-open) (FILE_TYPE|FILE_ALLOWLIST|BYTE_BUDGET|JSON_SCHEMA|SCENE_MISMATCH|CAMERA_MISMATCH|LIGHT_MISMATCH|PNG_SIGNATURE_OR_DIGEST|PNG_CHUNK_LIMIT|PNG_CRC|PNG_STRUCTURE|PNG_FORMAT|PNG_FRAME|PNG_CHUNK_NOT_ALLOWED|PAIR_SCENE_OR_CAMERA|PAIR_PROJECTION|PAIR_IDENTICAL_PIXELS|WORLD_MISMATCH|INVALID_ENVELOPE)$' "$job/seal.log" >&2 || :
    exit 1
fi
stage=STALE_TEST
test_head_is_base
printf '%s\n' 'PALLET_QA_SEALED awaiting-independent-visual-review'
