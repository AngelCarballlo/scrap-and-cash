#!/usr/bin/env bash
# One-shot transport only; never modify a source ref or publish a release.
set -euo pipefail
umask 077
export LC_ALL=C GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
base=1c178ddfe4de199d5cd616094eae1fac85ea0380
base_tree=ce90af8f25d60ee1cde2345260ff71932a2de0a5
branch=nyx/qa-starter-boots-120-v3
reponame=AngelCarballlo/scrap-and-cash
here=qa/starter-boots-120-v3
workflow=.github/workflows/qa-starter-boots-120-v3.yml
report="${RUNNER_TEMP:?}/scrapyard-boots-120-v3.json"
stage=EVENT
trusted=no
end=no
job=""
receipt() {
  rc=$?
  set +e
  case "$stage" in EVENT|TRANSPORT|STORAGE|SCOPE|ENGINE_DOWNLOAD|ENGINE_CHECKSUM|RUNNER|COMPLETE) :;; *) stage=INVALID;; esac
  printf 'BOOT_QA_WRAPPER stage=%s exit=%d\n' "$stage" "$rc"
  if [[ "$trusted" == yes && -n "$job" ]]; then
    python3 "$GITHUB_WORKSPACE/$here/judge-report.py" "$job" "$report" "$stage" "$rc" "$end" || exit 87
  else
    printf '{"scope":"logical_only","status":"not_validated","stage":"%s","exit":%d}\n' "$stage" "$rc" > "$report"
  fi
}
trap receipt EXIT
[[ ${GITHUB_ACTIONS:-} == true && ${GITHUB_REPOSITORY:-} == "$reponame" && ${GITHUB_EVENT_NAME:-} == create &&
   ${GITHUB_REF:-} == "refs/heads/$branch" && ${GITHUB_RUN_ATTEMPT:-} == 1 && ${GITHUB_RUN_NUMBER:-} == 1 &&
   ${GITHUB_SHA:-} =~ ^[0-9a-f]{40}$ && ${GITHUB_WORKFLOW_SHA:-} == "$GITHUB_SHA" &&
   ${GITHUB_WORKFLOW_REF:-} == "$reponame/$workflow@$GITHUB_REF" ]]
jq -e --arg b "$branch" '.ref_type=="branch" and .ref==$b' "${GITHUB_EVENT_PATH:?}" >/dev/null
cd "${GITHUB_WORKSPACE:?}"
stage=TRANSPORT
[[ "$(git rev-parse HEAD)" == "$GITHUB_SHA" && "$(git rev-list --parents -n1 HEAD)" == "$GITHUB_SHA $base" &&
   "$(git rev-parse "$base^{tree}")" == "$base_tree" && -z "$(git status --porcelain --untracked-files=all)" ]]
files=("$workflow" "$here/kit.sha256" "$here/run-once.sh" "$here/judge-report.py" "$here/run-when-authorized.py" "$here/local-playback.gd" "$here/runtime-blobs.json" "$here/starter-boots.patch")
cmp -s <(printf 'A\t%s\n' "${files[@]}"|sort) <(git diff --name-status --no-renames "$base" HEAD|sort)
for f in "${files[@]}"; do
  [[ -f "$f" && ! -L "$f" && "$(git ls-tree HEAD -- "$f"|cut -d' ' -f1,2)" == '100644 blob' ]]
done
(cd "$here"; printf '%s  kit.sha256\n' "${BOOT_KIT_SHA256:?}" | sha256sum --strict --status -c -; sha256sum --strict --status -c kit.sha256)
trusted=yes
stage=STORAGE
[[ "$(uname -m)" == x86_64 ]]
tmp=$(realpath -e "${RUNNER_TEMP:?}")
ws=$(pwd -P)
[[ "$tmp/" != "$ws/"* && "$ws/" != "$tmp/"* ]]
df -Pk "$tmp"|awk 'NR==2 { if ($4 < 1048576) exit 1 }'
job=$(mktemp -d "$tmp/boots120.XXXXXXXX")
install -d -m 700 "$job/cases" "$job/home" "$job/tmp"
stage=SCOPE
# Pinned, read-only view over the shallow checkout's object store. The synthetic
# HEAD is local to this new bare view. No ref of the checkout or GitHub changes.
git init --quiet --bare "$job/pinned.git"
git rev-parse --path-format=absolute --git-path objects > "$job/pinned.git/objects/info/alternates"
git -C "$job/pinned.git" update-ref --no-deref HEAD "$base"
[[ "$(git -C "$job/pinned.git" rev-parse HEAD)" == "$base" ]]
stage=ENGINE_DOWNLOAD
name=Godot_v4.8-stable_linux.x86_64
curl -q -fsSL --proto '=https' --proto-redir '=https' --connect-timeout 8 --max-time 45 --max-filesize 70000000 "https://github.com/godotengine/godot/releases/download/4.8-stable/$name.zip" -o "$job/godot.zip"
stage=ENGINE_CHECKSUM
printf '%s  %s\n' df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893 "$job/godot.zip" | sha256sum --strict --status -c -
unzip -p "$job/godot.zip" "$name" >"$job/godot"
printf '%s  %s\n' 282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a "$job/godot" | sha256sum --strict --status -c -
chmod 700 "$job/godot"
stage=RUNNER
ulimit -c 0
env -i PATH=/usr/bin:/bin LANG=C.UTF-8 TZ=UTC HOME="$job/home" TMPDIR="$job/tmp" GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1 \
    python3 "$ws/$here/run-when-authorized.py" --authorized-slot --repo "$job/pinned.git" --godot "$job/godot" --scratch "$job/cases" >"$job/result.log" 2>&1
stage=COMPLETE
end=yes
