#!/usr/bin/env bash
# One proposed native QA branch, only a new push at attempt 1. No credential persistence.
set -euo pipefail
umask 077
export PATH=/usr/bin:/bin LC_ALL=C
export GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1 GIT_NO_REPLACE_OBJECTS=1
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_COUNT=0
unset BASH_ENV ENV CDPATH PYTHONPATH PYTHONHOME LD_PRELOAD LD_LIBRARY_PATH GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_COMMON_DIR GIT_NAMESPACE GIT_CONFIG_PARAMETERS GITHUB_TOKEN GH_TOKEN
base=54ad1a72c18d08035503b83a520311cbbc8084ad
base_tree=dfc451c4deb82b1cd57e346ced9063ba157e9afc
candidate_tree=b32eb45cbf2edbac43628b288ad7f01fdbca1754
patch_sha=0e300ce2cfc9a658b8899a91b15510ba59bf8b88188ecb0a4adb27664637591d
name=iron-ridge-native-107-20261218
ref=refs/heads/nyx/qa-iron-ridge-native-107-20261218
slug=AngelCarballlo/scrap-and-cash
public_repo=https://github.com/AngelCarballlo/scrap-and-cash.git
stage=event-pin
report() { printf 'IRON_QA stage=%s exit=%s\n' "$stage" "$?"; }
trap report EXIT
[[ "${GITHUB_ACTIONS:-}" == true && "${GITHUB_REPOSITORY:-}" == "$slug" &&
   "${GITHUB_REF:-}" == "$ref" && "${GITHUB_EVENT_NAME:-}" == push &&
   "${GITHUB_RUN_ATTEMPT:-}" == 1 && "${GITHUB_SHA:-}" =~ ^[a-f0-9]{40}$ ]]
python3 -I - "${GITHUB_EVENT_PATH:?}" "$ref" "$GITHUB_SHA" >/dev/null 2>&1 <<'PY'
import json, sys
from pathlib import Path
p=Path(sys.argv[1])
assert p.is_file() and not p.is_symlink() and p.stat().st_size<=1_000_000
j=json.loads(p.read_bytes())
assert j.get('ref')==sys.argv[2] and j.get('after')==sys.argv[3] and j.get('before')=='0'*40
assert j.get('created') is True and j.get('forced') is False and j.get('deleted') is False
PY
if [[ "$#" == 1 && "$1" == --check-trigger ]]; then
    stage=event-pin-only-no-engine
    exit 0
