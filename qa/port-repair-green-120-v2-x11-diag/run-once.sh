#!/usr/bin/env bash
# Exact Test #120 + sealed GREEN product and fixture in a temporary Git index; one import and X11 test.
set -euo pipefail
umask 077
export LC_ALL=C GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
stage=EVENT
done_gate=no
trap 'rc=$?; if [[ $rc != 0 || $done_gate != yes ]]; then printf "PORT_REPAIR_GREEN_REJECT %s exit=%d\n" "$stage" "$rc" >&2; fi' EXIT
base=1c178ddfe4de199d5cd616094eae1fac85ea0380
base_tree=ce90af8f25d60ee1cde2345260ff71932a2de0a5
candidate_tree=26ffcaed71df236bbf874b6e3255d734f1f2e89f
branch=nyx/qa-port-repair-green-120-v2-x11-diag
name=port-repair-green-120-v2-x11-diag
workflow=.github/workflows/qa-port-repair-green-120-v2-x11-diag.yml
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
[[ "$(git rev-parse "$base:scripts/main.gd")" == 25f564d5dcb771574ff40f0a7e10c9b9008ab4a2 ]]
cmp -s <(printf 'A\t%s\n' "$workflow" "$here/green.patch" "$here/kit.sha256" "$here/run-once.sh" "$here/x11-adapter.gd"|sort) <(git diff --name-status --no-renames "$base" HEAD|sort)
for file in "$workflow" "$here/green.patch" "$here/kit.sha256" "$here/run-once.sh" "$here/x11-adapter.gd"; do
    [[ -f "$file" && ! -L "$file" && "$(git ls-tree HEAD -- "$file" | cut -d' ' -f1,2)" == '100644 blob' ]]
done
(
    cd "$here"
    printf '%s  kit.sha256\n' "${PORT_GREEN_KIT_SHA256:?}" | sha256sum --strict --status -c -
    sha256sum --strict --status -c kit.sha256
)
# Check only executables used to start Xvfb; the receipt requires the actual
# engine to use X11/llvmpipe and the actual Window targets to pass the fixture.
runtime_path=/usr/bin:/bin
stage=DISPLAY_XVFB_RUN_TOOL
xvfb_launcher=$(PATH="$runtime_path" command -v xvfb-run) || exit 1
[[ "$xvfb_launcher" == /usr/bin/xvfb-run || "$xvfb_launcher" == /bin/xvfb-run ]] || exit 1
stage=DISPLAY_XVFB_TOOL
PATH="$runtime_path" command -v Xvfb >/dev/null || exit 1
stage=DISPLAY_XAUTH_TOOL
PATH="$runtime_path" command -v xauth >/dev/null || exit 1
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
git apply --cached --check --whitespace=error -- "$here/green.patch" >>"$job/private/tree.log" 2>&1 || exit "$?"
git apply --cached --whitespace=error -- "$here/green.patch" >>"$job/private/tree.log" 2>&1 || exit "$?"
actual_tree=$(git write-tree 2>>"$job/private/tree.log") || exit "$?"
[[ "$actual_tree" == "$candidate_tree" && ! -s "$job/private/tree.log" ]] || exit 1
cmp -s <(printf 'M\t%s\n' scripts/main.gd tests/port_mission.gd|sort) <(git diff --cached --name-status --no-renames "$base"|sort) || exit 1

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
a578972282022aaba36c50b4c050fa6099db1313 scripts/main.gd
0148a8ae5d95cb159a9e1e18bdd25c9d0bc3387f scripts/yard.gd
10cfa0c97a18d84060103a54cf0ac1373f8a2fda scripts/world.gd
f18e079b43c81ce0b430aa9076e28974ca798102 scripts/night_loot_display.gd
0d71e0cbbcf8668c69d7df3a802c10322531e52a scripts/local_save.gd
cdced35da0b6ef451547f2a771aad140bacf87b1 scripts/coast_score.gd
3a3f433bc755f2be28cfdfea73c91271c182b35b main.tscn
3bb11ca64c8a76d63aaacef5ef7a2efec4264c4b project.godot
3ebc080ad7bbbe874b270e3806ed922f8789863e scripts/route.gd
15a5e7e35864e98c15b482f4dc3d2793493e251d tests/port_mission.gd
PINS
[[ ! -e "$job/project/tools" ]] || exit 1
install -d -m 700 "$job/project/tools"
install -m 600 "$here/x11-adapter.gd" "$job/project/tools/qa_port_green_entry.gd"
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
    timeout --kill-after=5s "$limit" env -i PATH="$runtime_path" LANG=C.UTF-8 TZ=UTC HOME="$x/home" \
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
stage=TEST_X11
x="$job/private/test"
[[ -d "$x/home" && -d "$x/data" && -d "$x/cache" && -d "$x/config" && -d "$x/state" &&
   -d "$x/runtime" && -d "$x/tmp" ]] || exit 2
