#!/usr/bin/env bash
# Future read-only, one-shot optics. No product commits, no publish/functional gate.
set -euo pipefail
umask 077
export LC_ALL=C GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
base=1c178ddfe4de199d5cd616094eae1fac85ea0380
base_tree=ce90af8f25d60ee1cde2345260ff71932a2de0a5
green_tree=55c90fc3a783555e8fce6653624440a261579306
repo=AngelCarballlo/scrap-and-cash
name=port-optics-120-split-v2-x11
branch="nyx/qa-$name"
workflow=".github/workflows/qa-$name.yml"
here="qa/$name"
stage=EVENT
job=
trap 'rc=$?; if [[ -n "$job" ]]; then rm -rf -- "$job"; fi; if (( rc )); then printf "PORT_OPTICS_TRANSPORT:REJECT %s exit=%d\n" "$stage" "$rc" >&2; fi' EXIT

[[ ${GITHUB_ACTIONS:-} == true && ${GITHUB_REPOSITORY:-} == "$repo" && ${GITHUB_EVENT_NAME:-} == create &&
   ${GITHUB_REF:-} == "refs/heads/$branch" && ${GITHUB_RUN_ATTEMPT:-} == 1 && ${GITHUB_RUN_NUMBER:-} == 1 &&
   ${GITHUB_SHA:-} =~ ^[0-9a-f]{40}$ && ${GITHUB_WORKFLOW_SHA:-} == "$GITHUB_SHA" &&
   ${GITHUB_WORKFLOW_REF:-} == "$repo/$workflow@$GITHUB_REF" ]]
jq -e --arg b "$branch" '.ref_type=="branch" and .ref==$b' "${GITHUB_EVENT_PATH:?}" >/dev/null
cd "${GITHUB_WORKSPACE:?}"
stage=SOURCE_PINS
[[ "$(git rev-parse HEAD)" == "$GITHUB_SHA" && "$(git rev-list --parents -n1 HEAD)" == "$GITHUB_SHA $base" &&
   "$(git rev-parse "$base^{tree}")" == "$base_tree" && -z "$(git status --porcelain --untracked-files=all)" ]]
transport_tree=$(git rev-parse 'HEAD^{tree}')
payload=(green.patch kit.sha256 png_gate_pinned.py port_ab.gd run-optics.sh transport_gate.py verify.py)
expected=("$workflow" "${payload[@]/#/$here/}")
cmp -s <(printf 'A\t%s\n' "${expected[@]}"|sort) <(git diff --name-status --no-renames "$base" HEAD|sort)
for f in "${expected[@]}"; do
  [[ -f "$f" && ! -L "$f" && "$(git ls-tree HEAD -- "$f" | cut -d' ' -f1,2)" == '100644 blob' &&
     "$(git rev-parse "HEAD:$f")" == "$(git hash-object --no-filters "$f")" ]]
done
(
  cd "$here"
  printf '%s  kit.sha256\n' "${PORT_OPTICS_KIT_SHA256:?}" | sha256sum --strict --status -c -
  sha256sum --strict --status -c kit.sha256
)
[[ "$(git rev-parse "$base:scripts/main.gd")" == 25f564d5dcb771574ff40f0a7e10c9b9008ab4a2 &&
   "$(git rev-parse "$base:tests/port_mission.gd")" == 77bb323bc053869d4b10ef1c0b2a7c3c2c6b9206 ]]

runtime=/usr/bin:/bin
stage=DISPLAY_XVFB_RUN_TOOL
xvfb_launcher=$(PATH="$runtime" command -v xvfb-run)
[[ "$xvfb_launcher" == /usr/bin/xvfb-run || "$xvfb_launcher" == /bin/xvfb-run ]]
stage=DISPLAY_XVFB_TOOL
PATH="$runtime" command -v Xvfb >/dev/null
stage=DISPLAY_XAUTH_TOOL
PATH="$runtime" command -v xauth >/dev/null
stage=PRIVATE_STORAGE
[[ "$(uname -m)" == x86_64 ]]
tmp=$(realpath -e "${RUNNER_TEMP:?}")
source=$(pwd -P)
[[ "$tmp/" != "$source/"* && "$source/" != "$tmp/"* ]]
df -Pk "$tmp" | awk 'NR==2 {ok=$4>=1048576} END {exit !ok}'
out="$tmp/$name-verified"
[[ ! -e "$out" && ! -L "$out" ]]
job=$(mktemp -d "$tmp/$name.XXXXXXXX")
install -d -m 700 "$job"/{project,objects,private,raw,green}
gate="$source/$here/transport_gate.py"

stage=EXACT_PRODUCT_TREES
object_source=$(git rev-parse --path-format=absolute --git-path objects)
(
  export GIT_OBJECT_DIRECTORY="$job/objects" GIT_ALTERNATE_OBJECT_DIRECTORIES="$object_source" GIT_INDEX_FILE="$job/index"
  git read-tree "$base"
  git apply --cached --check --whitespace=error-all -- "$here/green.patch"
  git apply --cached --whitespace=error-all -- "$here/green.patch"
  [[ "$(git write-tree)" == "$green_tree" ]]
  cmp -s <(printf 'M\t%s\n' scripts/main.gd tests/port_mission.gd) \
    <(git diff --cached --name-status --no-renames "$base" | sort)
  git show "$green_tree:scripts/main.gd" >"$job/green/main.gd"
  git show "$green_tree:tests/port_mission.gd" >"$job/green/port_mission.gd"
) >"$job/private/tree.out" 2>"$job/private/tree.err"
[[ ! -s "$job/private/tree.err" ]]

