#!/usr/bin/env bash
# Stage 1 checkout and exact tree; stage 2 one isolated import and one World smoke.
set -euo pipefail
umask 077
export LC_ALL=C GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
stage=EVENT
done_gate=no
trap 'rc=$?; if [[ $rc != 0 || $done_gate != yes ]]; then printf "LOOT_WORLD_REJECT %s exit=%d\n" "$stage" "$rc" >&2; fi' EXIT
base=f089abdf8919379eb6c2e2e7c9df0caa3f106a0c
base_tree=b3370da2fd0743de013c740740499122ba195738
candidate_tree=b20279281cf369ce61af0a1c4e438ab05c85c54f
branch=nyx/qa-night-loot-world-119-v3
name=night-loot-world-119-v3
workflow=.github/workflows/qa-night-loot-world-119-v3.yml
repo=AngelCarballlo/scrap-and-cash
[[ ${GITHUB_ACTIONS:-} == true && ${GITHUB_REPOSITORY:-} == "$repo" && ${GITHUB_EVENT_NAME:-} == create &&
   ${GITHUB_REF:-} == "refs/heads/$branch" && ${GITHUB_RUN_ATTEMPT:-} == 1 && ${GITHUB_RUN_NUMBER:-} == 1 &&
   ${GITHUB_SHA:-} =~ ^[0-9a-f]{40}$ && ${GITHUB_WORKFLOW_SHA:-} == "$GITHUB_SHA" &&
   ${GITHUB_WORKFLOW_REF:-} == "$repo/$workflow@$GITHUB_REF" ]]
jq -e --arg b "$branch" '.ref_type=="branch" and .ref==$b' "${GITHUB_EVENT_PATH:?}" >/dev/null
cd "${GITHUB_WORKSPACE:?}"
here="qa/$name"
stage=TRANSPORT
[[ "$(git rev-parse HEAD)" == "$GITHUB_SHA" && "$(git rev-list --parents -n1 HEAD)" == "$GITHUB_SHA $base" &&
   "$(git rev-parse "$base^{tree}")" == "$base_tree" && -z "$(git status --porcelain --untracked-files=all)" ]]
[[ "$(git rev-parse "$base:tests/coast_score_resume.gd")" == b997a451f3703d3e10ea90d50b7f49eeeedd32ac ]]
cmp -s <(printf 'A\t%s\n' "$workflow" "$here/candidate.patch" "$here/kit.sha256" "$here/run-once.sh" "$here/smoke.gd"|sort) <(git diff --name-status --no-renames "$base" HEAD|sort)
for file in "$workflow" "$here/candidate.patch" "$here/kit.sha256" "$here/run-once.sh" "$here/smoke.gd"; do
    [[ -f "$file" && ! -L "$file" && "$(git ls-tree HEAD -- "$file" | cut -d' ' -f1,2)" == '100644 blob' ]]
done
(
    cd "$here"
    printf '%s  kit.sha256\n' "${LOOT_KIT_SHA256:?}" | sha256sum --strict --status -c -
    sha256sum --strict --status -c kit.sha256
)
stage=STORAGE
[[ "$(uname -m)" == x86_64 ]]
tmp=$(realpath -e "${RUNNER_TEMP:?}")
source=$(pwd -P)
[[ "$tmp/" != "$source/"* && "$source/" != "$tmp/"* ]]
df -Pk "$tmp" | awk 'NR==2 { if ($4 < 1048576) exit 1 }'
job=$(mktemp -d "$tmp/$name.XXXXXXXX")
install -d -m 700 "$job"/{project,objects,private,receipt}
install -d -m 700 "$job"/{private/import,private/world}/{home,data,cache,config,runtime,tmp}
# Every command is checked explicitly, even if a future caller uses this
# block in a conditional where Bash suppresses errexit.
stage=CANDIDATE_TREE
object_source=$(git rev-parse --path-format=absolute --git-path objects 2>"$job/private/tree.log") || exit "$?"
export GIT_OBJECT_DIRECTORY="$job/objects" GIT_ALTERNATE_OBJECT_DIRECTORIES="$object_source" GIT_INDEX_FILE="$job/index" || exit "$?"
git read-tree "$base" >>"$job/private/tree.log" 2>&1 || exit "$?"
git apply --cached --check --whitespace=error -- "$here/candidate.patch" >>"$job/private/tree.log" 2>&1 || exit "$?"
git apply --cached --whitespace=error -- "$here/candidate.patch" >>"$job/private/tree.log" 2>&1 || exit "$?"
actual_tree=$(git write-tree 2>>"$job/private/tree.log") || exit "$?"
[[ "$actual_tree" == "$candidate_tree" && ! -s "$job/private/tree.log" ]] || exit 1

stage=PROJECT_SCOPE
# The exact project closure is assets+scripts+entry+input harness; no cinematic source ZIPs.
paths=(assets scripts project.godot main.tscn tools/test_input.gd)
: >"$job/private/scope.log" || exit "$?"
git ls-tree -l -r "$candidate_tree" -- "${paths[@]}" 2>>"$job/private/scope.log" | \
  awk '($1!="100644" && $1!="100755") || $2!="blob" || $4 !~ /^[0-9]+$/ {bad=1} {n+=$4} END {exit bad || n<1 || n>134217728}' \
  >>"$job/private/scope.log" 2>&1 || exit "$?"
[[ ! -s "$job/private/scope.log" ]] || exit 1

