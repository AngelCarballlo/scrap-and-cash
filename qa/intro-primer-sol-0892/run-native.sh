#!/usr/bin/env bash
# Future, isolated workflow only. Publish nothing; output is two sealed WAVs + receipt.
set -euo pipefail
export LC_ALL=C PATH=/usr/bin:/bin PYTHONNOUSERSITE=1 OPENBLAS_NUM_THREADS=1
stop() { printf 'PRIMER_SOL_JOB:%s\n' "$1"; exit 1; }
pin() { printf '%s  %s\n' "$1" "$2" | sha256sum --check --status; }
blob() { test -f "$2" && test ! -L "$2" && test "$(git hash-object --no-filters "$2")" = "$1"; }
apply() { git apply --check --whitespace=error-all -- "$1" && git apply --whitespace=error-all -- "$1"; }
test "$#" = 2 && [[ "$1" =~ ^[a-f0-9]{40}$ && "$2" =~ ^[a-f0-9]{40}$ ]] || stop ARGS
test "${GITHUB_ACTIONS:-}" = true && test "${RUNNER_OS:-}" = Linux && test "${RUNNER_ARCH:-}" = X64 || stop RUNNER
test "$(git rev-parse HEAD)" = "$1" && test "$(git rev-parse HEAD^{tree})" = "$2" || stop RUNNER_HEAD
umask 077
qa=qa/intro-primer-sol-0892
dst="$RUNNER_TEMP/intro-primer-sol-closed"
tmp="$(mktemp -d "$RUNNER_TEMP/intro-primer-sol.XXXXXXXX")"
apt_tmp="$(mktemp -d "$RUNNER_TEMP/intro-primer-sol-apt.XXXXXXXX")"
trap 'rm -rf -- "$tmp" "$apt_tmp"' EXIT
test ! -e "$dst" && test ! -L "$dst" && test ! -e .godot && test ! -L .godot || stop DIRS
for mode in import fallback capture; do
  mkdir -p "$tmp/$mode-home"/{data,config,cache}
done
mkdir "$tmp/holding" "$tmp/fallback" "$tmp/capture"
cinema=scripts/cinema.gd
audio=scripts/cinema_audio.gd
stock=assets/music
raw_asset="$stock/cinema/intro_primer_sol.ogg"
fixture=res://"$qa"/primer_sol_native.gd
# These resources are original files tracked in Test. No old PR audio or video is fetched/extracted.
blob e1d803b86094f3f9d94f2995b362fc3b62678827 "$cinema" || stop BASE_CINEMA
blob dd9035533d26695a1f251da9db39d8a7e793e806 "$audio" || stop BASE_AUDIO
blob 670f804918e345e3f9e741bc960ac14898b516d5 tests/cinema_audio.gd || stop BASE_TEST
blob 3a3f433bc755f2be28cfdfea73c91271c182b35b main.tscn || stop BASE_MAIN
blob 3bb11ca64c8a76d63aaacef5ef7a2efec4264c4b project.godot || stop BASE_PROJECT
blob 25f564d5dcb771574ff40f0a7e10c9b9008ab4a2 scripts/main.gd || stop BASE_MAIN
blob 7abd72b4f6b0c2a093c54ce92427197c07a26e60 scripts/yard.gd || stop BASE_YARD
blob a8ac041b69cad40da801c6165f4c358abd6e5e87 scripts/world.gd || stop BASE_WORLD
blob 9c959a395fbc4f0e94c0ba77a57829111f5026eb scripts/soundstage.gd || stop BASE_FOLEY
blob 0ff558327da0bce6267b8cf6d02eab793956911e tools/test_input.gd || stop BASE_INPUT
blob 8ba3ecc8a09512617da7781135625bb66aeebd55 "$stock/noche.ogg" || stop STOCK_NIGHT
blob 5b1d1f8c0c3f049fb224614d0942bc28a4ae381b "$stock/darsena.ogg" || stop STOCK_TAIL
blob 3dd955d5f52c694b5e7e52428cd6e916fde1e068 assets/foley/cinema/intro.ogg || stop STOCK_INTRO_FX
pin 006bd6c61a68969450ee55c0ef3b3768ca903f1bc1498747b89750319d7d3e26 "$stock/noche.ogg" || stop STOCK_NIGHT_SHA
pin c51ee205a1ffdbee656706053da7e2c66c0ca4f45a856477bc2fbc2169755efe "$stock/darsena.ogg" || stop STOCK_TAIL_SHA
pin 74265596efe6771f8d06c39a34d3afef236f6fbcf6a6c685b51939857ec0f1db assets/foley/cinema/intro.ogg || stop STOCK_INTRO_FX_SHA
apply "$qa/v2.patch" || stop V2
blob 00e7a6380f2dfe0aa362706fa16d75c95d9b5f6e "$cinema" || stop V2_PIN
blob 42c81ca92059d816405c5ffe4f4fbc274c8fabfd tests/intro_solar_power.gd || stop V2_TEST
apply "$qa/v3.patch" || stop V3
blob a46d2ac5825e2278b6854628b059ab32e1e0d687 "$cinema" || stop V3_PIN
blob 59108b6dd86c2f6a2522d33a83a752b95927e426 tests/intro_wake_framing.gd || stop V3_TEST
apply "$qa/candidate.patch" || stop AUDIO_PATCH
blob 43c73ecc0f650cad29ebb9ac6db790555f8b1130 "$audio" || stop AUDIO_PIN
blob c03210925cb68a9296963ff69b7e6b9b7de36d62 tests/cinema_audio.gd || stop AUDIO_TEST
test ! -e "$raw_asset" && test ! -L "$raw_asset" && test ! -e "$raw_asset.import" && test ! -L "$raw_asset.import" || stop STEM_ABSENCE
test ! -L "$stock/cinema" || stop STEM_DIR
mkdir -p "$stock/cinema"
base64 --decode "$qa/score.b64" > "$raw_asset" || stop STEM_DECODE
blob 7b781a26023f614bfd5e846870e1809677346cb5 "$raw_asset" || stop STEM_PIN
pin 34cbd69502f71b227556078a0938f2161e6c6f45fbb8262377d2cf6e373bf20a "$raw_asset" || stop STEM_SHA
want="$(printf '%s\n' ' M scripts/cinema.gd' ' M scripts/cinema_audio.gd' ' M tests/cinema_audio.gd' '?? assets/music/cinema/intro_primer_sol.ogg' '?? tests/intro_solar_power.gd' '?? tests/intro_wake_framing.gd' | sort)"
test "$(git status --porcelain=v1 --untracked-files=all | sort)" = "$want" || stop OVERLAY_DELTA

