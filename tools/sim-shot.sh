#!/bin/bash
# Runs a prg in the simulator (inside the sim container), opens it from its
# glance and saves a screenshot of the watch screen.
#   docker compose run --rm -T sim tools/sim-shot.sh bin/garmin-ha-door.prg bin/main.png [step ...]
# Steps, done in order before the final screenshot:
#   130,60         tap (coordinates on the FR955's 260x260 screen, scaled for others)
#   wait:2         wait that many seconds
#   shot:bin/x.png save an extra screenshot now
# Environment: DEVICE (default fr955; the prg must be built for it), GLANCE (file
# for a screenshot of the glance).
# Only for builds without the owner's token (release/test): taps really run the app.
set -eu
cd "$(dirname "$0")/.."
prg=$1
out=$2
shift 2
device=${DEVICE:-fr955}
size=$(tr -d ' \n' <"/root/.Garmin/ConnectIQ/Devices/$device/compiler.json" \
         | grep -oE '"resolution":\{[^}]*\}' | grep -oE '"width":[0-9]+' | grep -oE '[0-9]+')
mkdir -p bin

. tools/sim-env.sh
sleep 8
monkeydo "$prg" "$device" >"$tmp/run.log" 2>&1 &

# Find the watch screen from the app's plum top half (inset 6/260 of the screen).
# The simulator starts the app in its glance (small plum discs): click the
# glance once to open the main screen.
bbox=""
opened=no
for _ in $(seq 1 60); do
  import -window root "$tmp/root.png"
  bbox=$(convert "$tmp/root.png" -fuzz 2% -fill black +opaque "#550055" -fill white -opaque "#550055" \
           -trim -format "%w %h %X %Y" info: 2>/dev/null || true)
  [ -n "$bbox" ] && [ "${bbox%% *}" -gt $((size * 3 / 4)) ] && break
  if [ -n "$bbox" ] && [ "$opened" = no ] && [ "${bbox%% *}" -ge 20 ]; then
    cp "$tmp/root.png" "$tmp/glance.png"
    read -r gw gh gx gy <<<"$bbox"
    xdotool mousemove $(( ${gx#+} + gw / 2 )) $(( ${gy#+} + gh / 2 )) click 1
    opened=yes
  fi
  bbox=""
  # Missing device fonts end here: download them with --include-fonts.
  if ! kill -0 "$sim" 2>/dev/null || grep -q "app crash" "$tmp/run.log"; then
    break
  fi
  sleep 1
done
if [ -z "$bbox" ]; then
  cp "$tmp/root.png" "bin/sim-failed-$device.png"
  echo "$device: app did not appear (see bin/sim-failed-$device.png)" >&2
  cat "$tmp/simulator.log" "$tmp/run.log" >&2
  exit 1
fi
read -r w _ x y <<<"$bbox"
ox=$(( ${x#+} + w / 2 - size / 2 ))
oy=$(( ${y#+} - (6 * size + 130) / 260 ))

save() {
  import -window root "$tmp/root.png"
  convert "$tmp/root.png" -crop "${size}x${size}+${ox}+${oy}" +repage "$1"
}

if [ -n "${GLANCE:-}" ] && [ -f "$tmp/glance.png" ]; then
  convert "$tmp/glance.png" -crop "${size}x${size}+${ox}+${oy}" +repage "$GLANCE"
fi
for step in "$@"; do
  case $step in
    wait:*) sleep "${step#wait:}" ;;
    shot:*) save "${step#shot:}" ;;
    *)
      xdotool mousemove $((ox + ${step%,*} * size / 260)) $((oy + ${step#*,} * size / 260)) click 1
      sleep 1.5
      ;;
  esac
done
sleep 1
save "$out"
echo "$device: saved $out (${size}x${size} at $ox,$oy, plum width $w)"
