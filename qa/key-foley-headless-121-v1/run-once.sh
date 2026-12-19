#!/usr/bin/env bash
# Exact Test #121, then 11 verified product blobs in a private index.
# Exactly one clean import and one native fixture; never publishes raw logs.
set -euo pipefail
umask 077
export LC_ALL=C GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
stage=EVENT
done_gate=no
trap 'rc=$?; if [[ $rc != 0 || $done_gate != yes ]]; then printf "KEY_FOLEY_REJECT %s exit=%d\n" "$stage" "$rc" >&2; fi' EXIT
base=b21ef7e6e2e350c31e1d3b95079d59981a407981
base_tree=3e08c75cc77c26ca7f88b8760c97f9e933acdcb3
name=key-foley-headless-121-v1
branch=nyx/qa-key-foley-headless-121-v1
repo=AngelCarballlo/scrap-and-cash
workflow=.github/workflows/qa-key-foley-headless-121-v1.yml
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
[[ "$(git rev-parse "$base:.github/workflows/passive-magnet-check.yml")" == 7298ac18b11c129f54701a42e26ed4dbd8277cb4 ]]
(
    cd "$here"
    printf '%s  kit.sha256\n' "${KEY_FOLEY_KIT_SHA256:?}" | sha256sum --strict --status -c -
    sha256sum --strict --status -c kit.sha256
)
stage=STORAGE
[[ "$(uname -m)" == x86_64 ]]
tmp=$(realpath -e "${RUNNER_TEMP:?}")
source=$(pwd -P)
[[ "$tmp/" != "$source/"* && "$source/" != "$tmp/"* ]]
df -Pk "$tmp" | awk 'NR==2 { if ($4 < 1048576) exit 1 }'
job=$(mktemp -d "$tmp/$name.XXXXXXXX")
install -d -m 700 "$job"/{project,objects,private,private/import,private/test}
install -d -m 700 "$job"/{private/import,private/test}/{home,data,cache,config,state,runtime,tmp}
install_inputs=()
transport_files=("$workflow" "$here/payload.tsv" "$here/kit.sha256" "$here/run-once.sh" "$here/receipt.py")
printf 'A\t%s\n' "${transport_files[@]}" >"$job/private/transport.expected"
: >"$job/private/candidate.expected"
stage=BLOBS
while IFS=$'\t' read -r status old blob sig size path extra; do
    [[ -z "$extra" && "$status" =~ ^[MA]$ && "$blob" =~ ^[0-9a-f]{40}$ && "$sig" =~ ^[0-9a-f]{64}$ &&
       "$size" =~ ^[0-9]+$ && "$size" -gt 0 && "$size" -le 262144 && "$path" != *..* &&
       "$path" =~ ^(scripts|tools|tests|assets/foley|assets/foley/yard)/[a-z0-9_.]+$ ]]
    file="$here/payload/$path"
    [[ -f "$file" && ! -L "$file" && "$(stat -c %s -- "$file")" == "$size" &&
       "$(git hash-object "$file")" == "$blob" && "$(git rev-parse "HEAD:$file")" == "$blob" ]]
    printf '%s  %s\n' "$sig" "$file" | sha256sum --strict --status -c -
    if [[ "$status" == M ]]; then
        [[ "$old" =~ ^[0-9a-f]{40}$ && "$(git rev-parse "$base:$path")" == "$old" && "$old" != "$blob" ]]
    else
        [[ "$old" == - ]] && ! git cat-file -e "$base:$path" 2>/dev/null || exit 1
    fi
    printf 'A\t%s\n' "$file" >>"$job/private/transport.expected"
    printf '%s\t%s\n' "$status" "$path" >>"$job/private/candidate.expected"
    transport_files+=("$file")
    install_inputs+=("100644,$blob,$path")
