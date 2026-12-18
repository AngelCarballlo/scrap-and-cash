#!/usr/bin/env bash
# Read-only one-shot transport; never creates branches or updates the game.
set -Eeuo pipefail
umask 077
stage=GUARD
exec 3>&1
trap 'rc=$?; if (( rc != 0 )); then printf "HUD_QA_E_%s\n" "$stage" >&3; fi' EXIT
# Do not transmit raw failures, sources, runtime logs, environments or saves.
exec >/dev/null 2>&1
base=4e50ff1d20296b95ce6ff569f8c834dc882c0b1b
base_tree=7cf6e562fcb86060e6924749c3dc8717e4f4fea5
candidate_tree=78b45e5b83f4e8b5b38f341e9b65c39f2a648b07
name=hud-native-108-20261218
slug=AngelCarballlo/scrap-and-cash
ref=refs/heads/nyx/qa-hud-native-108-20261218
remote=https://github.com/AngelCarballlo/scrap-and-cash.git
[[ "${GITHUB_ACTIONS:-}" == true && "${GITHUB_REPOSITORY:-}" == "$slug" &&
   "${GITHUB_REF:-}" == "$ref" && "${GITHUB_EVENT_NAME:-}" == push &&
   "${GITHUB_RUN_ATTEMPT:-}" == 1 && "${GITHUB_SHA:-}" =~ ^[a-f0-9]{40}$ ]]
python3 -I - "${GITHUB_EVENT_PATH:?}" "$ref" "$GITHUB_SHA" <<'PY'
import json, stat, sys
from pathlib import Path
p=Path(sys.argv[1])
m=p.lstat()
if not stat.S_ISREG(m.st_mode) or not 1<=m.st_size<=1_000_000:
    sys.exit(1)
def strict(pairs):
    result={}
    for k,v in pairs:
        if k in result:
            raise ValueError("duplicate event field")
        result[k]=v
    return result
e=json.loads(p.read_bytes(),object_pairs_hook=strict)

if not (type(e) is dict and e.get("ref")==sys.argv[2] and e.get("after")==sys.argv[3] and sys.argv[3]!="0"*40 and
        e.get("before")=="0"*40 and e.get("created") is True and e.get("forced") is False and e.get("deleted") is False):
    sys.exit(1)
PY
if [[ "$#" == 1 && "$1" == --check-trigger ]]; then
    printf '%s\n' HUD_QA_GUARD_OK >&3
    exit 0