stage=PROJECT_ARCHIVE
: >"$job/private/archive.log" || exit "$?"
git archive --format=tar "$candidate_tree" "${paths[@]}" 2>>"$job/private/archive.log" | \
  tar -xf - -C "$job/project" >>"$job/private/archive.log" 2>&1 || exit "$?"
[[ ! -s "$job/private/archive.log" ]] || exit 1
unset GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_INDEX_FILE || exit "$?"
stage=BLOBS
while read -r sha path; do
    [[ -f "$job/project/$path" && ! -L "$job/project/$path" && "$(git hash-object "$job/project/$path")" == "$sha" ]]
done <<'PINS'
25f564d5dcb771574ff40f0a7e10c9b9008ab4a2 scripts/main.gd
0148a8ae5d95cb159a9e1e18bdd25c9d0bc3387f scripts/yard.gd
10cfa0c97a18d84060103a54cf0ac1373f8a2fda scripts/world.gd
f18e079b43c81ce0b430aa9076e28974ca798102 scripts/night_loot_display.gd
0d71e0cbbcf8668c69d7df3a802c10322531e52a scripts/local_save.gd
cdced35da0b6ef451547f2a771aad140bacf87b1 scripts/coast_score.gd
3a3f433bc755f2be28cfdfea73c91271c182b35b main.tscn
3bb11ca64c8a76d63aaacef5ef7a2efec4264c4b project.godot
0ff558327da0bce6267b8cf6d02eab793956911e tools/test_input.gd
PINS
install -m 600 "$here/smoke.gd" "$job/project/tools/qa_night_reward_world.gd"
stage=ENGINE
bin=Godot_v4.8-stable_linux.x86_64
curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --max-time 45 --max-filesize 70000000 \
  "https://github.com/godotengine/godot/releases/download/4.8-stable/$bin.zip" -o "$job/private/godot.zip" >"$job/private/engine.log" 2>&1
printf '%s  %s\n' df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893 "$job/private/godot.zip" | sha256sum --strict --status -c -
unzip -p "$job/private/godot.zip" "$bin" >"$job/private/godot"
printf '%s  %s\n' 282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a "$job/private/godot" | sha256sum --strict --status -c -
chmod 700 "$job/private/godot"
engine() (
    local label=$1 limit=$2
    shift 2
    local x="$job/private/$label"
    ulimit -c 0
    ulimit -f 131072
    cd "$job/project"
    timeout --kill-after=5s "$limit" env -i PATH=/usr/bin:/bin LANG=C.UTF-8 TZ=UTC HOME="$x/home" \
      XDG_DATA_HOME="$x/data" XDG_CONFIG_HOME="$x/config" XDG_CACHE_HOME="$x/cache" \
      XDG_RUNTIME_DIR="$x/runtime" TMPDIR="$x/tmp" \
      "$job/private/godot" --headless --audio-driver Dummy --path "$job/project" "$@"
)
clean_log() {
    local log=$1
    grep -Eq '^Godot Engine v4\.8\.stable\.official\.6b1d9928d( |$)' "$log" &&
      ! grep -Eq '(SCRIPT ERROR:|^ERROR:|^ERROR |ObjectDB instances leaked|resources still in use|^Segmentation fault)' "$log"
}
stage=IMPORT
engine import 70s --editor --import >"$job/private/import.log" 2>&1
clean_log "$job/private/import.log"
[[ -d "$job/project/.godot/imported" ]]
stage=WORLD
engine world 35s --script res://tools/qa_night_reward_world.gd >"$job/private/world.log" 2>&1
clean_log "$job/private/world.log"
stage=RECEIPT
python3 -I - "$job" "$GITHUB_SHA" "$base" "$base_tree" "$candidate_tree" <<'PY'
import hashlib, json, pathlib, re, sys
job, head, base, base_tree, candidate_tree=sys.argv[1:]
p=pathlib.Path(job)
raw=(p/'private'/'world.log').read_bytes()
assert 0<len(raw)<2_097_152
text=raw.decode()
assert text.splitlines().count('LOOT_WORLD_OK')==1
obs=re.findall(r'^LOOT_WORLD_OBS queued=(1601) pool=(64) remaining=(1163) night_world_cpu_us=(\d{1,8}) day_world_cpu_us=(\d{1,8}) pickup_cpu_us=(\d{1,8})$',text,re.M)
assert len(obs)==1
assert not list((p/'private'/'world'/'data').rglob('night-reward-pool-probe.json*'))
fields=('queued','pool','remaining','night_world_cpu_us','day_world_cpu_us','pickup_cpu_us')
r=dict(zip(fields,map(int,obs[0])))
r.update(base=base,base_tree=base_tree,candidate_tree=candidate_tree,transport=head,
         godot='4.8.stable.official.6b1d9928d',proof='headless native scene and synchronous CPU only; not video, FPS, GPU, Safari',
         import_log_sha256=hashlib.sha256((p/'private'/'import.log').read_bytes()).hexdigest(),
         smoke_log_sha256=hashlib.sha256(raw).hexdigest())
encoded=json.dumps(r,sort_keys=True,indent=2,ensure_ascii=True)+'\n'
assert len(encoded)<1500
(p/'receipt'/'verified.json').write_text(encoded)
print('LOOT_WORLD_VERIFIED',base,candidate_tree)
PY
# Only a validated observation is public; raw import, checkout and runtime logs remain private.
dest="$tmp/$name-verified.json"
[[ ! -e "$dest" && ! -L "$dest" ]]
install -m 600 "$job/receipt/verified.json" "$dest"
done_gate=yes