fi
[[ "$#" == 0 ]]
stage=paths
source="$(realpath -e "${GITHUB_WORKSPACE:?}")"
temp="$(realpath -e "${RUNNER_TEMP:?}")"
[[ "$temp/" != "$source/"* && "$source/" != "$temp/"* ]]
kit="$source/qa/$name"
job="$temp/$name"
mkdir -m 700 "$job" "$job/raw"
stage=checkout-pin
[[ "$(git -C "$source" rev-list -n1 --parents HEAD)" == "$GITHUB_SHA $base" ]]
[[ "$(git -C "$source" rev-parse "$base^{tree}")" == "$base_tree" ]]
[[ -z "$(git -C "$source" status --porcelain=v1)" ]]
[[ -z "$(git -C "$source" config --local --get-regexp '^(credential\.|http\..*\.extraheader)' || :)" ]]
expected=(
  ".github/workflows/qa-scrapyard-$name.yml"
  "qa/$name/README.md" "qa/$name/REANCHOR.json"
  "qa/$name/candidate.patch" "qa/$name/frame.gd.inc" "qa/$name/DERIVED-reference.gd"
  "qa/$name/build_capture.py" "qa/$name/run-once.sh" "qa/$name/seal.py" "qa/$name/selftest.py" "qa/$name/kit.sha256"
)
cmp <(printf 'A\t%s\n' "${expected[@]}" | sort) <(git -C "$source" diff --name-status --no-renames "$base" HEAD -- | sort) >/dev/null 2>&1
(
    cd "$kit"
    printf '%s  kit.sha256\n%s  candidate.patch\n' "${QA_MANIFEST_SHA256:?}" "$patch_sha" | sha256sum --status --strict -c -
    sha256sum --status --strict -c kit.sha256
)
[[ "$(uname -m)" == x86_64 ]]
grep -Fxq 'VERSION_ID="24.04"' /etc/os-release
df -Pk "$job" | awk 'NR==2 { if ($4 < 819200) exit 1 }'
work="$(mktemp -d "$job/work.XXXXXXXX")"
check_current_test() {
    local line
    line="$(timeout --kill-after=3s 18s git -C "$source" -c credential.helper= -c http.extraHeader= -c protocol.file.allow=never ls-remote --exit-code "$public_repo" refs/heads/test 2>/dev/null)"
    [[ "$line" == "$(printf '%s\trefs/heads/test' "$base")" ]]
}
stage=test-before
check_current_test
stage=object-pin
mkdir -m 700 "$work/objects"
object_source="$(git -C "$source" rev-parse --path-format=absolute --git-common-dir)/objects"
export GIT_INDEX_FILE="$work/index" GIT_OBJECT_DIRECTORY="$work/objects" GIT_ALTERNATE_OBJECT_DIRECTORIES="$object_source"
(
    git -C "$source" read-tree "$base"
    git -C "$source" apply --cached --check "$kit/candidate.patch"
    git -C "$source" apply --cached "$kit/candidate.patch"
    [[ "$(git -C "$source" write-tree)" == "$candidate_tree" ]]
    for t in "$base_tree" "$candidate_tree"; do
        git -C "$source" show "$t:tools/chest_preview.gd" >"$work/preview-stock.gd"
        cmp -s "$work/preview-stock.gd" <(git -C "$source" show "$base_tree:tools/chest_preview.gd")
    done
    python3 -I "$kit/build_capture.py" "$work/preview-stock.gd" "$work/capture.gd"
    cmp -s "$kit/DERIVED-reference.gd" "$work/capture.gd"
) >"$job/object.log" 2>&1
stage=stock-display-deps
# Stock Xvfb/xauth and Mesa from the official Ubuntu 24.04 image, no install fallback.
[[ -x /usr/bin/xvfb-run && -x /usr/bin/xauth ]]
dpkg-query -W -f='${db:Status-Abbrev}\n' libgl1-mesa-dri 2>/dev/null | grep -q '^ii '
stage=engine-pin
engine=Godot_v4.8-stable_linux.x86_64
zip_sha=df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
bin_sha=282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a
(
    curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --max-time 45 --max-filesize 70000000 \
        "https://github.com/godotengine/godot/releases/download/4.8-stable/$engine.zip" -o "$work/godot.zip"
    printf '%s  %s\n' "$zip_sha" "$work/godot.zip" | sha256sum --status --strict -c -
    unzip -p "$work/godot.zip" "$engine" >"$work/godot"
    printf '%s  %s\n' "$bin_sha" "$work/godot" | sha256sum --status --strict -c -
    chmod 0700 "$work/godot"
    [[ "$(timeout 8s env -i PATH=/usr/bin:/bin LANG=C.UTF-8 "$work/godot" --version)" == 4.8.stable.official.6b1d9928d ]]
) >"$job/engine.log" 2>&1
for arm in A B; do
    stage="archive-$arm"
    project="$work/project-$arm"
    mkdir -m700 "$project"
    tree="$base_tree"; [[ "$arm" == A ]] || tree="$candidate_tree"
    (git -C "$source" archive --format=tar "$tree" | tar --no-same-owner -xf - -C "$project") >"$job/archive-$arm.log" 2>&1
    install -m600 "$work/capture.gd" "$project/tools/qa_iron_core_v3.gd"
    for case in import compact wide; do
        stage="$arm-$case"
        home="$work/private-$arm-$case"
        mkdir -p "$home"/{home,data,cache,config,runtime,tmp}
        public_env=(PATH=/usr/bin:/bin LANG=C.UTF-8 HOME="$home/home" XDG_DATA_HOME="$home/data" XDG_CACHE_HOME="$home/cache" XDG_CONFIG_HOME="$home/config" XDG_RUNTIME_DIR="$home/runtime" TMPDIR="$home/tmp")
        (
            ulimit -c 0
            ulimit -f 65536
            if [[ "$case" == import ]]; then
                timeout --kill-after=5s 90s env -i "${public_env[@]}" "$work/godot" --headless --audio-driver Dummy --path "$project" --editor --import
            else
                dims=1056x594; [[ "$case" != compact ]] || dims=320x568
                mkdir -m700 "$job/raw/$arm-$case"
                timeout --kill-after=5s 60s env -i "${public_env[@]}" LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 \
                    xvfb-run --auto-servernum --server-args='-screen 0 1280x1024x24 -nolisten tcp' \
                    "$work/godot" --path "$project" --audio-driver Dummy --display-driver x11 --rendering-method gl_compatibility \
                    --resolution "$dims" --fixed-fps 60 --script res://tools/qa_iron_core_v3.gd -- "$job/raw/$arm-$case" "$case" "$arm"
            fi
        ) >"$job/$arm-$case.log" 2>&1
        ! grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$job/$arm-$case.log"
        [[ "$case" == import ]] || grep -Fxq "IRON_QA_OK $arm $case" "$job/$arm-$case.log"
        rm -rf -- "$home"
    done
    rm -rf -- "$project"
done
stage=test-after-capture
check_current_test
stage=seal
python3 -I "$kit/seal.py" "$job/raw" "$job/validated"
stage=test-before-attachment
check_current_test
stage=pending-independent-visual-judgment
