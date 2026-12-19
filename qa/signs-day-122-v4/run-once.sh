#!/usr/bin/env bash
set -euo pipefail
umask 077
export LC_ALL=C GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
base=c525c7961a8b62ef1626d6a2c4d22bb561cf00da
base_tree=c0ec9d7625f9c8e98a9fc72370a8b0856354b3c3
candidate_tree=661426c0f1ef097cd350d52de01f3bd1e9090864
fixture_sha=3f824b7e974b311b1d8893e0b2146d6e520cd6bfb0b5702eeeb2ac90525fa268
name=signs-day-122-v4
branch=nyx/qa-$name
workflow=.github/workflows/qa-$name.yml
repo=AngelCarballlo/scrap-and-cash
stage=EVENT
sealed=no
private=
phase_log=
expected_profile=
declare -a scopes=()
is_stage() {
    case "$1" in
      EVENT|TRANSPORT|STORAGE|DISPLAY_DEPS_X11|DISPLAY_DEPS_PILLOW|DISPLAY_DEPS_APT_UPDATE|DISPLAY_DEPS_APT_INSTALL|CANDIDATE_TREE|PROJECT_SCOPE_A|PROJECT_SCOPE_B|PROJECT_ARCHIVE_A|PROJECT_ARCHIVE_B|PROJECT_PINS_A|PROJECT_PINS_B|ENGINE|IMPORT_A|IMPORT_B|DRAW_A_H|DRAW_A_V|DRAW_B_H|DRAW_B_V|SAVE_A_H|SAVE_A_V|SAVE_B_H|SAVE_B_V|PACK_PREVIEW_H|PUBLISH_PREVIEW_H|CLEAN_PROFILES|PACK|PUBLISH_RECEIPT) return 0 ;;
      *) return 1 ;;
    esac
}
enter_stage() {
    if ! is_stage "$1"; then stage=STAGE_ENUM; exit 97; fi
    stage=$1
    phase_log=
    expected_profile=
    printf 'SIGNS_DAY_STAGE %s\n' "$stage"
}
last_phase() {
    local slice phase
    case "$expected_profile" in "A H"|"A V"|"B H"|"B V") ;; *) printf 'NONE'; return 0 ;; esac
    [[ -n "$phase_log" && "$phase_log" == "$private/"* && -f "$phase_log" && ! -L "$phase_log" &&
       "$(realpath -e -- "$phase_log" 2>/dev/null)" == "$phase_log" ]] || { printf 'NONE'; return 0; }
    slice=$(wc -c <"$phase_log") || { printf 'NONE'; return 0; }
    [[ "$slice" =~ ^[0-9]+$ && "$slice" -lt 2097152 ]] || { printf 'UNAVAILABLE'; return 0; }
    phase=$(awk -v prefix="SIGNS_DRAW_PHASE $expected_profile " '
      index($0,prefix)==1 {
         value=substr($0,length(prefix)+1)
         if(value ~ /^(BACKEND|PROFILE|SCENE|COMPOSITION|RAMP|WAREHOUSE|CROSSING|DISPATCH|NO_CHARGE|FUNDED_DISPATCH|FUNDED_GATE|RECEIPT|FREE_WORLD)$/) last=value
      }
      END {print (last == "") ? "NONE" : last}
    ' "$phase_log") || { printf 'UNAVAILABLE'; return 0; }
    case "$phase" in BACKEND|PROFILE|SCENE|COMPOSITION|RAMP|WAREHOUSE|CROSSING|DISPATCH|NO_CHARGE|FUNDED_DISPATCH|FUNDED_GATE|RECEIPT|FREE_WORLD|NONE) printf '%s' "$phase" ;; *) printf 'UNAVAILABLE' ;; esac
}
is_profile() {
    local d=$1
    [[ -n $private && "$d" == "$private/scrapyard-signs-day."* && -d "$d" && ! -L "$d" && -O "$d" &&
       "$(realpath -e -- "$d")" == "$d" ]]
}
cleanup() {
    local d
    for d in "${scopes[@]}"; do
        if [[ ! -e "$d" && ! -L "$d" ]]; then continue; fi
        is_profile "$d" || return 1
        rm -rf --one-file-system -- "$d" || return "$?"
        [[ ! -e "$d" && ! -L "$d" ]] || return 1
    done
}
finish() {
    local rc=$?
    trap - EXIT
    cleanup || rc=1
    if [[ $rc != 0 || $sealed != yes ]]; then
        [[ $rc != 0 ]] || rc=1
        printf 'SIGNS_DAY_REJECT %s phase=%s exit=%d\n' "$stage" "$(last_phase)" "$rc" >&2
    fi
    exit "$rc"
}
trap finish EXIT
enter_stage EVENT
[[ ${GITHUB_ACTIONS:-} == true && ${GITHUB_REPOSITORY:-} == "$repo" && ${GITHUB_EVENT_NAME:-} == create &&
   ${GITHUB_REF:-} == "refs/heads/$branch" && ${GITHUB_RUN_ATTEMPT:-} == 1 && ${GITHUB_RUN_NUMBER:-} == 1 &&
   ${GITHUB_SHA:-} =~ ^[0-9a-f]{40}$ && ${GITHUB_WORKFLOW_SHA:-} == "$GITHUB_SHA" &&
   ${GITHUB_WORKFLOW_REF:-} == "$repo/$workflow@$GITHUB_REF" ]] || exit 1
