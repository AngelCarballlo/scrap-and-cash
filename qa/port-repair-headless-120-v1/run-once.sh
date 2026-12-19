#!/usr/bin/env bash
# Exact Test #120 + the exact dock candidate with split QA; one headless import and one logic-only fixture.
set -euo pipefail
umask 077
export LC_ALL=C GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
stage=EVENT
done_gate=no
trap 'rc=$?; if [[ $rc != 0 || $done_gate != yes ]]; then printf "PORT_REPAIR_HEADLESS_REJECT %s exit=%d\n" "$stage" "$rc" >&2; fi' EXIT
base=1c178ddfe4de199d5cd616094eae1fac85ea0380
base_tree=ce90af8f25d60ee1cde2345260ff71932a2de0a5
candidate_tree=55c90fc3a783555e8fce6653624440a261579306
branch=nyx/qa-port-repair-headless-120-v1
name=port-repair-headless-120-v1
workflow=.github/workflows/qa-port-repair-headless-120-v1.yml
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
[[ "$(git rev-parse "$base:tests/port_mission.gd")" == 77bb323bc053869d4b10ef1c0b2a7c3c2c6b9206 &&
   "$(git rev-parse "$base:scripts/main.gd")" == 25f564d5dcb771574ff40f0a7e10c9b9008ab4a2 &&
   "$(git rev-parse "$base:.github/workflows/passive-magnet-check.yml")" == 7298ac18b11c129f54701a42e26ed4dbd8277cb4 ]]
cmp -s <(printf 'A\t%s\n' "$workflow" "$here/headless-green.patch" "$here/kit.sha256" "$here/run-once.sh" "$here/headless-adapter.gd"|sort) <(git diff --name-status --no-renames "$base" HEAD|sort)
for file in "$workflow" "$here/headless-green.patch" "$here/kit.sha256" "$here/run-once.sh" "$here/headless-adapter.gd"; do
    [[ -f "$file" && ! -L "$file" && "$(git ls-tree HEAD -- "$file" | cut -d' ' -f1,2)" == '100644 blob' ]]
done
(
    cd "$here"
    printf '%s  kit.sha256\n' "${PORT_HEADLESS_KIT_SHA256:?}" | sha256sum --strict --status -c -
    sha256sum --strict --status -c kit.sha256
)
stage=STORAGE
[[ "$(uname -m)" == x86_64 ]]
tmp=$(realpath -e "${RUNNER_TEMP:?}")
source=$(pwd -P)
[[ "$tmp/" != "$source/"* && "$source/" != "$tmp/"* ]]
df -Pk "$tmp" | awk 'NR==2 { if ($4 < 1048576) exit 1 }'
job=$(mktemp -d "$tmp/$name.XXXXXXXX")
install -d -m 700 "$job"/{project,objects,private,receipt,private/import,private/test}
install -d -m 700 "$job"/{private/import,private/test}/{home,data,cache,config,state,runtime,tmp}
private_dir() {
    local dir=$1 real metadata
    [[ "$dir" == "$job" || "$dir" == "$job/"* ]] && [[ -d "$dir" && ! -L "$dir" ]] || return 1
    real=$(realpath -e -- "$dir") && metadata=$(stat -c '%a:%u' -- "$dir") || return 1
    [[ "$real" == "$dir" && "$metadata" == "700:$EUID" ]]
}
fresh_private_dir() {
    local dir=$1 entries
    private_dir "$dir" || return 1
    entries=$(ls -A -- "$dir") || return 1
    [[ -z "$entries" ]]
}
# Every command is checked explicitly, even if a future caller uses this
# block in a conditional where Bash suppresses errexit.
stage=CANDIDATE_TREE
object_source=$(git rev-parse --path-format=absolute --git-path objects 2>"$job/private/tree.log") || exit "$?"
export GIT_OBJECT_DIRECTORY="$job/objects" GIT_ALTERNATE_OBJECT_DIRECTORIES="$object_source" GIT_INDEX_FILE="$job/index" || exit "$?"
git read-tree "$base" >>"$job/private/tree.log" 2>&1 || exit "$?"
git apply --cached --check --whitespace=error -- "$here/headless-green.patch" >>"$job/private/tree.log" 2>&1 || exit "$?"
git apply --cached --whitespace=error -- "$here/headless-green.patch" >>"$job/private/tree.log" 2>&1 || exit "$?"
actual_tree=$(git write-tree 2>>"$job/private/tree.log") || exit "$?"
[[ "$actual_tree" == "$candidate_tree" && ! -s "$job/private/tree.log" ]] || exit 1
[[ "$(git diff --cached --name-status --no-renames "$base")" == $'M\tscripts/main.gd\nM\ttests/port_mission.gd' ]] || exit 1

