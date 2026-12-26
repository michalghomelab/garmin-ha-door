#!/bin/bash
# Runs a prg in the simulator (inside the sim container), opens it from its
# glance and saves a 260x260 screenshot of the watch screen. Optional taps "x,y" in watch coordinates are
# sent 1.5 s apart; the screenshot is taken 1 s after the last tap.
#   docker compose run --rm -T sim tools/sim-shot.sh bin/garmin-ha-door.prg bin/main.png [130,60 ...]
# Only for builds without the owner's token (release/test): taps really run the app.
set -eu
cd "$(dirname "$0")/.."
prg=$1
out=$2
shift 2
SDK_BIN=$(ls -d /root/.Garmin/ConnectIQ/Sdks/connectiq-sdk-lin-*/bin | sort | tail -1)
export PATH="$SDK_BIN:$PATH"
# Rosetta cannot reserve JavaScriptCore's huge "Gigacage"; without this the
# simulator crashes as soon as it shows the device.
export GIGACAGE_ENABLED=no
mkdir -p bin

Xvfb :99 -screen 0 1280x1024x24 >/dev/null 2>&1 &
export DISPLAY=:99
simulator >bin/simulator.log 2>&1 &
sleep 8
monkeydo "$prg" fr955 >bin/sim-run.log 2>&1 &

# Find the watch screen from the app's plum top half (x 9..251, y 6..126).
# The simulator starts the app in its glance (small plum discs): click the
# glance once to open the main screen.
bbox=""
opened=no
for _ in $(seq 1 60); do
  import -window root bin/sim-root.png
  bbox=$(convert bin/sim-root.png -fill black +opaque "#550055" -fill white -opaque "#550055" \
           -trim -format "%w %h %X %Y" info: 2>/dev/null || true)
  [ -n "$bbox" ] && [ "${bbox%% *}" -gt 200 ] && break
  if [ -n "$bbox" ] && [ "$opened" = no ] && [ "${bbox%% *}" -ge 20 ]; then
    read -r gw gh gx gy <<<"$bbox"
    xdotool mousemove $(( ${gx#+} + gw / 2 )) $(( ${gy#+} + gh / 2 )) click 1
    opened=yes
  fi
  bbox=""
  sleep 1
done
[ -n "$bbox" ] || { echo "app did not appear (see bin/simulator.log, bin/sim-run.log)" >&2; exit 1; }
read -r w _ x y <<<"$bbox"
ox=$(( ${x#+} + w / 2 - 130 ))
oy=$(( ${y#+} - 6 ))

for tap in "$@"; do
  xdotool mousemove $((ox + ${tap%,*})) $((oy + ${tap#*,})) click 1
  sleep 1.5
done
sleep 1
import -window root bin/sim-root.png
convert bin/sim-root.png -crop "260x260+${ox}+${oy}" +repage "$out"
echo "saved $out (screen at $ox,$oy)"
