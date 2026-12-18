#!/usr/bin/env bash
# Single disposable graphics comparison. No repo writes, builds, or credentials.
set -euo pipefail
umask 077
export GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_COUNT=0
base=f379ec4ba8d6af1b370a462e4d5606b3bd78f7cb
base_tree=4a6b8501a5c8bfa1c19d2f25e3976905d070ff31
slug=AngelCarballlo/scrap-and-cash
ref=refs/heads/nyx/qa-bridge-cut-receipt-20261218
[[ "${GITHUB_ACTIONS:-}" == true && "${GITHUB_REPOSITORY:-}" == "$slug" && "${GITHUB_REF:-}" == "$ref" &&
   "${GITHUB_EVENT_NAME:-}" == push && "${GITHUB_RUN_ATTEMPT:-}" == 1 ]]
[[ "${GITHUB_SHA:-}" =~ ^[a-f0-9]{40}$ ]]
python3 -I - "${GITHUB_EVENT_PATH:?}" "$ref" "$GITHUB_SHA" <<'PY'
import json
from pathlib import Path
import sys
e=json.loads(Path(sys.argv[1]).read_bytes())
if not (e.get("ref")==sys.argv[2] and e.get("after")==sys.argv[3] and e.get("created") is True
        and e.get("deleted") is False and e.get("forced") is False and e.get("before")=="0"*40):
    raise SystemExit("Not the first unforced branch-creation push")
PY
if [[ "$#" == 1 && "$1" == --check-trigger ]]; then
    echo 'Only event guard checked; no writes/render'
    exit 0
fi
[[ "$#" == 0 ]]
source="$(realpath -e "${GITHUB_WORKSPACE:?}")"
temp="$(realpath -e "${RUNNER_TEMP:?}")"
here="$source/qa/bridge-cut-receipt-20261218"
job="$temp/scrap-bridge-cut-receipt-20261218"
[[ -d "$job/evidence" && ! -L "$job" && ! -L "$job/evidence" && "$temp/" != "$source/"* && "$source/" != "$temp/"* ]]
status=source-checkout
report_exit() {
    local rc="$?"
    printf 'stage=%s\nexit=%s\nscope=One native Godot scene comparison, no FPS claim\n' "$status" "$rc" >"$job/evidence/status.txt"
}
trap report_exit EXIT
[[ "$(git -C "$source" rev-list -n1 --parents HEAD)" == "$GITHUB_SHA $base" ]]
[[ "$(git -C "$source" rev-parse "$base^{tree}")" == "$base_tree" ]]
git -C "$source" diff --quiet --
git -C "$source" diff --cached --quiet --
expected=(
  .github/workflows/qa-scrapyard-bridge-cut-receipt-20261218.yml
  qa/bridge-cut-receipt-20261218/README.md
  qa/bridge-cut-receipt-20261218/capture_outer_cut.gd
  qa/bridge-cut-receipt-20261218/evidence.py
  qa/bridge-cut-receipt-20261218/kit.sha256
  qa/bridge-cut-receipt-20261218/outer-cut-production.patch
  qa/bridge-cut-receipt-20261218/run-once.sh
  qa/bridge-cut-receipt-20261218/verify_outer_cut.gd
)
diff -u <(printf 'A\t%s\n' "${expected[@]}" | LC_ALL=C sort) \
        <(git -C "$source" diff --name-status --no-renames "$base" HEAD -- | LC_ALL=C sort)
(
    cd "$here"
    printf '%s  kit.sha256\n' "${QA_MANIFEST_SHA256:?}" | sha256sum --status --strict -c -
    sha256sum --status --strict -c kit.sha256
)
bin_hash=df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
printf 'base=%s\nbase_tree=%s\nqa_commit=%s\nqa_tree=%s\nqa_kit_sha256=%s\ngodot_zip_sha256=%s\n' \
       "$base" "$base_tree" "$GITHUB_SHA" "$(git -C "$source" rev-parse HEAD^{tree})" "$QA_MANIFEST_SHA256" "$bin_hash" >"$job/provenance.txt"
[[ "$(uname -m)" == x86_64 ]]
df -Pk "$job" | awk 'NR==2 { if ($4 < 1024000) exit 1 }'
scratch="$(mktemp -d "$job/work.XXXXXXXX")"
status=dependencies
if ! command -v xvfb-run >/dev/null || ! command -v xauth >/dev/null || ! dpkg-query -W -f='${db:Status-Abbrev}\n' libgl1-mesa-dri | grep -q '^ii '; then
    timeout --kill-after=5s 90s sudo apt-get -o Acquire::Retries=0 -qq update >"$job/dependencies.log" 2>&1
    timeout --kill-after=5s 90s sudo apt-get -o Acquire::Retries=0 -qy --no-install-recommends install xvfb xauth libgl1-mesa-dri >>"$job/dependencies.log" 2>&1