# Dependencies only via release-key-signed amd64 Noble channels and exact resolved versions.
grep -Fxq 'VERSION_CODENAME=noble' /etc/os-release && test "$(dpkg --print-architecture)" = amd64 || stop DISTRO
test -r /usr/share/keyrings/ubuntu-archive-keyring.gpg || stop APT_KEY
chmod 755 "$apt_tmp"
install -d -m 755 "$apt_tmp/lists"
printf '%s\n' 'deb [arch=amd64 signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] https://archive.ubuntu.com/ubuntu noble main universe' \
              'deb [arch=amd64 signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] https://archive.ubuntu.com/ubuntu noble-updates main universe' \
              'deb [arch=amd64 signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] https://security.ubuntu.com/ubuntu noble-security main universe' > "$apt_tmp/noble.list"
chmod 644 "$apt_tmp/noble.list"
apt_opts=(-o "Dir::Etc::sourcelist=$apt_tmp/noble.list" -o 'Dir::Etc::sourceparts=-'
          -o "Dir::State::Lists=$apt_tmp/lists" -o 'Acquire::AllowInsecureRepositories=false'
          -o 'Acquire::AllowDowngradeToInsecureRepositories=false' -o 'APT::Get::AllowUnauthenticated=false'
          -o 'Acquire::Retries=0')
sudo timeout -k 5s 65s apt-get "${apt_opts[@]}" update >"$tmp/apt-update.log" 2>&1 || stop APT_UPDATE
pkgs=(ffmpeg python3-numpy python3-scipy)
locked=()
for pkg in "${pkgs[@]}"; do
  version="$(apt-cache "${apt_opts[@]}" policy "$pkg" | sed -n 's/^  Candidate: //p')"
  [[ "$version" =~ ^[0-9][A-Za-z0-9~:+.-]{1,60}$ ]] || stop APT_CANDIDATE
  apt-cache "${apt_opts[@]}" madison "$pkg" | awk -F'|' -v v="$version" '
    { version=$2; gsub(/^[ ]+|[ ]+$/,"",version) }
    version==v && $3 ~ /https:\/\/(archive|security)\.ubuntu\.com\/ubuntu +noble(-updates|-security)?\// { found=1 }
    END { exit !found }' || stop APT_ORIGIN
  locked+=("$pkg=$version")
done
sudo timeout -k 5s 100s apt-get "${apt_opts[@]}" install -y --no-install-recommends "${locked[@]}" >"$tmp/apt-install.log" 2>&1 || stop APT_INSTALL
for item in "${locked[@]}"; do
  pkg="${item%%=*}"
  test "$(dpkg-query -W -f='${Version}' "$pkg")" = "${item#*=}" || stop APT_VERSION
  dpkg --verify "$pkg" >"$tmp/$pkg-check.log" 2>&1 && test ! -s "$tmp/$pkg-check.log" || stop APT_INTEGRITY
done
test "$(dpkg-query -S /usr/bin/ffmpeg)" = 'ffmpeg: /usr/bin/ffmpeg' && test -f /usr/bin/ffmpeg && test ! -L /usr/bin/ffmpeg || stop FFMPEG
versions="$(/usr/bin/python3 -B -c 'import numpy,scipy; print(numpy.__version__,scipy.__version__)')" || stop PYTHON_DEPS
read -r np sc <<<"$versions"

