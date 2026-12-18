#!/usr/bin/env bash
# Read-only, one native comparison. All runtime logs and saves are disposable.
set -euo pipefail
umask 077
export GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_COUNT=0
base=a817d65d1fbad0dd2018cbc59f1521abdeecb51d
base_tree=990f5eaabdcb5de5788e5b6155450ce5895f8f87
ref=refs/heads/nyx/qa-spider-mark-102-20261218
slug=AngelCarballlo/scrap-and-cash
[[ "${GITHUB_ACTIONS:-}" == true && "${GITHUB_REPOSITORY:-}" == "$slug" && "${GITHUB_REF:-}" == "$ref" &&
   "${GITHUB_EVENT_NAME:-}" == push && "${GITHUB_RUN_ATTEMPT:-}" == 1 && "${GITHUB_SHA:-}" =~ ^[a-f0-9]{40}$ ]]
python3 -I - "${GITHUB_EVENT_PATH:?}" "$ref" "$GITHUB_SHA" <<'PY'
import json,sys
from pathlib import Path
p=Path(sys.argv[1])
assert p.is_file() and p.stat().st_size<=1_000_000,"Unexpected push event file"
e=json.loads(p.read_bytes())
assert e.get("ref")==sys.argv[2] and e.get("after")==sys.argv[3] and e.get("before")=="0"*40
assert e.get("created") is True and e.get("forced") is False and e.get("deleted") is False
PY
if [[ "$#" == 1 && "$1" == --check-trigger ]]; then
    printf '%s\n' 'Transport guard proof only; no rendering.'
    exit 0
fi
[[ "$#" == 0 ]]
source="$(realpath -e "${GITHUB_WORKSPACE:?}")"
temp="$(realpath -e "${RUNNER_TEMP:?}")"
[[ "$temp/" != "$source/"* && "$source/" != "$temp/"* ]]
here="$source/qa/spider-mark-102-20261218"
job="$temp/spider-mark-102-20261218"
mkdir -m 700 "$job" "$job/raw"
stage=checkout
report() {
    local rc=$?
    printf 'spider QA stage=%s exit=%s\n' "$stage" "$rc"
}
trap report EXIT
[[ "$(git -C "$source" rev-list -n1 --parents HEAD)" == "$GITHUB_SHA $base" ]]
[[ "$(git -C "$source" rev-parse "$base^{tree}")" == "$base_tree" ]]
git -C "$source" diff --quiet --
git -C "$source" diff --cached --quiet --
expected=(
  .github/workflows/qa-scrapyard-spider-mark-102-20261218.yml
  qa/spider-mark-102-20261218/README.md
  qa/spider-mark-102-20261218/capture.gd
  qa/spider-mark-102-20261218/kit.sha256
  qa/spider-mark-102-20261218/run-once.sh
  qa/spider-mark-102-20261218/seal.py
  qa/spider-mark-102-20261218/v1-control.patch
  qa/spider-mark-102-20261218/v2-marker.patch
)
cmp <(printf 'A\t%s\n' "${expected[@]}" | LC_ALL=C sort) <(git -C "$source" diff --name-status --no-renames "$base" HEAD -- | LC_ALL=C sort)
(
    cd "$here"
    printf '%s  kit.sha256\n' "${QA_MANIFEST_SHA256:?}" | sha256sum --status --strict -c -
    sha256sum --status --strict -c kit.sha256
)
[[ "$(uname -m)" == x86_64 ]]
df -Pk "$job" | awk 'NR==2 { if ($4 < 819200) exit 1 }'
scratch="$(mktemp -d "$job/work.XXXXXXXX")"
stage=runner-dependencies
# Provision only these signed Ubuntu runner dependencies, if absent.
if ! command -v xvfb-run >/dev/null || ! command -v xauth >/dev/null || ! dpkg-query -W -f='${db:Status-Abbrev}\n' libgl1-mesa-dri | grep -q '^ii '; then
    timeout --kill-after=5s 60s sudo apt-get -o Acquire::Retries=0 -qq update >"$job/dependencies.log" 2>&1
    timeout --kill-after=5s 60s sudo apt-get -o Acquire::Retries=0 -qy --no-install-recommends install xvfb xauth libgl1-mesa-dri >>"$job/dependencies.log" 2>&1
fi
stage=engine
engine=Godot_v4.8-stable_linux.x86_64
bin_hash=df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --max-time 60 --max-filesize 70000000 \
    "https://github.com/godotengine/godot/releases/download/4.8-stable/$engine.zip" -o "$scratch/godot.zip" >"$job/engine.log" 2>&1
printf '%s  %s\n' "$bin_hash" "$scratch/godot.zip" | sha256sum --strict -c - >>"$job/engine.log" 2>&1
unzip -p "$scratch/godot.zip" "$engine" >"$scratch/godot"
chmod 0700 "$scratch/godot"
[[ "$("$scratch/godot" --version)" == 4.8.stable.official.6b1d9928d ]]