stage=PROJECT_SCOPE
# Export only the project closure and candidate fixture; add the sealed test-only adapter after export.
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
a578972282022aaba36c50b4c050fa6099db1313 scripts/main.gd
0148a8ae5d95cb159a9e1e18bdd25c9d0bc3387f scripts/yard.gd
10cfa0c97a18d84060103a54cf0ac1373f8a2fda scripts/world.gd
f18e079b43c81ce0b430aa9076e28974ca798102 scripts/night_loot_display.gd
0d71e0cbbcf8668c69d7df3a802c10322531e52a scripts/local_save.gd
cdced35da0b6ef451547f2a771aad140bacf87b1 scripts/coast_score.gd
3a3f433bc755f2be28cfdfea73c91271c182b35b main.tscn
3bb11ca64c8a76d63aaacef5ef7a2efec4264c4b project.godot
3ebc080ad7bbbe874b270e3806ed922f8789863e scripts/route.gd
dc50c994da2da2d7f1355671938ab4ca1cc2c44f tests/port_mission.gd
PINS
stage=ADAPTER
install -d -m 700 "$job/project/tools"
install -m 600 "$here/headless-adapter.gd" "$job/project/tools/qa_port_headless_entry.gd"
printf '%s  %s\n' 9202abd1a6f7e3d9f814d5903c440bd212010a97313025e96abbdf13172462ba \
    "$job/project/tools/qa_port_headless_entry.gd" | sha256sum --strict --status -c -
stage=ENGINE
bin=Godot_v4.8-stable_linux.x86_64
curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --max-time 45 --max-filesize 70000000 \
  "https://github.com/godotengine/godot/releases/download/4.8-stable/$bin.zip" -o "$job/private/godot.zip" >"$job/private/engine.log" 2>&1
printf '%s  %s\n' df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893 "$job/private/godot.zip" | sha256sum --strict --status -c -
unzip -p "$job/private/godot.zip" "$bin" >"$job/private/godot"
printf '%s  %s\n' 282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a "$job/private/godot" | sha256sum --strict --status -c -
chmod 700 "$job/private/godot"
check_profile() {
    local label=$1 directory
    [[ "$label" == import || "$label" == test ]] || return 1
    local x="$job/private/$label"
    private_dir "$job" && private_dir "$job/private" && private_dir "$x" || return 1
    for directory in home data cache config state runtime tmp; do
        fresh_private_dir "$x/$directory" || return 1
    done
    fresh_private_dir "$job/receipt"
}
engine() (
    local label=$1 limit=$2
    shift 2
    local x="$job/private/$label"
    ulimit -c 0 || exit 2
    ulimit -f 131072 || exit 2
    cd "$job/project" || exit 2
    local receipt_env=()
    if [[ "$label" == test ]]; then
        receipt_env+=("PORT_MISSION_RECEIPT_DIR=$job/receipt")
    fi
    timeout --kill-after=5s "$limit" env -i PATH=/usr/bin:/bin LANG=C.UTF-8 TZ=UTC HOME="$x/home" \
      XDG_DATA_HOME="$x/data" XDG_CONFIG_HOME="$x/config" XDG_CACHE_HOME="$x/cache" \
      XDG_RUNTIME_DIR="$x/runtime" XDG_STATE_HOME="$x/state" TMPDIR="$x/tmp" "${receipt_env[@]}" \
      "$job/private/godot" --headless --audio-driver Dummy --path "$job/project" "$@"
)
clean_log() {
    local log=$1
    grep -Eq '^Godot Engine v4\.8\.stable\.official\.6b1d9928d( |$)' "$log" &&
      ! grep -Eq '(SCRIPT ERROR:|^ERROR:|^ERROR |ObjectDB instances (were )?leaked|resources still in use|^Segmentation fault|\bRIDs?\b.*\bleaked\b|\b[Ll]eaked instances?\b)' "$log"
}
stage=PROFILE_IMPORT
check_profile import || exit 2
stage=IMPORT
engine import 70s --editor --import >"$job/private/import.log" 2>&1
clean_log "$job/private/import.log"
[[ -d "$job/project/.godot/imported" ]]
stage=PROFILE_TEST
check_profile test || exit 2
stage=TEST
engine test 35s --fixed-fps 60 --script res://tools/qa_port_headless_entry.gd >"$job/private/test.stdout" 2>"$job/private/test.stderr"
stage=RECEIPT
python3 -I - "$job" "$GITHUB_SHA" "$base" "$base_tree" "$candidate_tree" <<'PY_EOF'
import hashlib,json,pathlib,re,sys