jq -e --arg b "$branch" '.ref_type=="branch" and .ref==$b' "${GITHUB_EVENT_PATH:?}" >/dev/null || exit "$?"
cd "${GITHUB_WORKSPACE:?}" || exit "$?"
here="qa/$name"
enter_stage "TRANSPORT"
[[ "$(git rev-parse HEAD)" == "$GITHUB_SHA" && "$(git rev-list --parents -n1 HEAD)" == "$GITHUB_SHA $base" &&
   "$(git rev-parse "$base^{tree}")" == "$base_tree" && -z "$(git status --porcelain --untracked-files=all)" ]] || exit 1
files=("$workflow" "$here/candidate.patch" "$here/kit.sha256" "$here/run-once.sh" "$here/signs_day_optics.gd" "$here/pack.py")
cmp -s <(printf 'A\t%s\n' "${files[@]}"|sort) <(git diff --name-status --no-renames "$base" HEAD|sort) || exit 1
for f in "${files[@]}"; do
    [[ -f "$f" && ! -L "$f" && "$(git ls-tree HEAD -- "$f" | cut -d' ' -f1,2)" == '100644 blob' ]] || exit 1
done
(
    cd "$here" || exit "$?"
    printf '%s  kit.sha256\n' "${SIGNS_KIT_SHA256:?}" | sha256sum --strict --status -c - || exit "$?"
    sha256sum --strict --status -c kit.sha256 || exit "$?"
) || exit "$?"
enter_stage "STORAGE"
[[ "$(uname -m)" == x86_64 ]] || exit 1
tmp=$(realpath -e "${RUNNER_TEMP:?}") || exit "$?"
source=$(pwd -P) || exit "$?"
[[ "$tmp/" != "$source/"* && "$source/" != "$tmp/"* ]] || exit 1
df -Pk "$tmp" | awk 'NR==2 { if ($4 < 1572864) exit 1 }' || exit "$?"
job=$(mktemp -d "$tmp/$name.XXXXXXXX") || exit "$?"
private="$job/private"
install -d -m 700 "$job"/{A,B,objects,private,raw,receipt} || exit "$?"
enter_stage "DISPLAY_DEPS_X11"
[[ -x /usr/bin/xvfb-run && -x /usr/bin/Xvfb && -x /usr/bin/xauth ]] || exit 1
pillow_ready() {
    /usr/bin/python3 -I -c 'from io import BytesIO; from PIL import Image, ImageChops, ImageDraw; image = Image.new("RGB", (1, 1)); image.save(BytesIO(), "PNG"); image.save(BytesIO(), "JPEG")'
}
enter_stage "DISPLAY_DEPS_PILLOW"
if ! pillow_ready >"$private/pillow-probe.log" 2>&1; then
    # Ubuntu 24.04 system Python; only signed packages from the hosted image's configured APT sources.
    enter_stage "DISPLAY_DEPS_APT_UPDATE"
    timeout --kill-after=4s 55s /usr/bin/sudo -n /usr/bin/apt-get -o Acquire::Retries=0 -o APT::Update::Error-Mode=any update \
      >"$private/apt-update.log" 2>&1 || exit "$?"
    enter_stage "DISPLAY_DEPS_APT_INSTALL"
    timeout --kill-after=4s 30s /usr/bin/sudo -n /usr/bin/apt-get -o Acquire::Retries=0 -y --no-install-recommends install python3-pil \
      >"$private/apt-install.log" 2>&1 || exit "$?"
    enter_stage "DISPLAY_DEPS_PILLOW"
    pillow_ready >"$private/pillow-after-apt.log" 2>&1 || exit "$?"