done <"$here/payload.tsv"
[[ ${#install_inputs[@]} == 11 && "$(grep -c '\.wav$' "$job/private/candidate.expected")" == 5 ]]
cut -f2 "$job/private/candidate.expected" | sort -u >"$job/private/candidate.paths"
[[ "$(wc -l <"$job/private/candidate.paths")" == 11 ]]
for file in "${transport_files[@]}"; do
    [[ -f "$file" && ! -L "$file" && "$(git ls-tree HEAD -- "$file" | cut -d' ' -f1,2)" == '100644 blob' ]]
done
git diff --name-status --no-renames "$base" HEAD >"$job/private/transport.actual"
sort "$job/private/transport.actual" >"$job/private/transport.sorted"
sort "$job/private/transport.expected" >"$job/private/transport.expected.sorted"
cmp -s "$job/private/transport.sorted" "$job/private/transport.expected.sorted"
stage=CANDIDATE_TREE
object_source=$(git rev-parse --path-format=absolute --git-path objects 2>"$job/private/tree.log") || exit "$?"
export GIT_OBJECT_DIRECTORY="$job/objects" GIT_ALTERNATE_OBJECT_DIRECTORIES="$object_source" GIT_INDEX_FILE="$job/index" || exit "$?"
git read-tree "$base" >>"$job/private/tree.log" 2>&1 || exit "$?"
for spec in "${install_inputs[@]}"; do
    git update-index --add --cacheinfo "$spec" >>"$job/private/tree.log" 2>&1 || exit "$?"
done
candidate_tree=$(git write-tree 2>>"$job/private/tree.log") || exit "$?"
[[ "$candidate_tree" =~ ^[a-f0-9]{40}$ && ! -s "$job/private/tree.log" ]]
git diff --cached --name-status --no-renames "$base" >"$job/private/candidate.actual" || exit "$?"
sort "$job/private/candidate.actual" >"$job/private/candidate.actual.sorted"
sort "$job/private/candidate.expected" >"$job/private/candidate.expected.sorted"
cmp -s "$job/private/candidate.actual.sorted" "$job/private/candidate.expected.sorted" || exit "$?"
for spec in "${install_inputs[@]}"; do
    IFS=, read -r mode blob path <<<"$spec"
    [[ "$(git rev-parse "$candidate_tree:$path")" == "$blob" ]] || exit 1
done
stage=PROJECT_SCOPE
paths=(assets scripts project.godot main.tscn tests/key_foley_routes.gd)
: >"$job/private/archive.log" || exit "$?"
git ls-tree -l -r "$candidate_tree" -- "${paths[@]}" 2>>"$job/private/archive.log" |     awk '($1!="100644" && $1!="100755") || $2!="blob" || $4 !~ /^[0-9]+$/ {bad=1} {n+=$4} END {exit bad || n<1 || n>134217728}'     >>"$job/private/archive.log" 2>&1 || exit "$?"
[[ ! -s "$job/private/archive.log" ]]
stage=ARCHIVE
git archive --format=tar "$candidate_tree" "${paths[@]}" 2>>"$job/private/archive.log" |     tar -xf - -C "$job/project" >>"$job/private/archive.log" 2>&1 || exit "$?"
[[ ! -s "$job/private/archive.log" && ! -d "$job/project/review" && ! -d "$job/project/qa" ]]
unset GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_INDEX_FILE || exit "$?"
stage=ARCHIVE_BLOBS
while IFS=$'\t' read -r _ _ blob sig size path; do
    case "$path" in tools/*) continue;; esac
    file="$job/project/$path"
    [[ -f "$file" && ! -L "$file" && "$(stat -c %s -- "$file")" == "$size" && "$(git hash-object "$file")" == "$blob" ]]
    printf '%s  %s\n' "$sig" "$file" | sha256sum --strict --status -c -
done <"$here/payload.tsv"
while read -r blob path; do
    [[ -f "$job/project/$path" && ! -L "$job/project/$path" && "$(git hash-object "$job/project/$path")" == "$blob" ]]
done <<'PINS'
0148a8ae5d95cb159a9e1e18bdd25c9d0bc3387f scripts/yard.gd
10cfa0c97a18d84060103a54cf0ac1373f8a2fda scripts/world.gd
f18e079b43c81ce0b430aa9076e28974ca798102 scripts/night_loot_display.gd
0d71e0cbbcf8668c69d7df3a802c10322531e52a scripts/local_save.gd
cdced35da0b6ef451547f2a771aad140bacf87b1 scripts/coast_score.gd
3eb47dc4d9116f83e47202769caa0c20460a212d scripts/yard_raids.gd
1bec6d49cdc7a9ad25fe1d80c06923c0f7a10f2a assets/foley/yard/girder.wav
3a3f433bc755f2be28cfdfea73c91271c182b35b main.tscn
3bb11ca64c8a76d63aaacef5ef7a2efec4264c4b project.godot
PINS
stage=ENGINE
bin=Godot_v4.8-stable_linux.x86_64
curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --max-time 45 --max-filesize 70000000 \
  "https://github.com/godotengine/godot/releases/download/4.8-stable/$bin.zip" -o "$job/private/godot.zip" >"$job/private/engine.log" 2>&1
printf '%s  %s\n' df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893 "$job/private/godot.zip" | sha256sum --strict --status -c -
unzip -p "$job/private/godot.zip" "$bin" >"$job/private/godot" 2>>"$job/private/engine.log"
printf '%s  %s\n' 282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a "$job/private/godot" | sha256sum --strict --status -c -
chmod 700 "$job/private/godot"
check_profile() {
    local label=$1 part dir meta
    [[ "$label" == import || "$label" == test ]] || return 1
    for part in home data cache config state runtime tmp; do
        dir="$job/private/$label/$part"
        [[ -d "$dir" && ! -L "$dir" && "$(realpath -e "$dir")" == "$dir" ]] || return 1
        meta=$(stat -c '%a:%u' -- "$dir") || return 1
        [[ "$meta" == "700:$EUID" && -z "$(ls -A -- "$dir")" ]] || return 1
    done
}
engine() (
    local label=$1 limit=$2
    shift 2
    local x="$job/private/$label"
    ulimit -c 0 || exit 2
    # Same 128 MiB per process/file cap as the proven full-project port kit;
    # Godot's normal docs cache cannot fit in a 2 MiB limit.
    ulimit -f 131072 || exit 2
    cd "$job/project" || exit 2
    timeout --kill-after=5s "$limit" env -i PATH=/usr/bin:/bin LANG=C.UTF-8 TZ=UTC HOME="$x/home" \
      XDG_DATA_HOME="$x/data" XDG_CONFIG_HOME="$x/config" XDG_CACHE_HOME="$x/cache" \
      XDG_RUNTIME_DIR="$x/runtime" XDG_STATE_HOME="$x/state" TMPDIR="$x/tmp" \
      "$job/private/godot" --headless --audio-driver Dummy --path "$job/project" "$@"
)
stage=PROFILE_IMPORT
check_profile import || exit 2
stage=IMPORT
engine import 70s --editor --import >"$job/private/import.log" 2>&1
stage=IMPORTED_ASSETS
python3 -I "$here/receipt.py" import "$job" "$GITHUB_SHA" "$candidate_tree"
stage=PROFILE_TEST
check_profile test || exit 2
stage=TEST
engine test 35s --fixed-fps 60 --script res://tests/key_foley_routes.gd >"$job/private/test.stdout" 2>"$job/private/test.stderr"
stage=RECEIPT
python3 -I "$here/receipt.py" verify "$job" "$GITHUB_SHA" "$candidate_tree"
dest="$tmp/$name-verified.json"
[[ ! -e "$dest" && ! -L "$dest" ]]
install -m 600 "$job/private/verified.json" "$dest"
done_gate=yes
printf 'KEY_FOLEY_HEADLESS_VERIFIED %s %s\n' "$base" "$candidate_tree"
