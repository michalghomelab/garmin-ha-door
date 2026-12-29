#!/bin/sh
# Rasterise the Lucide icons (assets/icons) for every round screen size in the
# manifest. Strokes are white and pre-composited on the colour each icon sits on,
# so the PNGs are opaque: the watch draws bitmap transparency as on/off only, which
# leaves jagged edges.
# Sizes are those of the FR955 (260x260, the base resources), scaled for the rest.
#   docker compose run --rm -T ciq tools/icons.sh
set -eu
cd "$(dirname "$0")/.."
SRC=assets/icons
BASE=app/resources/drawables
PLUM='#550055'

# The drawing elements of a Lucide SVG, without its wrapper.
inner() { grep -E '^[[:space:]]*<(rect|path|circle|line|polyline)' "$SRC/$1.svg" | tr -d '\n'; }

# icon <name> <size> <background> <stroke-width> <out.png>
icon() {
  printf '<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round">%s</svg>' \
    "$2" "$2" "$4" "$(inner "$1")" \
    | rsvg-convert -w "$2" -h "$2" --background-color="$3" -o "$OUT/$5"
}

# launcher <size>: plum disc with a white open padlock, transparent corners. The
# compiler scales it down to each watch's own launcher size (54-70 px on AMOLED).
launcher() {
  printf '<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="0 0 40 40"><circle cx="20" cy="20" r="20" fill="%s"/><g transform="translate(7 7) scale(1.0833)" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' \
    "$1" "$1" "$PLUM" "$(inner lock-open)" \
    | rsvg-convert -w "$1" -h "$1" -o "$OUT/launcher.png"
}

# Glance row: small discs like the two halves, white padlock. On black for MIP;
# transparent corners on AMOLED, whose glance rows can have a coloured background.
# disc <icon> <size> <colour> <out.png>
disc() {
  printf '<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="0 0 40 40"><rect width="40" height="40" fill="%s"/><circle cx="20" cy="20" r="20" fill="%s"/><g transform="translate(7 7) scale(1.0833)" fill="none" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' \
    "$2" "$2" "$CORNERS" "$3" "$(inner "$1")" \
    | rsvg-convert -w "$2" -h "$2" -o "$OUT/$4"
}

# px <design size>: scaled to the screen, always even so icons centre exactly.
px() { echo $(( ($1 * SCREEN + 260) / 520 * 2 )); }

for SCREEN in 240 260 280 360 390 416 454 466; do
  if [ "$SCREEN" = 260 ]; then
    OUT=$BASE
  else
    OUT=app/resources-round-${SCREEN}x${SCREEN}/drawables
    mkdir -p "$OUT"
    cp "$BASE/drawables.xml" "$OUT/"
    # On AMOLED a reduced palette shifts the background a little and the icon
    # shows as a faint square.
    [ "$SCREEN" -lt 360 ] || sed -i 's/dithering="none"/dithering="none" automaticPalette="false"/' "$OUT/drawables.xml"
  fi
  if [ "$SCREEN" -lt 360 ]; then
    CORNERS='#000000'
    GREEN='#005500'
    launcher 40
  else
    CORNERS=none
    GREEN='#005900'    # matches the filled half on AMOLED, see DoorView.mc
    launcher 70
  fi
  icon lock-open "$(px 68)" "$PLUM"  2   open_plum.png
  icon lock      "$(px 68)" "$GREEN" 2   lock_green.png
  icon lock-open "$(px 60)" "$PLUM"  2   open_bubble.png
  icon check     "$(px 68)" "$PLUM"  2   check_plum.png
  icon check     "$(px 68)" "$GREEN" 2   check_green.png
  icon x         "$(px 52)" "$PLUM"  2.5 x_plum.png
  icon x         "$(px 52)" "$GREEN" 2.5 x_green.png
  icon question  "$(px 52)" "$PLUM"  2.5 question_plum.png
  icon question  "$(px 52)" "$GREEN" 2.5 question_green.png
  disc lock-open "$(px 34)" "$PLUM"  glance_open.png
  disc lock      "$(px 34)" "$GREEN" glance_lock.png
done