stage=PROJECT_A
# No docs, saves, review media, master ZIPs, other QA packages or tests.
paths=(assets scripts project.godot main.tscn tests/port_mission.gd)
git ls-tree -l -r "$base" -- "${paths[@]}" | awk '
  ($1!="100644" && $1!="100755") || $2!="blob" || $4 !~ /^[0-9]+$/ {bad=1}
  {n+=$4} END {exit bad || n<1 || n>134217728}'
git archive --format=tar "$base" "${paths[@]}" 2>"$job/private/archive.err" | tar -xf - -C "$job/project" 2>"$job/private/unpack.err"
[[ ! -s "$job/private/archive.err" && ! -s "$job/private/unpack.err" && ! -e "$job/project/.godot" && ! -e "$job/project/tests/port_ab.gd" ]]
pin_blob() {
  [[ -f "$2" && ! -L "$2" && "$(git hash-object --no-filters "$2")" == "$1" ]]
}
while read -r sha path; do pin_blob "$sha" "$job/project/$path"; done <<'PINS'
25f564d5dcb771574ff40f0a7e10c9b9008ab4a2 scripts/main.gd
0148a8ae5d95cb159a9e1e18bdd25c9d0bc3387f scripts/yard.gd
10cfa0c97a18d84060103a54cf0ac1373f8a2fda scripts/world.gd
0d71e0cbbcf8668c69d7df3a802c10322531e52a scripts/local_save.gd
3a3f433bc755f2be28cfdfea73c91271c182b35b main.tscn
3bb11ca64c8a76d63aaacef5ef7a2efec4264c4b project.godot
77bb323bc053869d4b10ef1c0b2a7c3c2c6b9206 tests/port_mission.gd
PINS
install -m 600 "$here/port_ab.gd" "$job/project/tests/port_ab.gd"

stage=ENGINE
bin=Godot_v4.8-stable_linux.x86_64
curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --max-time 45 --max-filesize 70000000 \
  "https://github.com/godotengine/godot/releases/download/4.8-stable/$bin.zip" -o "$job/private/godot.zip" >"$job/private/engine.log" 2>&1
printf '%s  %s\n' df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893 "$job/private/godot.zip" | sha256sum --strict --status -c -
unzip -p "$job/private/godot.zip" "$bin" >"$job/private/godot"
printf '%s  %s\n' 282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a "$job/private/godot" | sha256sum --strict --status -c -
chmod 700 "$job/private/godot"

# Fresh isolated OS/Godot state per process, same one imported project. The optical fixture checks the XDG prefix.
engine() (
  local label=$1 limit=$2
  shift 2
  local h="$job/private/$label"
  install -d -m 700 "$h"/{home,port-ab-data-private,cache,config,state,runtime,tmp}
  ulimit -c 0
  ulimit -f 65536
  cd "$job/project"
  exec timeout --kill-after=5s "$limit" env -i PATH="$runtime" LANG=C.UTF-8 TZ=UTC HOME="$h/home" \
    XDG_DATA_HOME="$h/port-ab-data-private" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" \
    XDG_RUNTIME_DIR="$h/runtime" XDG_STATE_HOME="$h/state" TMPDIR="$h/tmp" \
    LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 "$@"
)
stage=IMPORT
engine import 70s "$job/private/godot" --headless --audio-driver Dummy --path "$job/project" --editor --import \
  >"$job/private/import.stdout" 2>"$job/private/import.stderr"
/usr/bin/python3 -B "$gate" import "$job/private/import.stdout" "$job/private/import.stderr"
[[ -d "$job/project/.godot/imported" ]]

capture() {
  local arm=$1 orient=$2 size=$3 c="$1-$2"
  stage="X11_$c"
  install -d -m 700 "$job/raw/$c"
  engine "$c" 45s "$xvfb_launcher" --auto-servernum -e "$job/private/$c-xvfb.log" \
    --server-args='-screen 0 1280x1024x24 -nolisten tcp' /usr/bin/bash -c '
      set -euo pipefail
      [[ ${DISPLAY:-} =~ ^:[0-9]+(\.[0-9]+)?$ ]] || exit 2
      printf "PORT_OPTICS_X11_WRAPPER_STARTED requested=1280x1024x24\n"
      exec "$@"
    ' port-optics "$job/private/godot" --path "$job/project" --display-driver x11 --rendering-method gl_compatibility \
      --audio-driver Dummy --resolution "$size" --fixed-fps 60 --script res://tests/port_ab.gd \
      -- "$job/raw/$c" "$arm" "$orient" >"$job/private/$c.stdout" 2>"$job/private/$c.stderr"
  stage="LOG_$c"
  /usr/bin/python3 -B "$gate" capture "$c" "$job/private/$c.stdout" "$job/private/$c.stderr"
}

capture A V 320x568
capture A H 568x320
stage=PROJECT_B
# Switch only the two exact B source leaves in the private project; keep A's imported resources.
pin_blob a578972282022aaba36c50b4c050fa6099db1313 "$job/green/main.gd"
pin_blob dc50c994da2da2d7f1355671938ab4ca1cc2c44f "$job/green/port_mission.gd"
install -m 600 "$job/green/main.gd" "$job/project/scripts/main.gd"
install -m 600 "$job/green/port_mission.gd" "$job/project/tests/port_mission.gd"
capture B V 320x568
capture B H 568x320

stage=PNG_AND_RECEIPTS
/usr/bin/python3 -B "$gate" seal "$job/raw" "$out" "$GITHUB_SHA" "$transport_tree"