fi
enter_stage "CANDIDATE_TREE"
object_source=$(git rev-parse --path-format=absolute --git-path objects 2>"$private/tree.log") || exit "$?"
export GIT_OBJECT_DIRECTORY="$job/objects" GIT_ALTERNATE_OBJECT_DIRECTORIES="$object_source" GIT_INDEX_FILE="$job/index" || exit "$?"
git read-tree "$base" >>"$private/tree.log" 2>&1 || exit "$?"
git apply --cached --check --whitespace=error -- "$here/candidate.patch" >>"$private/tree.log" 2>&1 || exit "$?"
git apply --cached --whitespace=error -- "$here/candidate.patch" >>"$private/tree.log" 2>&1 || exit "$?"
actual_tree=$(git write-tree 2>>"$private/tree.log") || exit "$?"
[[ "$actual_tree" == "$candidate_tree" && ! -s "$private/tree.log" ]] || exit 1
for arm in A B; do
    effective=$base_tree
    if [[ $arm == B ]]; then effective=$candidate_tree; fi
    enter_stage "PROJECT_SCOPE_$arm"
    paths=(assets scripts project.godot main.tscn tools/test_input.gd)
    : >"$private/scope-$arm.log" || exit "$?"
    git ls-tree -l -r "$effective" -- "${paths[@]}" 2>>"$private/scope-$arm.log" | \
      awk '($1!="100644" && $1!="100755") || $2!="blob" || $4 !~ /^[0-9]+$/ {bad=1} {n+=$4} END {exit bad || n<1 || n>134217728}' \
      >>"$private/scope-$arm.log" 2>&1 || exit "$?"
    [[ ! -s "$private/scope-$arm.log" ]] || exit 1
    enter_stage "PROJECT_ARCHIVE_$arm"
    : >"$private/archive-$arm.log" || exit "$?"
    git archive --format=tar "$effective" "${paths[@]}" 2>>"$private/archive-$arm.log" | \
      tar -xf - -C "$job/$arm" >>"$private/archive-$arm.log" 2>&1 || exit "$?"
    [[ ! -s "$private/archive-$arm.log" && ! -e "$job/$arm/.godot" && ! -L "$job/$arm/.godot" ]] || exit 1
    enter_stage "PROJECT_PINS_$arm"
    for f in project.godot main.tscn tools/test_input.gd scripts/{main,yard,world,civic_view,cinema,civic_progress,civic_workshops,fence_finish,yard_raids,watch_view,local_save,night_loot_display,soundstage,coast_score}.gd; do
        blob=$(git rev-parse "$effective:$f") || exit "$?"
        [[ -f "$job/$arm/$f" && ! -L "$job/$arm/$f" && "$(git hash-object "$job/$arm/$f")" == "$blob" ]] || exit 1
    done
    probe="$job/$arm/tools/qa_signs_day_optics.gd"
    [[ ! -e $probe && ! -L $probe ]] || exit 1
    install -m 600 "$here/signs_day_optics.gd" "$probe" || exit "$?"
    printf '%s  %s\n' "$fixture_sha" "$probe" | sha256sum --strict --status -c - || exit "$?"
done
unset GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_INDEX_FILE || exit "$?"
enter_stage "ENGINE"
bin=Godot_v4.8-stable_linux.x86_64
curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --max-time 45 --max-filesize 70000000 \
  "https://github.com/godotengine/godot/releases/download/4.8-stable/$bin.zip" -o "$private/godot.zip" >"$private/engine.log" 2>&1 || exit "$?"
