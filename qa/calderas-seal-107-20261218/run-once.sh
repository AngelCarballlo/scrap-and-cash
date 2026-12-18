#!/usr/bin/env bash
# Host wrapper. The engine is never run with host filesystem, HOME, tokens or network.
set -euo pipefail
# All failure details remain local; only the fixed stage enum reaches CI logs.
exec 3>&2 2>/dev/null
umask 077
export PATH=/usr/bin:/bin LANG=C.UTF-8 LC_ALL=C
export GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_COUNT=0
export GIT_LFS_SKIP_SMUDGE=1
unset BASH_ENV ENV CDPATH GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES
base=54ad1a72c18d08035503b83a520311cbbc8084ad
at=dfc451c4deb82b1cd57e346ced9063ba157e9afc
bt=d620364249371016b386c9ea6996cc82ee6a838d
probe=a005ec9cca075d2038e8ae99fd0160b7b566affae6cc4c59c7e5ba9065de8eac
slug=AngelCarballlo/scrap-and-cash
name=calderas-seal-107-20261218
ref="refs/heads/nyx/qa-$name"
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
stage=TRIGGER
work=
finish() {
    local rc=$?
    if [[ -n "$work" ]]; then
        rm -rf -- "$work" >/dev/null 2>&1 || true
    fi
    if [[ "$rc" == 0 ]]; then
        printf '%s\n' CALDERAS_QA_TRANSPORT_OK
    else
        printf 'CALDERAS_QA_TRANSPORT_REJECTED_%s\n' "$stage" >&3
    fi
}
trap finish EXIT
[[ "${GITHUB_ACTIONS:-}" == true && "${GITHUB_REPOSITORY:-}" == "$slug" && "${GITHUB_REF:-}" == "$ref" &&
   "${GITHUB_EVENT_NAME:-}" == push && "${GITHUB_RUN_ATTEMPT:-}" == 1 && "${GITHUB_SHA:-}" =~ ^[a-f0-9]{40}$ ]]
python3 -I "$here/transport.py" trigger "${GITHUB_EVENT_PATH:?}" "$slug" "$ref" "$GITHUB_SHA" >/dev/null 2>&1
if [[ "$#" == 1 && "$1" == --check-trigger ]]; then exit 0; fi
[[ "$#" == 0 ]]
stage=CHECKOUT
source=$(realpath -e -- "${GITHUB_WORKSPACE:?}")
temp=$(realpath -e -- "${RUNNER_TEMP:?}")
[[ "$here" == "$source/qa/$name" && "$temp/" != "$source/"* && "$source/" != "$temp/"* ]]
[[ "$(uname -m)" == x86_64 ]]
[[ "$(git -C "$source" rev-list -n1 --parents HEAD 2>/dev/null)" == "$GITHUB_SHA $base" &&
   "$(git -C "$source" rev-parse "$base^{tree}" 2>/dev/null)" == "$at" ]]
git -C "$source" diff --quiet --exit-code 2>/dev/null
git -C "$source" diff --cached --quiet --exit-code 2>/dev/null
if git -C "$source" config --local --name-only --get-regexp '^http\..*\.extraheader$|^credential\.' >/dev/null 2>&1; then exit 1; fi
expected=(".github/workflows/qa-scrapyard-$name.yml")
for file in README.md anchor.json candidate.patch capture.gd kit.sha256 manifest.json run-once.sh seal.py transport.py; do
    expected+=("qa/$name/$file")
done
cmp -s <(printf 'A\t%s\n' "${expected[@]}" | LC_ALL=C sort) \
       <(git -C "$source" diff --name-status --no-renames "$base" HEAD -- 2>/dev/null | LC_ALL=C sort)