fi
[[ "$#" == 0 ]]
stage=CHECKOUT
source="$(realpath -e "${GITHUB_WORKSPACE:?}")"
temp="$(realpath -e "${RUNNER_TEMP:?}")"
[[ "$temp/" != "$source/"* && "$source/" != "$temp/"* ]]
[[ "$(uname -m)" == x86_64 ]]
here="$source/qa/$name"
job="$temp/$name"
mkdir -m 700 "$job" "$job/raw"
scratch="$(mktemp -d "$job/work.XXXXXXXX")"
mkdir -m 700 "$scratch/isolated-home"
export GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_COUNT=0
[[ "$(git -C "$source" rev-list -n1 --parents HEAD)" == "$GITHUB_SHA $base" ]]
[[ "$(git -C "$source" rev-parse "$base^{tree}")" == "$base_tree" ]]
valid_checkout_origin() {
    local actual
    actual="$(git -C "$source" remote get-url origin)" || return 1
    [[ "$actual" == "https://github.com/$slug" || "$actual" == "$remote" ]]
}
valid_checkout_origin
! git -C "$source" config --local --get-regexp '(^credential\.|^http\..*extraheader|^core\.sshCommand|^include\.|^includeIf\.)'
git -C "$source" diff --quiet --
git -C "$source" diff --cached --quiet --
expected=(
  ".github/workflows/qa-scrapyard-$name.yml"
  "qa/$name/ANCHOR.json"
  "qa/$name/README.md"
  "qa/$name/capture.gd"
  "qa/$name/candidate.patch"
  "qa/$name/kit.sha256"
  "qa/$name/run-once.sh"
  "qa/$name/seal.py"
)
cmp <(printf 'A\t%s\n' "${expected[@]}" | LC_ALL=C sort) <(git -C "$source" diff --name-status --no-renames "$base" HEAD -- | LC_ALL=C sort)
(
    cd "$here"
    printf '%s  kit.sha256\n' "${QA_MANIFEST_SHA256:?}" | sha256sum --status --strict -c -
    sha256sum --status --strict -c kit.sha256
)
test_anchor() {
    local line
    line="$(cd "$scratch"; timeout --kill-after=3s 18s env -i PATH=/usr/bin:/bin LANG=C.UTF-8 HOME="$scratch/isolated-home"         GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_COUNT=0 GIT_TERMINAL_PROMPT=0         git -c credential.helper= ls-remote --exit-code "$remote" refs/heads/test)"
    [[ "$line" == "$(printf '%s\trefs/heads/test' "$base")" ]]
}
stage=STALE_BEFORE
test_anchor
stage=CANDIDATE
mkdir -m 700 "$scratch/objects"
alternates="$(git -C "$source" rev-parse --path-format=absolute --git-common-dir)/objects"
export GIT_OBJECT_DIRECTORY="$scratch/objects" GIT_ALTERNATE_OBJECT_DIRECTORIES="$alternates" GIT_INDEX_FILE="$scratch/candidate.index"
git -C "$source" read-tree "$base"
git -C "$source" apply --cached --check --whitespace=nowarn "$here/candidate.patch"
git -C "$source" apply --cached --whitespace=nowarn "$here/candidate.patch"
[[ "$(git -C "$source" write-tree)" == "$candidate_tree" ]]
products=(scripts/main.gd scripts/night_armory.gd scripts/yard_raids.gd tests/armory_readability.gd)
cmp <(printf '%s\n' "${products[@]}" | LC_ALL=C sort) <(git -C "$source" diff --name-only --no-renames "$base_tree" "$candidate_tree" -- | LC_ALL=C sort)
stage=DEPENDENCIES
if ! command -v xvfb-run >/dev/null || ! command -v Xvfb >/dev/null || ! command -v xauth >/dev/null || ! dpkg-query -W -f='${db:Status-Abbrev}\n' libgl1-mesa-dri | grep -q '^ii '; then
    # The stock Ubuntu fallback is confined to the official signed snapshot, not any third-party source.
    cat > "$scratch/ubuntu.sources" <<'SOURCES'
Types: deb
URIs: https://archive.ubuntu.com/ubuntu
Suites: noble noble-updates noble-security
Components: main universe
Architectures: amd64
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
Snapshot: 20261216T000000Z
SOURCES
    opts=(-o "Dir::Etc::sourcelist=$scratch/ubuntu.sources" -o 'Dir::Etc::sourceparts=-' -o 'Acquire::Retries=0')
    timeout --kill-after=5s 65s sudo -n apt-get "${opts[@]}" -qq update >"$job/dependencies.log" 2>&1
    timeout --kill-after=5s 65s sudo -n apt-get "${opts[@]}" -qqy --no-install-recommends install xvfb xauth libgl1-mesa-dri >>"$job/dependencies.log" 2>&1
