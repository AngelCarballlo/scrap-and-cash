#!/usr/bin/env bash
# Exact Test #120 + one test patch in a temporary Git index; one isolated import and RED proof.
set -euo pipefail
umask 077
export LC_ALL=C GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
stage=EVENT
done_gate=no
trap 'rc=$?; if [[ $rc != 0 || $done_gate != yes ]]; then printf "PORT_REPAIR_RED_REJECT %s exit=%d\n" "$stage" "$rc" >&2; fi' EXIT
base=1c178ddfe4de199d5cd616094eae1fac85ea0380
base_tree=ce90af8f25d60ee1cde2345260ff71932a2de0a5
candidate_tree=6ef99b923eba2d3a3774610270579a69ba494031
branch=nyx/qa-port-repair-red-120-v1
name=port-repair-red-120-v1
workflow=.github/workflows/qa-port-repair-red-120-v1.yml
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
[[ "$(git rev-parse "$base:tests/port_mission.gd")" == 77bb323bc053869d4b10ef1c0b2a7c3c2c6b9206 ]]
cmp -s <(printf 'A\t%s\n' "$workflow" "$here/a-fixture.patch" "$here/kit.sha256" "$here/run-once.sh"|sort) <(git diff --name-status --no-renames "$base" HEAD|sort)
for file in "$workflow" "$here/a-fixture.patch" "$here/kit.sha256" "$here/run-once.sh"; do
    [[ -f "$file" && ! -L "$file" && "$(git ls-tree HEAD -- "$file" | cut -d' ' -f1,2)" == '100644 blob' ]]
done
(
    cd "$here"
    printf '%s  kit.sha256\n' "${PORT_RED_KIT_SHA256:?}" | sha256sum --strict --status -c -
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
install -d -m 700 "$job"/{private/import,private/test}/{home,data,cache,config,state,runtime,tmp}
# Every command is checked explicitly, even if a future caller uses this
# block in a conditional where Bash suppresses errexit.
stage=CANDIDATE_TREE
object_source=$(git rev-parse --path-format=absolute --git-path objects 2>"$job/private/tree.log") || exit "$?"
export GIT_OBJECT_DIRECTORY="$job/objects" GIT_ALTERNATE_OBJECT_DIRECTORIES="$object_source" GIT_INDEX_FILE="$job/index" || exit "$?"
git read-tree "$base" >>"$job/private/tree.log" 2>&1 || exit "$?"
git apply --cached --check --whitespace=error -- "$here/a-fixture.patch" >>"$job/private/tree.log" 2>&1 || exit "$?"
git apply --cached --whitespace=error -- "$here/a-fixture.patch" >>"$job/private/tree.log" 2>&1 || exit "$?"
actual_tree=$(git write-tree 2>>"$job/private/tree.log") || exit "$?"
[[ "$actual_tree" == "$candidate_tree" && ! -s "$job/private/tree.log" ]] || exit 1
[[ "$(git diff --cached --name-status --no-renames "$base")" == $'M\ttests/port_mission.gd' ]] || exit 1

stage=PROJECT_SCOPE
# Export only the project closure and real RED fixture. No review/, tools, other tests or media ZIPs.
paths=(assets scripts project.godot main.tscn tests/port_mission.gd)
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
3ebc080ad7bbbe874b270e3806ed922f8789863e scripts/route.gd
b0e22e3f00e06ae707a841a8b87f42c02125fde1 tests/port_mission.gd
PINS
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
    [[ -d "$x/home" && -d "$x/data" && -d "$x/cache" && -d "$x/config" && -d "$x/state" &&
       -d "$x/runtime" && -d "$x/tmp" ]] || exit 2
    ulimit -c 0 || exit 2
    ulimit -f 131072 || exit 2
    cd "$job/project" || exit 2
    timeout --kill-after=5s "$limit" env -i PATH=/usr/bin:/bin LANG=C.UTF-8 TZ=UTC HOME="$x/home" \
      XDG_DATA_HOME="$x/data" XDG_CONFIG_HOME="$x/config" XDG_CACHE_HOME="$x/cache" \
      XDG_RUNTIME_DIR="$x/runtime" XDG_STATE_HOME="$x/state" TMPDIR="$x/tmp" \
      "$job/private/godot" --headless --audio-driver Dummy --path "$job/project" "$@"
)
clean_log() {
    local log=$1
    grep -Eq '^Godot Engine v4\.8\.stable\.official\.6b1d9928d( |$)' "$log" &&
      ! grep -Eq '(SCRIPT ERROR:|^ERROR:|^ERROR |ObjectDB instances (were )?leaked|resources still in use|^Segmentation fault)' "$log"
}
stage=IMPORT
engine import 70s --editor --import >"$job/private/import.log" 2>&1
clean_log "$job/private/import.log"
[[ -d "$job/project/.godot/imported" ]]
stage=TEST_EXPECTED_EXIT
status=0
engine test 35s --fixed-fps 60 --script res://tests/port_mission.gd >"$job/private/test.stdout" 2>"$job/private/test.stderr" || status=$?
# Exactly 1 from the fixture, not timeout, a signal, infrastructure or an all-green result.
[[ "$status" == 1 ]] || exit 1
stage=RECEIPT
python3 -I - "$job" "$GITHUB_SHA" "$base" "$base_tree" "$candidate_tree" <<'PY_EOF'
import hashlib,json,pathlib,re,sys
job, head, base, base_tree, candidate_tree=sys.argv[1:]
p=pathlib.Path(job)