(
    cd -- "$here"
    printf '%s  kit.sha256\n' "${QA_MANIFEST_SHA256:?}" | sha256sum --status --strict -c -
    sha256sum --status --strict -c kit.sha256
)
job="$temp/$name"
mkdir -m 700 -- "$job"
work=$(mktemp -d -- "$job/private.XXXXXXXX")
mkdir -m 700 -- "$work"/{raw,homes}
df -Pk "$work" | awk 'NR==2 { if ($4 < 4194304) exit 1 }'
stale() {
    local line
    line=$(timeout --kill-after=3s 18s env -i PATH=/usr/bin:/bin LANG=C.UTF-8 \
        HOME="$work/homes" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_TERMINAL_PROMPT=0 \
        git ls-remote --exit-code "https://github.com/$slug.git" refs/heads/test 2>/dev/null)
    [[ "$line" == "$(printf '%s\trefs/heads/test' "$base")" ]]
}
stage=STALE_START
stale
stage=PRODUCT_INDEX
(
    export GIT_INDEX_FILE="$work/candidate.index"
    git -C "$source" read-tree "$base"
    git -C "$source" apply --cached --check --whitespace=error "$here/candidate.patch"
    git -C "$source" apply --cached --whitespace=error "$here/candidate.patch"
    [[ "$(git -C "$source" write-tree)" == "$bt" ]]
    cmp -s <(printf 'M\t%s\n' scripts/siding.gd scripts/siding_boiler.gd scripts/steam_bank.gd tests/island_workshops.gd tests/steam_layout.gd) \
        <(git -C "$source" diff-tree --no-commit-id -r --name-status "$at" "$bt")
) >"$work/index.log" 2>&1
stage=SOURCE_INDEX
python3 -I "$here/transport.py" extract "$source" "$at" "$work/A" >"$work/source-A.log" 2>&1
python3 -I "$here/transport.py" extract "$source" "$bt" "$work/B" >"$work/source-B.log" 2>&1
stage=DEPENDENCIES
if ! command -v xvfb-run >/dev/null || ! command -v xauth >/dev/null || ! command -v bwrap >/dev/null || \
   ! dpkg-query -W -f='${db:Status-Abbrev}\n' libgl1-mesa-dri | grep -q '^ii '; then
    timeout --kill-after=5s 45s sudo -n apt-get -o Acquire::Retries=0 -qq update >"$work/deps.log" 2>&1
    timeout --kill-after=5s 70s sudo -n apt-get -o Acquire::Retries=0 -qy --no-install-recommends \
        install xvfb xauth bubblewrap libgl1-mesa-dri >>"$work/deps.log" 2>&1
fi
stage=ENGINE_DIGEST
engine=Godot_v4.8-stable_linux.x86_64
zipsha=df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
exesha=282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a
env -i HOME="$work/homes" PATH=/usr/bin:/bin LANG=C.UTF-8 curl -q --fail --silent --show-error \
    --location --proto '=https' --proto-redir '=https' --max-redirs 3 --max-time 50 --max-filesize 66987858 \
    "https://github.com/godotengine/godot/releases/download/4.8-stable/$engine.zip" -o "$work/engine.zip" \
    >"$work/engine.log" 2>&1
[[ "$(stat -c '%s' "$work/engine.zip")" == 66987858 ]]
printf '%s  %s\n' "$zipsha" "$work/engine.zip" | sha256sum --status --strict -c -
unzip -p "$work/engine.zip" "$engine" >"$work/godot" 2>>"$work/engine.log"
printf '%s  %s\n' "$exesha" "$work/godot" | sha256sum --status --strict -c -
chmod 0500 -- "$work/godot"
stage=SANDBOX
common=(--unshare-user --disable-userns --unshare-net --unshare-pid --unshare-ipc --unshare-uts
        --hostname calderas-qa --new-session --die-with-parent --clearenv
        --ro-bind /usr /usr --symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/lib64 /lib64
        --ro-bind-try /etc/ld.so.cache /etc/ld.so.cache --ro-bind-try /etc/fonts /etc/fonts
        --dev /dev --proc /proc --tmpfs /tmp
        --setenv PATH /usr/bin:/bin --setenv LANG C.UTF-8 --setenv HOME /tmp/home
        --setenv XDG_DATA_HOME /tmp/data --setenv XDG_CACHE_HOME /tmp/cache --setenv XDG_CONFIG_HOME /tmp/config
        --setenv XDG_RUNTIME_DIR /tmp/runtime --setenv TMPDIR /tmp
        --setenv LIBGL_ALWAYS_SOFTWARE 1 --setenv GALLIUM_DRIVER llvmpipe --setenv LP_NUM_THREADS 2
        --ro-bind "$work/godot" /godot)
