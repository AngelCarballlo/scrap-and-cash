#!/usr/bin/env bash
# GitHub hosted QA only. No repo write, deployment, release, or login.
set -euo pipefail
umask 077
export GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
base=f2ce9681e042a68abfff5a6aff0b311cd96cf4f9
ref=refs/heads/nyx/qa-canvas-ab-20261218
slug=AngelCarballlo/scrap-and-cash
[[ "${GITHUB_ACTIONS:-}" == true && "${GITHUB_REPOSITORY:-}" == "$slug" && "${GITHUB_REF:-}" == "$ref" && "${GITHUB_EVENT_NAME:-}" == push && "${GITHUB_RUN_ATTEMPT:-}" == 1 ]] || { echo 'Not the permitted first A/B branch push.' >&2; exit 2; }
python3 -I - "${GITHUB_EVENT_PATH:?}" "$ref" <<'PY'
import json
from pathlib import Path
import sys
event = json.loads(Path(sys.argv[1]).read_text())
assert (event.get("ref")==sys.argv[2] and event.get("created") is True
        and event.get("deleted") is False and event.get("forced") is False
        and event.get("before")=="0"*40), "Not a new non-forced branch push"
PY
if [[ "${1:-}" == --check-trigger ]]; then
    echo 'Only the one-shot trigger check ran.'
    exit 0
fi
[[ "$#" == 0 ]]
here="$(cd "$(dirname "$(realpath -e "$0")")" && pwd -P)"
source="$(realpath -e "${GITHUB_WORKSPACE:?}")"
job="$(realpath -e "${RUNNER_TEMP:?}/scrap-canvas-ab-20261218")"
[[ -d "$job/evidence" && ! -L "$job/evidence" ]]
state="$job/evidence/status.txt"
status=preflight
report_exit() {
    local rc="$?"
    printf 'stage=%s\nexit=%s\nscope=SMOKE_ONLY, software-rendered; no performance-gain verdict\n' "$status" "$rc" >"$state"
}
trap report_exit EXIT
: "${QA_KIT_MANIFEST_SHA256:?}" "${QA_GODOT_ZIP_SHA256:?}"
[[ "$(git -C "$source" rev-parse HEAD)" == "${GITHUB_SHA:?}" ]]
[[ "$(git -C "$source" rev-list -n1 --parents HEAD)" == "$GITHUB_SHA $base" ]]
[[ "$(git -C "$source" cat-file -t "$base")" == commit ]]
git -C "$source" diff --quiet --
git -C "$source" diff --cached --quiet --
expected=(
  .github/workflows/qa-scrapyard-canvas-ab-20261218.yml
  qa/canvas-ab-20261218/collect-evidence.py
  qa/canvas-ab-20261218/kit.sha256
  qa/canvas-ab-20261218/kit/README.md
  qa/canvas-ab-20261218/kit/bench_combat_canvas_ab.gd
  qa/canvas-ab-20261218/kit/compare.py
  qa/canvas-ab-20261218/kit/fixture.patch
  qa/canvas-ab-20261218/kit/preflight.py
  qa/canvas-ab-20261218/kit/production.patch
  qa/canvas-ab-20261218/kit/run-ab.sh
  qa/canvas-ab-20261218/run-once.sh
)
diff -u \
   <(printf 'A\t%s\n' "${expected[@]}" | LC_ALL=C sort) \
   <(git -C "$source" diff --name-status --no-renames "$base" HEAD -- | LC_ALL=C sort)
(
    cd "$here"
    printf '%s  kit.sha256\n' "$QA_KIT_MANIFEST_SHA256" | sha256sum --status --strict -c -
    sha256sum --status --strict -c kit.sha256
)
printf 'base=%s\nbranch_head=%s\nkit_v3_archive_sha256=77ac424d91ab73146cd80fdc2c8a9091c10d84ffc765f0054ff4a8d17ea76b45\nkit_manifest_sha256=%s\ngodot_release_zip_sha256=%s\npreset=quality\nresolution_portrait=390x844\nresolution_wide=1056x594\n' \
   "$base" "$GITHUB_SHA" "$QA_KIT_MANIFEST_SHA256" "$QA_GODOT_ZIP_SHA256" >"$job/provenance.txt"
[[ "$(uname -m)" == x86_64 ]]
df -Pk "$job" | awk 'NR==2 { if ($4 < 2400000) exit 1 }'
scratch="$(mktemp -d "$job/work.XXXXXXXX")"
status=dependencies
if ! command -v xvfb-run >/dev/null || ! command -v xauth >/dev/null || ! dpkg-query -W -f='${db:Status-Abbrev}\n' libgl1-mesa-dri | grep -q '^ii '; then
    timeout --kill-after=5s 110s sudo apt-get -o Acquire::Retries=0 -qq update >"$job/dependencies.log" 2>&1
    timeout --kill-after=5s 110s sudo apt-get -o Acquire::Retries=0 -qy --no-install-recommends install xvfb xauth libgl1-mesa-dri >>"$job/dependencies.log" 2>&1
fi
command -v xvfb-run >/dev/null
command -v xauth >/dev/null
status=official-engine
engine=Godot_v4.8-stable_linux.x86_64
url="https://github.com/godotengine/godot/releases/download/4.8-stable/$engine.zip"
curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
     --max-time 100 --max-filesize 70000000 "$url" -o "$scratch/godot.zip" >"$job/engine.log" 2>&1
printf '%s  %s\n' "$QA_GODOT_ZIP_SHA256" "$scratch/godot.zip" | sha256sum --strict -c - >>"$job/engine.log" 2>&1
unzip -p "$scratch/godot.zip" "$engine" >"$scratch/godot"
chmod 0700 "$scratch/godot"
version="$("$scratch/godot" --version)"
[[ "$version" == 4.8.stable.official.6b1d9928d ]]
printf 'godot_version=%s\n' "$version" >>"$job/provenance.txt"
mkdir "$scratch/tmp"
status=graphics-pilot
(
    ulimit -c 0
    ulimit -f 32768
    ALLOW_RASTER=1 GODOT="$scratch/godot" TMPDIR="$scratch/tmp" \
      timeout --kill-after=15s 720s bash "$here/kit/run-ab.sh" "$source" "$job/raw" 1
) >"$job/pilot.log" 2>&1
[[ -s "$job/raw/validated-smoke.json" ]]
status=smoke-complete
