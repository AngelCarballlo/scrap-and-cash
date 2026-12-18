#!/usr/bin/env bash
# Future separate graphics runner only. This creates no Git worktree or CI job.
set -euo pipefail
umask 077
if [[ "${1:-}" == "--help" ]]; then
    echo "Usage (external renderer only): ALLOW_RASTER=1 GODOT=/path/to/godot $0 /path/to/scrapyard-clone /new/output-dir [blocks]"
    exit 0
fi
if [[ "${ALLOW_RASTER:-0}" != 1 ]]; then
    echo "Refusing graphical execution without explicit ALLOW_RASTER=1." >&2
    exit 2
fi
[[ "$#" == 2 || "$#" == 3 ]] || { echo "Use --help" >&2; exit 2; }
here="$(cd "$(dirname "$(realpath -e "$0")")" && pwd -P)"
blocks="${3:-1}"
[[ "$blocks" =~ ^[1-9][0-9]?$ && "$blocks" -le 10 ]] || { echo "Use 1–10 ABBA blocks." >&2; exit 2; }
engine="$(realpath -e "$(command -v "${GODOT:-godot}")")"
command -v xvfb-run >/dev/null
command -v python3 >/dev/null
command -v patch >/dev/null
base=f2ce9681e042a68abfff5a6aff0b311cd96cf4f9
expected_baseline=3d7b8ba318d46fe60101dca4066c134dd49b5e56
expected_candidate=facac9a67ba8594a79e6fa52682b8c3084dc18b7
[[ "$(sha256sum "$here/production.patch" | cut -d' ' -f1)" == 1372ed28aee07525d99142c053c8492fa09cad6739dc91128d58ab686b7d2e25 ]]
[[ "$(sha256sum "$here/fixture.patch" | cut -d' ' -f1)" == 983f17d25f20ea0d787ff32eb4b9420aebf5641816b30797b0e4ae908bcf74d2 ]]

mapfile -d '' -t paths < <(python3 -I "$here/preflight.py" prepare "$here" "$1" "$2" "${TMPDIR:-/tmp}")
[[ "${#paths[@]}" == 4 ]] || exit 2
output="${paths[1]}"
scratch="${paths[2]}"
objects="${paths[3]}"
cleanup() { rm -rf -- "$scratch"; }
trap cleanup EXIT
cd "$scratch"
mkdir "$scratch"/{git-state,import-A,import-B,A,B}
isolated() {
    local state="$1"
    shift
    mkdir -p "$state"/{home,data,cache,config,runtime,tmp}
    env -i PATH=/usr/bin:/bin LANG=C.UTF-8 LC_ALL=C.UTF-8 \
      HOME="$state/home" XDG_DATA_HOME="$state/data" XDG_CACHE_HOME="$state/cache" \
      XDG_CONFIG_HOME="$state/config" XDG_RUNTIME_DIR="$state/runtime" TMPDIR="$state/tmp" \
      LIBGL_ALWAYS_SOFTWARE=1 "$@"
}
clean_git() {
    isolated "$scratch/git-state" env -i PATH=/usr/bin:/bin LANG=C.UTF-8 \
      HOME="$scratch/git-state/home" XDG_CONFIG_HOME="$scratch/git-state/config" \
      XDG_RUNTIME_DIR="$scratch/git-state/runtime" TMPDIR="$scratch/git-state/tmp" \
      GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null \
      GIT_NO_LAZY_FETCH=1 GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_ATTR_NOSYSTEM=1 \
      GIT_OBJECT_DIRECTORY="$objects" git -c core.hooksPath=/dev/null "$@"
}
# The scratch repository reads the specified object store, not source config,
# refs, checkout hooks, worktree metadata or filters.
isolated "$scratch/git-state" env GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null \
    git -c core.hooksPath=/dev/null init --quiet --bare --template= "$scratch/object-reader"
clean_git --git-dir="$scratch/object-reader" archive --format=tar "$base" | \
    python3 -I "$here/preflight.py" extract "$scratch/A"
cp -a "$scratch/A/." "$scratch/B/"

version="$(isolated "$scratch/git-state" "$engine" --version)"
[[ "$version" == 4.8.stable.* ]] || { echo "Exact Godot 4.8 stable required; got $version" >&2; exit 2; }
printf 'base=%s\ncandidate_main=%s\ngodot=%s\nblocks=%s\nLIBGL_ALWAYS_SOFTWARE=1\n' \
    "$base" "$expected_candidate" "$version" "$blocks" > "$output/environment.txt"