job, head, base, base_tree, candidate_tree=sys.argv[1:]
p=pathlib.Path(job)

def require(condition,code):
    if not condition:
        print("PORT_HEADLESS_RECEIPT_REJECT",code,flush=True)
        raise SystemExit(1)

def capped(path,low,limit,code):
    try:
        require(path.is_file() and not path.is_symlink() and path.stat().st_nlink==1 and low<=path.stat().st_size<=limit,code)
        with path.open('rb') as f:
            raw=f.read(limit+1)
    except OSError:
        require(False,code)
    require(low<=len(raw)<=limit,code)
    return raw

def pairs(rows):
    d={}
    for key,value in rows:
        require(key not in d,"SCHEMA_DUPLICATE_KEY")
        d[key]=value
    return d

out=capped(p/'private/test.stdout',1,4096,"STDOUT_CAP")
err=capped(p/'private/test.stderr',0,4096,"STDERR_CAP")
import_raw=capped(p/'private/import.log',1,2_097_152,"IMPORT_CAP")
require(not err,"STDERR_NONEMPTY")
try:
    lines=[line for line in out.decode('utf-8','strict').splitlines() if line.strip()]
except UnicodeError:
    require(False,"BANNER_UTF8")
require(len(lines)==1 and re.fullmatch(r'Godot Engine v4\.8\.stable\.official\.6b1d9928d(?: - https://godotengine\.org)? *',lines[0]),"BANNER_OR_UNKNOWN_STDOUT")

# Refuse sidecars/symlinks in the two synthetic data profiles. The engine
# receipt lives outside both, with an explicit one-file allowlist.
for home in (p/'private/import/data',p/'private/test/data'):
    try:
        require(home.is_dir() and home.resolve(strict=True)==home,"XDG_PROFILE")
        require(all(not file.is_symlink() and '.json' not in file.name for file in home.rglob('*')),"XDG_RESIDUE")
    except OSError:
        require(False,"XDG_PROFILE")

receipt=p/'receipt'
source=receipt/'verified.json'
try:
    require(receipt.is_dir() and receipt.resolve(strict=True)==receipt and set(receipt.iterdir())=={source},"RECEIPT_PATHS")
except OSError:
    require(False,"RECEIPT_PATHS")
raw=capped(source,1,512,"RECEIPT_CAP")
try:
    row=json.loads(raw.decode('utf-8','strict'),object_pairs_hook=pairs,parse_constant=lambda _:require(False,"SCHEMA_CONSTANT"))
except (UnicodeError, ValueError, RecursionError):
    require(False,"SCHEMA_JSON")
expected={"schema":"scrapyard-port-headless/1","backend":"headless","geometry":"not_run",
    "main_boots":2,"paid_days":[2,3,4,5],"reload_checks":{"native_write":1,"roundtrip":1,"visit_available":1,"greeting":1},
    "residual_saves":0}
def precise(a,b):
    if type(a) is not type(b):
        return False
    if isinstance(b,dict):
        return a.keys()==b.keys() and all(precise(a[k],v) for k,v in b.items())
    if isinstance(b,list):
        return len(a)==len(b) and all(precise(x,y) for x,y in zip(a,b))
    return a==b
require(precise(row,expected),"SCHEMA_FIELDS_OR_CHECKS")
h=lambda b:hashlib.sha256(b).hexdigest()
validated={'base':base,'base_tree':base_tree,'candidate_tree':candidate_tree,'transport':head,
    'godot':'4.8.stable.official.6b1d9928d','fixture_exit':0,'fixture_blob':'dc50c994da2da2d7f1355671938ab4ca1cc2c44f',
    'adapter_sha256':'9202abd1a6f7e3d9f814d5903c440bd212010a97313025e96abbdf13172462ba',
    'scope':'headless gameplay and local synthetic save only; no physical geometry or cinematics',
    'checks':row,'engine_receipt_sha256':h(raw),'import_sha256':h(import_raw),'test_stdout_sha256':h(out),'test_stderr_sha256':h(err)}
encoded=json.dumps(validated,sort_keys=True,indent=2,ensure_ascii=True)+'\n'
require(len(encoded.encode('ascii'))<1500,"PUBLISH_CAP")
(p/'private/public-receipt.json').write_text(encoded,encoding='ascii')
print('PORT_REPAIR_HEADLESS_VERIFIED',base,candidate_tree)
PY_EOF
# No test logs, saved files, import cache or unvalidated artifacts are published.
dest="$tmp/$name-verified.json"
[[ ! -e "$dest" && ! -L "$dest" ]]
install -m 600 "$job/private/public-receipt.json" "$dest"
done_gate=yes