inventory() {
 python3 -I - "$source" "$1" "$base" "$2" <<'PY'
import hashlib,stat,subprocess,sys
from pathlib import Path
source,root,base,arm=sys.argv[1:]
known={}
for row in subprocess.check_output(["git","-C",source,"ls-tree","-rz","--full-tree",base]).split(b"\0"):
    if not row:
        continue
    info,p=row.split(b"\t",1)
    mode,kind,sha=info.split()
    assert mode in (b"100644",b"100755") and kind==b"blob"
    known[p.decode()]=sha.decode()
assert len(known)==686, "Unexpected number of base paths"
if arm=="A":
    known.update({"scripts/yard_raids.gd":"d2d0da3aa4fe5dcc59abc28119864aea9b954267","tests/spider_wall_jam.gd":"0d98aeb1f8ae68011e8e60fdbdbf462f5b929712"})
elif arm=="B":
    known.update({"scripts/yard_raids.gd":"3eb47dc4d9116f83e47202769caa0c20460a212d","scripts/watch_view.gd":"e0f0360548d4bb2b25b912d98112c8fb180a971b","tests/spider_wall_jam.gd":"8533d72e05f4bee345e008dee74c859b692da270","tests/spider_jam_view.gd":"51fd4ffbc27c6ab0283c243740bc6a7df4b72bbf"})
else:
    raise ValueError("Invalid arm")
for p,sha in known.items():
    path=Path(root)/p
    assert stat.S_ISREG(path.lstat().st_mode) and Path(p).parts[0]!=".." and not Path(p).is_absolute()
    b=path.read_bytes()
    assert hashlib.sha1(f"blob {len(b)}\0".encode()+b).hexdigest()==sha,"Project bytes changed"
PY
}

for arm in A B; do
    stage="source-$arm"
    project="$scratch/$arm"
    mkdir "$project"
    git -C "$source" archive --format=tar "$base" | tar -xf - -C "$project"
    p=v1-control.patch
    [[ "$arm" != B ]] || p=v2-marker.patch
    patch -d "$project" --batch --forward -p1 --fuzz=0 <"$here/$p" >"$job/patch-$arm.log" 2>&1
    inventory "$project" "$arm" >"$job/inventory-$arm.log" 2>&1
    cp "$here/capture.gd" "$project/tools/qa_spider_mark.gd"
    private="$scratch/private-$arm"
    mkdir -p "$private"/{home,data,cache,config,runtime,tmp}
    stage="import-$arm"
    (
        ulimit -c 0
        ulimit -f 32768
        timeout --kill-after=5s 95s env -i PATH=/usr/bin:/bin LANG=C.UTF-8 HOME="$private/home" XDG_DATA_HOME="$private/data" \
          XDG_CONFIG_HOME="$private/config" XDG_CACHE_HOME="$private/cache" XDG_RUNTIME_DIR="$private/runtime" TMPDIR="$private/tmp" \
          "$scratch/godot" --headless --audio-driver Dummy --path "$project" --editor --import
    ) >"$job/import-$arm.log" 2>&1
    if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$job/import-$arm.log"; then exit 1; fi
    for layout in compact wide; do
        size=1056x594
        [[ "$layout" != compact ]] || size=320x568
        for motion in reduced normal; do
            group="$arm-$layout-$motion"
            stage="render-$group"
            mkdir "$job/raw/$group"
            session="$private/$group"
            mkdir -p "$session"/{home,data,config,cache,runtime,tmp}
            (
                ulimit -c 0
                ulimit -f 16384
                timeout --kill-after=5s 55s env -i PATH=/usr/bin:/bin LANG=C.UTF-8 HOME="$session/home" XDG_DATA_HOME="$session/data" \
                  XDG_CONFIG_HOME="$session/config" XDG_CACHE_HOME="$session/cache" XDG_RUNTIME_DIR="$session/runtime" TMPDIR="$session/tmp" \
                  LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 \
                  xvfb-run --auto-servernum --server-args='-screen 0 1280x1024x24 -nolisten tcp' \
                  "$scratch/godot" --path "$project" --audio-driver Dummy --display-driver x11 --rendering-method gl_compatibility \
                  --resolution "$size" --fixed-fps 60 --script res://tools/qa_spider_mark.gd -- "$arm" "$layout" "$motion" "$job/raw/$group"
            ) >"$job/render-$group.log" 2>&1
            if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$job/render-$group.log"; then exit 1; fi
            grep -Fxq "SPIDER_NATIVE_OK $arm $layout $motion native-post-draw" "$job/render-$group.log"
        done
    done
    inventory "$project" "$arm" >"$job/inventory-$arm-final.log" 2>&1
done
stage=seal
python3 -I "$here/seal.py" "$job"
stage=awaits-independent-visual-judgment