uname -a >> "$output/environment.txt"

blob_hash() {
    python3 -I -c 'from pathlib import Path; import hashlib,sys; b=Path(sys.argv[1]).read_bytes(); print(hashlib.sha1(("blob %d\0"%len(b)).encode()+b).hexdigest())' "$1"
}
# Keep the raw export and both before/after inventories outside the projects.
# Hashing is deliberately finished before timed frames begin.
mkdir "$output/source-manifests"
snapshot() {
    isolated "$scratch/git-state" python3 -I "$here/compare.py" --source-snapshot "$1" \
      > "$output/source-manifests/$2.json"
}
snapshot "$scratch/A" exported
for arm in A B; do
    project="$scratch/$arm"
    (cd "$project" && isolated "$scratch/git-state" patch --batch --forward --fuzz=0 -p1 < "$here/fixture.patch")
    if [[ "$arm" == B ]]; then
        (cd "$project" && isolated "$scratch/git-state" patch --batch --forward --fuzz=0 -p1 < "$here/production.patch")
    fi
    actual="$(blob_hash "$project/scripts/main.gd")"
    if [[ "$arm" == A ]]; then [[ "$actual" == "$expected_baseline" ]]; else [[ "$actual" == "$expected_candidate" ]]; fi
    cp "$here/bench_combat_canvas_ab.gd" "$project/tools/"
    snapshot "$project" "$arm-before"
    isolated "$scratch/import-$arm" timeout --kill-after=10s 240s "$engine" \
      --headless --path "$project" --editor --import >"$output/import-$arm.log" 2>&1
    if grep -Eq 'SCRIPT ERROR:|Parse Error:' "$output/import-$arm.log"; then exit 1; fi
    snapshot "$project" "$arm-after"
done
isolated "$scratch/git-state" python3 -I "$here/compare.py" --check-source "$output" >/dev/null

run() {
    local arm="$1" orientation="$2" mode="$3" out="$4" size user_state
    mkdir -p "$(dirname "$out")"
    mkdir "$out"
    user_state="$(mktemp -d "$scratch/run-state.XXXXXXXX")"
    size=390x844
    [[ "$orientation" != wide ]] || size=1056x594
    blob_hash "$scratch/$arm/scripts/main.gd" > "$out/source-main.txt"
    printf 'Running %s %s %s\n' "$arm" "$orientation" "$mode"
    isolated "$user_state" timeout --kill-after=10s 150s xvfb-run -a \
      -s '-screen 0 1600x1000x24 -nolisten tcp' "$engine" \
      --path "$scratch/$arm" --audio-driver Dummy --rendering-method gl_compatibility \
      --resolution "$size" --script res://tools/bench_combat_canvas_ab.gd -- \
      "orientation=$orientation" "mode=$mode" "output=$out" "warmup_s=3" "quiet_s=3" >"$out/run.log" 2>&1
    if grep -Eq 'SCRIPT ERROR:|Parse Error:' "$out/run.log"; then exit 1; fi
    [[ -s "$out/run.json" ]]
}
for orientation in portrait wide; do
    for ((b=1;b<=blocks;b++)); do
        printf -v block "block-%02d" "$b"
        folder="$output/timing/$orientation/$block"
        run A "$orientation" timing "$folder/0-A"
        run B "$orientation" timing "$folder/1-B"
        run B "$orientation" timing "$folder/2-B"
        run A "$orientation" timing "$folder/3-A"
    done
done
# Captures are a different run, and the final record is committed only after
# all PNG/state/hash validations pass.
for orientation in portrait wide; do
    for arm in A B; do
        run "$arm" "$orientation" capture "$output/capture/$orientation/$arm"
    done
done
# Fail if a rendered script changed any source or import sidecar later.
for arm in A B; do
    snapshot "$scratch/$arm" "$arm-final"
    cmp -- "$output/source-manifests/$arm-after.json" "$output/source-manifests/$arm-final.json"
done
isolated "$scratch/git-state" python3 -I "$here/compare.py" "$output" >"$output/.validated-smoke.json"
mv -- "$output/.validated-smoke.json" "$output/validated-smoke.json"
echo "SMOKE_ONLY: $output/validated-smoke.json"