(
    ulimit -c 0 || exit 2
    ulimit -f 131072 || exit 2
    cd "$job/project" || exit 2
    timeout --kill-after=5s 60s env -i PATH="$runtime_path" LANG=C.UTF-8 TZ=UTC HOME="$x/home" \
      XDG_DATA_HOME="$x/data" XDG_CONFIG_HOME="$x/config" XDG_CACHE_HOME="$x/cache" \
      XDG_RUNTIME_DIR="$x/runtime" XDG_STATE_HOME="$x/state" TMPDIR="$x/tmp" \
      LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 "$xvfb_launcher" --auto-servernum \
      -e "$job/private/xvfb.log" --server-args='-screen 0 1280x1024x24 -nolisten tcp' \
      /usr/bin/bash -c '
        set -euo pipefail
        [[ ${DISPLAY:-} =~ ^:[0-9]+(\.[0-9]+)?$ ]] || { printf "PORT_DISPLAY_LOCAL_UNAVAILABLE\n" >&2; exit 2; }
        printf "PORT_GREEN_X11_WRAPPER_STARTED requested=1280x1024x24\n"
        exec "$1" --path "$2" --display-driver x11 --rendering-method gl_compatibility --audio-driver Dummy \
          --resolution 390x844 --fixed-fps 60 --script res://tools/qa_port_green_entry.gd
      ' port-green "$job/private/godot" "$job/project"
) >"$job/private/test.stdout" 2>"$job/private/test.stderr"
stage=RECEIPT
python3 -I - "$job" "$GITHUB_SHA" "$base" "$base_tree" "$candidate_tree" <<'PY_EOF'
import hashlib,json,pathlib,re,sys
job, head, base, base_tree, candidate_tree=sys.argv[1:]
p=pathlib.Path(job)
h=lambda raw:hashlib.sha256(raw).hexdigest()
info={}

def reject(code, detail=None):
    report={'outcome':'NO-GREEN','failed':code,**info}
    if detail is not None:
        report.update(detail)
    classes_=report.pop('classes',{})
    report.update({f'count_{key}':value for key,value in classes_.items()})
    encoded=' '.join(f'{key}={value}' for key,value in report.items())
    if len(encoded)>1500:
        encoded='outcome=NO-GREEN failed=DIAG_CAP'
    print('PORT_GREEN_RECEIPT_DIAG',encoded,flush=True)
    raise SystemExit(1)

def capped(path,limit,code,empty=False):
    try:
        if not path.is_file() or path.is_symlink() or not (0 if empty else 1)<=path.stat().st_size<=limit:
            reject(code)
        with path.open('rb') as f:
            raw=f.read(limit+1)
    except OSError:
        reject(code)
    if not (0 if empty else 1)<=len(raw)<=limit:
        reject(code)
    return raw

out=capped(p/'private/test.stdout',16_384,'STDOUT_CAP')
info['stdout_sha256']=h(out)
err=capped(p/'private/test.stderr',4096,'STDERR_CAP',empty=True)
import_raw=capped(p/'private/import.log',2_097_152,'IMPORT_LOG_CAP')
if err:
    reject('STDERR_NONEMPTY',{'stderr_bytes':len(err),'stderr_sha256':h(err)})
try:
    lines=[line.strip() for line in out.decode('utf-8','strict').splitlines() if line.strip()]
except UnicodeError:
    reject('STDOUT_UTF8')
start='PORT_GREEN_X11_WRAPPER_STARTED requested=1280x1024x24'
engine=r'Godot Engine v4\.8\.stable\.official\.6b1d9928d(?: - https://godotengine\.org)? *'
renderer=r'OpenGL API [ -~]{1,200} - Compatibility - Using Device: [ -~]{1,140}llvmpipe[ -~]{0,160}'
known_vsync='WARNING: Could not set V-Sync mode, as changing V-Sync mode is not supported by the graphics driver.'
known_vsync_source='at: set_use_vsync (platform/linuxbsd/x11/gl_manager_x11.cpp:372)'

def classify(line):
    if line==start:return 'start'
    if re.fullmatch(engine,line):return 'banner'
    if re.fullmatch(renderer,line):return 'llvmpipe'
    if line.startswith('PORT_GREEN_BOOT '):return 'boot'
    if line.startswith('PORT_GREEN_DAY '):return 'day'
    if line.startswith('PORT_GREEN_MET '):return 'metric'
    if line=='PORT_GREEN_FLOW_OK':return 'flow'
    # These two known historical render lines are labeled, never permitted.
    if line==known_vsync:return 'known_vsync'
    if line==known_vsync_source:return 'known_vsync_source'
    if line.startswith('Godot Engine '):return 'other_banner'
    if line.startswith('OpenGL API '):return 'other_renderer'
    if line.startswith('PORT_GREEN_'):return 'other_protocol'
    return 'unknown'