def capped(path, limit):
    assert path.is_file() and not path.is_symlink() and 0<path.stat().st_size<=limit
    with path.open('rb') as f:
        raw=f.read(limit+1)
    assert 0<len(raw)<=limit
    return raw

out=capped(p/'private/test.stdout',4096)
err=capped(p/'private/test.stderr',4096)
import_raw=capped(p/'private/import.log',2_097_152)
expected=b'PORT_REPAIR_UNAVAILABLE day=3\nPORT_REPAIR_UNAVAILABLE day=5\n'
assert err==expected
nonblank=[line for line in out.decode('utf-8','strict').splitlines() if line.strip()]
assert len(nonblank)==1 and re.fullmatch(r'Godot Engine v4\.8\.stable\.official\.6b1d9928d(?: - https://godotengine\.org)? *',nonblank[0])
for home in (p/'private/import/data',p/'private/test/data'):
    saves=set()
    for path in home.rglob('*.json*'):
        assert path.is_file() and not path.is_symlink() and home.name=='data' and home.parent.name=='test'
        match=re.fullmatch(r'(qa-port-mission-[0-9]+-[0-9]+\.json)(?:\.tmp|\.bak(?:\.tmp)?|\.recovered(?:\.tmp)?)?',path.name)
        assert match
        saves.add(match[1])
    assert len(saves)<=1
h=lambda raw:hashlib.sha256(raw).hexdigest()
r={'base':base,'base_tree':base_tree,'fixture_only_tree':candidate_tree,'transport':head,
   'fixture_path':'tests/port_mission.gd','fixture_blob':'b0e22e3f00e06ae707a841a8b87f42c02125fde1',
   'godot':'4.8.stable.official.6b1d9928d','fixture_exit':1,
   'red_markers':expected.decode().splitlines(),'control_days_expected_passed':[2,4],
   'proof':'one native expected-red run; not a fix, capture, or device result',
   'import_log_sha256':h(import_raw),'test_stdout_sha256':h(out),'test_stderr_sha256':h(err)}
encoded=json.dumps(r,sort_keys=True,indent=2,ensure_ascii=True)+'\n'
assert len(encoded.encode('ascii'))<1500
(p/'receipt/verified.json').write_text(encoded)
print('PORT_REPAIR_RED_VERIFIED',base,candidate_tree)
PY_EOF
# No test logs, saved files, import cache or unvalidated artifacts are published.
dest="$tmp/$name-verified.json"
[[ ! -e "$dest" && ! -L "$dest" ]]
install -m 600 "$job/receipt/verified.json" "$dest"
done_gate=yes