archive="$tmp/Godot_v4.8-stable_linux.x86_64.zip"
curl --proto '=https' --proto-redir '=https' -fLsS --max-time 60 \
  'https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip' \
  -o "$archive" >"$tmp/download.log" 2>&1 || stop ENGINE_DOWNLOAD
pin df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893 "$archive" || stop ENGINE_PIN
unzip -q "$archive" -d "$tmp" >"$tmp/unzip.log" 2>&1 || stop ENGINE_UNZIP
godot="$tmp/Godot_v4.8-stable_linux.x86_64"
test -x "$godot" && test -f "$godot" && test ! -L "$godot" || stop ENGINE_FILE
engine="$("$godot" --version 2>"$tmp/version.log")"
test "$engine" = '4.8.stable.official.6b1d9928d' || stop ENGINE_VERSION
jq -n --arg engine "$engine" --arg ffmpeg "${locked[0]#*=}" --arg numpy "$np" --arg scipy "$sc" \
  '{engine:$engine,ffmpeg:$ffmpeg,numpy:$numpy,scipy:$scipy}' >"$tmp/versions.json"

isolated_godot() {
  local mode="$1" cap="$2"; shift 2
  local h="$tmp/$mode-home"
  HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" \
    timeout -k 5s "$cap" "$godot" --headless --path . --audio-driver Dummy "$@"
}
clean_log() { ! grep -Eiq 'SCRIPT ERROR:|^ERROR:|Parse Error|Failed (loading|to load)|Resource not found|ObjectDB instances leaked' "$1"; }
diag() { grep -E 'PRIMER_SOL|SCRIPT ERROR:|^ERROR:' "$1" | head -15 || true; }
isolated_godot import 180s --editor --import >"$tmp/import.log" 2>&1 || { diag "$tmp/import.log"; stop IMPORT; }
clean_log "$tmp/import.log" || { diag "$tmp/import.log"; stop IMPORT_LOG; }
sidecar="$raw_asset.import"
test -f "$sidecar" && test ! -L "$sidecar" || stop IMPORT_MAP
grep -qx 'type="AudioStreamOggVorbis"' "$sidecar" && grep -qx 'loop=false' "$sidecar" || stop IMPORT_TYPE
imported="$(sed -n 's@^path="res://\(\.godot/imported/intro_primer_sol\.ogg-[0-9a-f]\{32\}\.oggvorbisstr\)"$@\1@p' "$sidecar")"
test -n "$imported" && test -f "$imported" && test ! -L "$imported" || stop IMPORT_BYTES
import_sha="$(sha256sum "$imported" | cut -d' ' -f1)"
map_sha="$(sha256sum "$sidecar" | cut -d' ' -f1)"
# Genuinely absent A, even if a stale remap/UID points at the imported resource.
mv -- "$raw_asset" "$tmp/holding/original.ogg"
mv -- "$sidecar" "$tmp/holding/original.import"
mv -- "$imported" "$tmp/holding/imported.oggvorbisstr"
test ! -e "$raw_asset" && test ! -e "$sidecar" && test ! -e "$imported" || stop FALLBACK_ABSENCE
isolated_godot fallback 45s --max-fps 60 --script "$fixture" -- without-stem "$tmp/fallback" >"$tmp/A.log" 2>&1 ||
  { diag "$tmp/A.log"; stop FALLBACK; }
clean_log "$tmp/A.log" && grep -Fxq 'PRIMER_SOL_NATIVE:PASS without-stem' "$tmp/A.log" || { diag "$tmp/A.log"; stop FALLBACK_LOG; }
test -z "$(find "$tmp/fallback" -mindepth 1 -maxdepth 1 -print -quit)" || stop FALLBACK_OUTPUT

test ! -e "$raw_asset" && test ! -L "$raw_asset" && test ! -e "$sidecar" && test ! -L "$sidecar" &&
  test ! -e "$imported" && test ! -L "$imported" || stop RESTORE_SAFE
mv -- "$tmp/holding/original.ogg" "$raw_asset"
mv -- "$tmp/holding/original.import" "$sidecar"
mv -- "$tmp/holding/imported.oggvorbisstr" "$imported"
blob 7b781a26023f614bfd5e846870e1809677346cb5 "$raw_asset" && pin "$map_sha" "$sidecar" &&
  pin "$import_sha" "$imported" || stop RESTORE_PIN
isolated_godot capture 45s --max-fps 60 --script "$fixture" -- record "$tmp/capture" >"$tmp/B.log" 2>&1 ||
  { diag "$tmp/B.log"; stop CAPTURE; }
clean_log "$tmp/B.log" && grep -Fxq 'PRIMER_SOL_NATIVE:PASS record' "$tmp/B.log" || { diag "$tmp/B.log"; stop CAPTURE_LOG; }

timeout -k 5s 35s /usr/bin/python3 -B "$qa/seal_pcm.py" "$tmp/capture" "$dst" "$stock" "$raw_asset" \
  "$1" "$2" "$import_sha" "$tmp/versions.json" "$tmp/A.log" "$tmp/B.log" || stop PCM_GATE