printf '%s  %s\n' df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893 "$private/godot.zip" | sha256sum --strict --status -c - || exit "$?"
unzip -p "$private/godot.zip" "$bin" >"$private/godot" || exit "$?"
printf '%s  %s\n' 282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a "$private/godot" | sha256sum --strict --status -c - || exit "$?"
chmod 700 "$private/godot" || exit "$?"
new_profile() {
    local d seen
    profile=$(mktemp -d "$private/scrapyard-signs-day.XXXXXXXX") || return "$?"
    scopes+=("$profile")
    is_profile "$profile" || return 1
    install -d -m 700 "$profile"/{home,data,cache,config,runtime,tmp} || return "$?"
    for d in "$profile"/{home,data,cache,config,runtime,tmp}; do
        [[ -d "$d" && ! -L "$d" && -O "$d" && "$(realpath -e -- "$d")" == "$d" ]] || return 1
    done
    seen=$(find "$profile" -mindepth 2 -print -quit) || return "$?"
    [[ -z "$seen" ]]
}
engine() (
    local limit=$1 arm=$2 mode=$3
    shift 3
    ulimit -c 0 || exit "$?"
    ulimit -f 65536 || exit "$?"
    is_profile "$profile" || exit 1
    cd "$job/$arm" || exit "$?"
    args=(PATH=/usr/bin:/bin LANG=C.UTF-8 TZ=UTC "HOME=$profile/home" "XDG_DATA_HOME=$profile/data"
          "XDG_CONFIG_HOME=$profile/config" "XDG_CACHE_HOME=$profile/cache" "XDG_RUNTIME_DIR=$profile/runtime"
          "TMPDIR=$profile/tmp" "SCRAPYARD_SIGNS_QA_ROOT=$profile" LIBGL_ALWAYS_SOFTWARE=1)
    if [[ $mode == import ]]; then
        timeout --kill-after=4s "$limit" env -i "${args[@]}" "$private/godot" --headless --audio-driver Dummy --path "$job/$arm" "$@"
    else
        timeout --kill-after=4s "$limit" env -i "${args[@]}" xvfb-run -a -s '-screen 0 1280x1024x24' \
          "$private/godot" --audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3 --path "$job/$arm" "$@"
    fi
)
clean_log() {
    local f=$1 size bad=0
    size=$(wc -c <"$f") || return "$?"
    [[ $size -ge 1 && $size -lt 2097152 ]] || return 1
    grep -Eq '^Godot Engine v4\.8\.stable\.official\.6b1d9928d( |$)' "$f" || return "$?"
    grep -Eiq '(^[[:space:]]*(SCRIPT[[:space:]]+ERROR|ERROR|PARSE[[:space:]]+ERROR)(:|[[:space:]])|^[[:space:]]*(WARNING:[[:space:]]*)?(ObjectDB[[:space:]]+instances[[:space:]]+(were[[:space:]]+)?leaked|Leaked[[:space:]]+instance\b|[0-9]+[[:space:]]+RIDs?[[:space:]]+leaked[[:space:]]+at[[:space:]]+exit\b|RID[[:space:]]+allocations?.*leaked|Segmentation[[:space:]]+fault|SIGNS_OPTICS_INFRA)|resources[[:space:]]+still[[:space:]]+in[[:space:]]+use)' "$f" || bad=$?
    [[ $bad == 1 ]]
}
jq -n --arg base "$base" --arg base_tree "$base_tree" --arg candidate_tree "$candidate_tree" --arg fixture_sha256 "$fixture_sha" \
    --arg transport "$GITHUB_SHA" '$ARGS.named' >"$private/source.json" || exit "$?"
for arm in A B; do
    enter_stage "IMPORT_$arm"
    new_profile || exit "$?"
    engine 60s "$arm" import --editor --import >"$private/import-$arm.log" 2>&1 || exit "$?"
    clean_log "$private/import-$arm.log" || exit "$?"
    [[ -d "$job/$arm/.godot/imported" && ! -L "$job/$arm/.godot" && ! -L "$job/$arm/.godot/imported" ]] || exit 1