classes=[classify(x) for x in lines]
count={name:classes.count(name) for name in ('start','banner','llvmpipe','boot','day','metric','flow','known_vsync','known_vsync_source','other_banner','other_renderer','other_protocol','unknown')}
info.update(stdout_clean_sha256=h(('\n'.join(lines)+('\n' if lines else '')).encode('utf-8')),
            line_count=len(lines),first_class=classes[0] if classes else 'empty',classes=count,
            wrapper_index=classes.index('start') if count['start'] else -1,
            known_vsync_pair=sum(x=='known_vsync' and y=='known_vsync_source' for x,y in zip(classes,classes[1:])))
# Preserve the original stdout shape predicate unchanged; collect response
# classes first and, if narrowly possible, the independently validated geometry.
shape_error=None
if not (len(lines)==16 and lines[0]==start):
    if not lines:
        shape_error='STDOUT_EMPTY'
    elif count['start']==0:
        shape_error='WRAPPER_MISSING'
    elif count['start']!=1:
        shape_error='WRAPPER_DUPLICATE'
    elif lines[0]!=start:
        shape_error='WRAPPER_ORDER'
    else:
        shape_error='LINE_COUNT'
if shape_error:
    info['format_failure']=shape_error
if count['banner']!=1:
    reject('BANNER_CONTRACT')
if count['llvmpipe']!=1:
    reject('RENDERER_CONTRACT')
if [line for line in lines if line.startswith('PORT_GREEN_BOOT ')]!=['PORT_GREEN_BOOT 1','PORT_GREEN_BOOT 2']:
    reject('BOOT_CONTRACT')
if [line for line in lines if line.startswith('PORT_GREEN_DAY ')]!=['PORT_GREEN_DAY 2','PORT_GREEN_DAY 3','PORT_GREEN_DAY 4','PORT_GREEN_DAY 5']:
    reject('DAY_CONTRACT')
if not lines or lines[-1]!='PORT_GREEN_FLOW_OK' or count['flow']!=1:
    reject('FLOW_CONTRACT')
metrics=[]
for line in lines:
    if not line.startswith('PORT_GREEN_MET '):
        continue
    row=re.fullmatch(r'PORT_GREEN_MET (RepairPort|PortTrade|PortBack) (320|568) (320|568) ([0-9]{5,6}) ([0-9]{5,6})',line)
    if not row:
        reject('METRIC_SYNTAX')
    kind,w,h_,hit_w,hit_h=row.groups()
    if not (44000<=int(hit_w)<=int(w)*1000 and 44000<=int(hit_h)<=int(h_)*1000):
        reject('METRIC_RANGE')
    if (int(w),int(h_)) not in {(320,568),(568,320)}:
        reject('METRIC_PROFILE')
    metrics.append([kind,int(w),int(h_),int(hit_w),int(hit_h)])
if len(metrics)!=6 or {tuple(row[:3]) for row in metrics}!={(key,w,h_) for key in ('RepairPort','PortTrade','PortBack') for w,h_ in ((320,568),(568,320))}:
    reject('METRIC_COUNT_OR_KEYS')
# The exact fixture cleans its own nonce. No residual synthetic/user files are allowed.
for home in (p/'private/import/data',p/'private/test/data'):
    if list(home.rglob('*.json*')):
        reject('SIDECAR_RESIDUE')
if shape_error:
    # These are diagnostic counts only, not a result or an uploaded receipt.
    # Do not count validated layout here if wrapper provenance is absent or ambiguous.
    if count['start']==1:
        reject(shape_error,{'validated_repair_day_count':4,'validated_layout_count':len(metrics)})
    reject(shape_error)
r={'base':base,'base_tree':base_tree,'green_tree':candidate_tree,'transport':head,'fixture_exit':0,
   'godot':'4.8.stable.official.6b1d9928d','backend':'local X11/llvmpipe in Actions, not Safari/physical device',
   'repair_days':[2,3,4,5],'gate':'appointments, payment, optional store, safe layout, nonce reload; no cinematic playback',
   'layout_rows_columns':['control','window_w','window_h','hit_w_millipixels','hit_h_millipixels'],
   'layout_rows':sorted(metrics),'import_sha256':h(import_raw),'test_stdout_sha256':h(out),'test_stderr_sha256':h(err)}
encoded=json.dumps(r,sort_keys=True,indent=2,ensure_ascii=True)+'\n'
if len(encoded.encode('ascii'))>=2500:
    reject('RECEIPT_CAP')
(p/'receipt/verified.json').write_text(encoded)
print('PORT_REPAIR_GREEN_VERIFIED',base,candidate_tree)
PY_EOF
# No test logs, saved files, import cache or unvalidated artifacts are published.
dest="$tmp/$name-verified.json"
[[ ! -e "$dest" && ! -L "$dest" ]]
install -m 600 "$job/receipt/verified.json" "$dest"
done_gate=yes
