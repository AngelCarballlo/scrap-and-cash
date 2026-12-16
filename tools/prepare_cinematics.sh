#!/usr/bin/env bash
# Godot's built-in video player expects Theora. The source ZIP keeps the approved h.264 masters.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
unzip -jo Scrappyard-Cinematicas.zip Scrappyard-Horizontal.mp4 Scrappyard-Vertical.mp4 -d "$tmp" >/dev/null
unzip -jo Scrappyard-Moto.zip Moto-Horizontal.mp4 Moto-Vertical.mp4 -d "$tmp" >/dev/null
mkdir -p assets/cinematics

# The claw shot starts the first-coin sequence at exactly 1:59 in both masters.
cut=119
render() {
  local source="$1" out="$2" start="$3"
  shift 3
  ffmpeg -hide_banner -loglevel error -nostdin -y -ss "$start" -i "$source" "$@" \
    -map 0:v:0 -map 0:a:0 -vf fps=24,setsar=1 -c:v libtheora -b:v 660k -pix_fmt yuv420p \
    -c:a libvorbis -q:a 4 "$out"
  test -s "$out"
}
for orient in landscape portrait; do
  master=Horizontal
  if [[ "$orient" == portrait ]]; then master=Vertical; fi
  src="$tmp/Scrappyard-$master.mp4"
  render "$src" "assets/cinematics/$orient.ogv" 0 -t "$cut" -af "afade=t=out:st=118.65:d=0.35"
  render "$src" "assets/cinematics/coin-$orient.ogv" "$cut" -af "afade=t=in:st=0:d=0.22"
  render "$tmp/Moto-$master.mp4" "assets/cinematics/moto-$orient.ogv" 0
done