done
for orient in H V; do
    for arm in A B; do
        enter_stage "DRAW_${arm}_$orient"
        new_profile || exit "$?"
        raw="$job/raw/$arm-$orient"
        install -d -m 700 "$raw" || exit "$?"
        size=1056x594
        if [[ $orient == V ]]; then size=390x844; fi
        log="$private/draw-$arm-$orient.log"
        phase_log="$log"
        expected_profile="$arm $orient"
        status=0
        engine 55s "$arm" draw --resolution "$size" --fixed-fps 60 \
          --script res://tools/qa_signs_day_optics.gd -- "$arm" "$orient" "$raw" >"$log" 2>&1 || status=$?
        if [[ "$status" != 0 ]]; then
            if [[ "$status" == 1 && "$arm $orient" == "B V" ]] && clean_log "$log"; then
                # Preserve closed filenames/causes only, never raw compiler/native logs.
                failure=$(grep '^SIGNS_QUOTE_REJECT ' "$log") || failure=
                quote_enum='^SIGNS_QUOTE_REJECT B V (rampa|almacen|cruce|darsena)-ficha (QUOTE_INPUT|FRAME_DIVERSITY|MATCHES_WORLD|TITLE_CONTRAST)$'
                if [[ "$failure" =~ $quote_enum ]]; then printf '%s\n' "$failure" >&2; fi
            fi
            exit "$status"
        fi
        clean_log "$log" || exit "$?"
        [[ "$(grep '^SIGNS_DAY_OPTICS_OK' "$log")" == "SIGNS_DAY_OPTICS_OK $arm $orient" ]] || exit 1
        # Positive evidence must include the complete ordered subphase path.
        expected='BACKEND PROFILE SCENE COMPOSITION RAMP WAREHOUSE CROSSING DISPATCH NO_CHARGE'
        if [[ $arm == B ]]; then expected="$expected FUNDED_DISPATCH FUNDED_GATE"; fi
        expected="$expected RECEIPT FREE_WORLD"
        drawn=$(awk -v prefix="SIGNS_DRAW_PHASE $arm $orient " 'index($0,prefix)==1 {printf "%s%s", sep, substr($0,length(prefix)+1); sep=" "}' "$log") || exit "$?"
        [[ "$drawn" == "$expected" ]] || exit 1
        enter_stage "SAVE_${arm}_$orient"
        /usr/bin/python3 -I - "$profile/data" "$arm" >"$private/save-$arm-$orient.log" 2>&1 <<'PY_SAVE' || exit "$?"
from pathlib import Path
import re,sys
data=Path(sys.argv[1])
files=list(data.rglob('*'))
assert all(not f.is_symlink() for f in files)
assert not any(f.name.startswith('scrap-yard-v1.json') for f in files)
slot=[f for f in files if f.name.startswith('qa-signs-day-')]
if sys.argv[2]=='A':
    assert not slot
else:
    primary=[f for f in slot if f.name.endswith('.json')]
    assert len(primary)==1 and 1<=len(slot)<=2
    assert all(f.is_file() and f.stat().st_nlink==1 and 0<f.stat().st_size<=262144 and
               (f==primary[0] or f.name==primary[0].name+'.bak') and
               re.fullmatch(r'qa-signs-day-\d+-\d+\.json(\.bak)?',f.name) for f in slot)
PY_SAVE
    done
    if [[ "$orient" == H ]]; then
        enter_stage "PACK_PREVIEW_H"
        /usr/bin/python3 -I "$here/pack.py" --h-review-only --captures "$job/raw" --source-seal "$private/source.json" \
          --output "$job/receipt/partial-H.zip" >"$private/pack-preview-H.log" 2>&1 || exit "$?"
        [[ -f "$job/receipt/partial-H.zip" && ! -L "$job/receipt/partial-H.zip" ]] || exit 1
        enter_stage "PUBLISH_PREVIEW_H"
        out_channel=${GITHUB_OUTPUT:?}
        [[ "$out_channel" == "$tmp/_runner_file_commands/set_output_"* && -f "$out_channel" && ! -L "$out_channel" &&
            -O "$out_channel" && "$(realpath -e -- "$out_channel")" == "$out_channel" ]] || exit 1
        preview="$tmp/$name-partial-H-review.zip"
        [[ ! -e "$preview" && ! -L "$preview" ]] || exit 1
        install -m 600 "$job/receipt/partial-H.zip" "$preview" || exit "$?"
        printf 'partial_ready=H_REVIEW_ONLY\n' >>"$out_channel" || exit "$?"
    fi
done
enter_stage "CLEAN_PROFILES"
cleanup || exit "$?"
scopes=()
enter_stage "PACK"
/usr/bin/python3 -I "$here/pack.py" --captures "$job/raw" --source-seal "$private/source.json" \
    --output "$job/receipt/verified.zip" >"$private/pack.log" 2>&1 || exit "$?"
[[ -f "$job/receipt/verified.zip" && ! -L "$job/receipt/verified.zip" ]] || exit 1
enter_stage "PUBLISH_RECEIPT"
dest="$tmp/$name-verified.zip"
[[ ! -e "$dest" && ! -L "$dest" ]] || exit 1
install -m 600 "$job/receipt/verified.zip" "$dest" || exit "$?"
sealed=yes
printf 'SIGNS_DAY_VERIFIED %s %s\n' "$base" "$candidate_tree"