fi
status=official-engine
engine=Godot_v4.8-stable_linux.x86_64
curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --max-time 90 --max-filesize 70000000 \
    "https://github.com/godotengine/godot/releases/download/4.8-stable/$engine.zip" -o "$scratch/godot.zip" >"$job/engine.log" 2>&1
printf '%s  %s\n' "$bin_hash" "$scratch/godot.zip" | sha256sum --strict -c - >>"$job/engine.log" 2>&1
unzip -p "$scratch/godot.zip" "$engine" >"$scratch/godot"
chmod 0700 "$scratch/godot"
version="$("$scratch/godot" --version)"
[[ "$version" == 4.8.stable.official.6b1d9928d ]]
printf 'godot_cli_version=%s\ndisplay=xvfb-no-tcp\nrenderer=gl_compatibility-software\nseed=20261218\npreset=Fluidez\nsimulation_hz=60-not-a-benchmark\n' "$version" >>"$job/provenance.txt"
status=project-source
mkdir "$job/raw"
for arm in A B; do
    project="$scratch/$arm"
    mkdir "$project"
    git -C "$source" archive --format=tar "$base" | tar -xf - -C "$project"
    if [[ "$arm" == B ]]; then
        patch -d "$project" --batch --forward -p1 --fuzz=0 <"$here/outer-cut-production.patch"
    fi
    cp "$here"/{capture_outer_cut.gd,verify_outer_cut.gd} "$project/tools/"
    python3 -I "$here/evidence.py" inventory "$source" "$project" "$arm" before >"$job/source-$arm.json"
    private="$scratch/private-$arm"
    mkdir -p "$private"/{home,data,cache,config,runtime,tmp}
    status="import-$arm"
    (
        ulimit -c 0
        ulimit -f 32768
        timeout --kill-after=8s 125s env -i PATH=/usr/bin:/bin LANG=C.UTF-8 HOME="$private/home" XDG_DATA_HOME="$private/data" \
            XDG_CONFIG_HOME="$private/config" XDG_CACHE_HOME="$private/cache" XDG_RUNTIME_DIR="$private/runtime" TMPDIR="$private/tmp" \
            "$scratch/godot" --headless --audio-driver Dummy --path "$project" --editor --import
    ) >"$job/import-$arm.log" 2>&1
    python3 -I "$here/evidence.py" inventory "$source" "$project" "$arm" after >"$scratch/source-after-$arm.json"
    cmp "$job/source-$arm.json" "$scratch/source-after-$arm.json"
    for layout in wide compact; do
        status="render-$arm-$layout"
        size=1056x594
        [[ "$layout" != compact ]] || size=320x568
        group="$job/raw/$arm-$layout"
        mkdir "$group"
        # Fresh user state for each run, and Xvfb never opens a TCP listener.
        session="$private/$layout"
        mkdir -p "$session"/{home,data,config,cache,runtime,tmp}
        (
            ulimit -c 0
            ulimit -f 32768
            timeout --kill-after=10s 160s env -i PATH=/usr/bin:/bin LANG=C.UTF-8 HOME="$session/home" XDG_DATA_HOME="$session/data" \
                XDG_CONFIG_HOME="$session/config" XDG_CACHE_HOME="$session/cache" XDG_RUNTIME_DIR="$session/runtime" TMPDIR="$session/tmp" \
                LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 \
                xvfb-run --auto-servernum --server-args='-screen 0 1280x1024x24 -nolisten tcp' \
                "$scratch/godot" --path "$project" --audio-driver Dummy --display-driver x11 --rendering-method gl_compatibility \
                --resolution "$size" --fixed-fps 60 --script res://tools/capture_outer_cut.gd -- "$layout" "$group"
        ) >"$job/render-$arm-$layout.log" 2>&1
        grep -Fx "BRIDGE_CAPTURE_OK $layout native-post-draw 12" "$job/render-$arm-$layout.log"
        if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$job/render-$arm-$layout.log"; then exit 1; fi
        python3 -I "$here/evidence.py" inventory "$source" "$project" "$arm" after >"$scratch/source-after-$arm.json"
        cmp "$job/source-$arm.json" "$scratch/source-after-$arm.json"
    done
done
status=seal-validated-native
python3 -I "$here/evidence.py" seal "$job"
status=complete-awaits-visual-review