# Unprivileged Bubblewrap is mandatory. A blocked user namespace yields SANDBOX;
# there is deliberately no sudo renderer or unrestricted fallback.
host_net=$(readlink /proc/self/ns/net)
timeout --kill-after=4s 15s env -i PATH=/usr/bin:/bin bwrap "${common[@]}" 3>&- -- /bin/sh -eu -c '
    test "$(readlink /proc/self/ns/net)" != "$1"
    test ! -e /home/runner
    test -z "${GITHUB_TOKEN:-}${ACTIONS_RUNTIME_TOKEN:-}${SSH_AUTH_SOCK:-}${DISPLAY:-}${DBUS_SESSION_BUS_ADDRESS:-}"
    test "$(/godot --version)" = 4.8.stable.official.6b1d9928d
' preflight "$host_net" >"$work/sandbox.log" 2>&1
stage=STALE_BEFORE_ENGINE
stale
for arm in A B; do
    tree=$at
    [[ "$arm" != B ]] || tree=$bt
    stage=IMPORT_$arm
    # Godot creates .uid/.import sidecars. Only this disposable project may
    # be written during import, inside the no-network mount namespace.
    (
        ulimit -c 0
        ulimit -f 65536
        timeout --kill-after=5s 130s env -i PATH=/usr/bin:/bin bwrap "${common[@]}" 3>&- \
            --bind "$work/$arm" /game --chdir /game -- /bin/sh -eu -c '
              mkdir -m 700 "$HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME" "$XDG_RUNTIME_DIR"
              exec /godot --headless --audio-driver Dummy --path /game --editor --import
            '
    ) >"$work/import-$arm.log" 2>&1
    if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$work/import-$arm.log"; then exit 1; fi
    stage=IMPORT_CACHE_$arm
    python3 -I "$here/transport.py" audit-cache "$source" "$tree" "$work/$arm" >"$work/cache-$arm.log" 2>&1
    for layout in compact wide; do
        size=1056x594
        [[ "$layout" != compact ]] || size=320x568
        stage="RENDER_${arm}_${layout^^}"
        result="$work/raw/$arm-$layout"
        mkdir -m 700 -- "$result"
        (
            ulimit -c 0
            ulimit -f 4096
            timeout --kill-after=5s 70s env -i PATH=/usr/bin:/bin bwrap "${common[@]}" 3>&- \
                 --ro-bind "$work/$arm" /game --ro-bind "$here/capture.gd" /capture.gd --bind "$result" /out \
                 --chdir /game -- /bin/sh -eu -c '
                   mkdir -m 700 "$HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME" "$XDG_RUNTIME_DIR"
                   exec xvfb-run --auto-servernum --server-args="-screen 0 1280x1024x24 -nolisten tcp" \
                         /godot --path /game --audio-driver Dummy --display-driver x11 --rendering-method gl_compatibility \
                         --resolution "$1" --fixed-fps 60 --script /capture.gd -- /out "$2" "$3" native-post-draw "$4" "$5" "$6" "$7"
                 ' run "$size" "$layout" "$arm" "$base" "$at" "$bt" "$probe"
        ) >"$work/render-$arm-$layout.log" 2>&1
        if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$work/render-$arm-$layout.log"; then exit 1; fi
        grep -Fxq "CALDERAS_QA_OK $arm $layout native-post-draw" "$work/render-$arm-$layout.log"
    done
done
stage=SEAL
python3 -I "$here/seal.py" "$work/raw" native-post-draw "$here/anchor.json" "$work/sealed" >"$work/seal.log" 2>&1
stage=STALE_ACCEPTANCE
stale
stage=PACKAGE
mv -- "$work/sealed" "$job/validated"