fi
command -v xvfb-run >/dev/null
command -v Xvfb >/dev/null
command -v xauth >/dev/null
df -Pk "$job" | awk 'NR==2 { if ($4 < 819200) exit 1 }'
stage=ENGINE
engine=Godot_v4.8-stable_linux.x86_64
archive_sha=df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
bin_sha=282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a
timeout --kill-after=3s 50s env -i PATH=/usr/bin:/bin LANG=C.UTF-8 HOME="$scratch/isolated-home" curl -q --fail --silent --show-error --location     --proto '=https' --proto-redir '=https' --max-time 45 --max-filesize 70000000     "https://github.com/godotengine/godot/releases/download/4.8-stable/$engine.zip" -o "$scratch/godot.zip"
printf '%s  %s\n' "$archive_sha" "$scratch/godot.zip" | sha256sum --status --strict -c -
unzip -p "$scratch/godot.zip" "$engine" >"$scratch/godot"
printf '%s  %s\n' "$bin_sha" "$scratch/godot" | sha256sum --status --strict -c -
chmod 0700 "$scratch/godot"
[[ "$(env -i PATH=/usr/bin:/bin LANG=C.UTF-8 HOME="$scratch/isolated-home" "$scratch/godot" --version)" == 4.8.stable.official.6b1d9928d ]]
# Stock hosted Ubuntu VM. Root only creates the empty network namespace;
# renderer runs as original uid/gid, no-new-privs and no inherited environment.
isolate=(sudo -n /usr/bin/unshare --net -- /usr/bin/setpriv --reuid "$(id -u)" --regid "$(id -g)" --clear-groups --no-new-privs)
stage=ISOLATION
"${isolate[@]}" env -i PATH=/usr/bin:/bin LANG=C.UTF-8 HOME="$scratch/isolated-home" /usr/bin/true
for arm in A B; do
    stage=ARCHIVE
    project="$scratch/$arm"; mkdir -m 700 "$project"
    tree="$base_tree"; [[ "$arm" != B ]] || tree="$candidate_tree"
    git -C "$source" archive --format=tar "$tree" | tar -xf - -C "$project"
    install -m 600 "$here/capture.gd" "$project/tools/hud_native_v3_qa.gd"
    session="$scratch/private-$arm-import"
    mkdir -p -m 700 "$session"/{home,data,cache,config,runtime,tmp}
    stage=IMPORT
    (
        ulimit -c 0
        ulimit -f 65536
        cd "$project"
        timeout --kill-after=5s 85s "${isolate[@]}" env -i PATH=/usr/bin:/bin LANG=C.UTF-8 HOME="$session/home"           XDG_DATA_HOME="$session/data" XDG_CONFIG_HOME="$session/config" XDG_CACHE_HOME="$session/cache" XDG_RUNTIME_DIR="$session/runtime" TMPDIR="$session/tmp"           "$scratch/godot" --headless --audio-driver Dummy --path "$project" --editor --import
    ) >"$job/import-$arm.log" 2>&1
    if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$job/import-$arm.log"; then exit 1; fi
    for layout in portrait inset wide; do
        case "$layout" in portrait) dims=320x568;; inset) dims=568x320;; wide) dims=1056x594;; esac
        group="$arm-$layout"
        case "$group" in
            A-portrait) stage=RENDER_A_PORTRAIT;; A-inset) stage=RENDER_A_INSET;; A-wide) stage=RENDER_A_WIDE;;
            B-portrait) stage=RENDER_B_PORTRAIT;; B-inset) stage=RENDER_B_INSET;; B-wide) stage=RENDER_B_WIDE;;
        esac
        mkdir -m 700 "$job/raw/$group"
        session="$scratch/private-$group"
        mkdir -p -m 700 "$session"/{home,data,cache,config,runtime,tmp}
        (
            ulimit -c 0
            ulimit -f 2048
            cd "$project"
            timeout --kill-after=5s 45s "${isolate[@]}" env -i PATH=/usr/bin:/bin LANG=C.UTF-8 HOME="$session/home"               XDG_DATA_HOME="$session/data" XDG_CONFIG_HOME="$session/config" XDG_CACHE_HOME="$session/cache" XDG_RUNTIME_DIR="$session/runtime" TMPDIR="$session/tmp"               LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 /usr/bin/xvfb-run --auto-servernum --server-args='-screen 0 1280x1024x24 -nolisten tcp'               "$scratch/godot" --path "$project" --audio-driver Dummy --display-driver x11 --rendering-method gl_compatibility               --resolution "$dims" --fixed-fps 60 --script res://tools/hud_native_v3_qa.gd -- "$job/raw/$group" "$arm" "$layout"
        ) >"$job/$group.log" 2>&1
        if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$job/$group.log"; then exit 1; fi
    done
done
stage=STALE_AFTER
test_anchor
stage=SEAL
python3 -I "$here/seal.py" "$job/raw" "$job/validated"
stage=STALE_ACCEPTANCE
test_anchor
printf '%s\n' HUD_QA_READY_FOR_VISUAL_JURY >&3

