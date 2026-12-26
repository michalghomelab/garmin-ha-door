#!/bin/sh
# Rasterise the Lucide icons (assets/icons) for the FR955. Strokes are white and
# pre-composited on the colour each icon sits on, so the PNGs are opaque and
# get no alpha fringes on the 64-colour MIP display.
#   docker compose run --rm -T ciq tools/icons.sh
set -eu
cd "$(dirname "$0")/.."
SRC=assets/icons
OUT=app/resources/drawables
PLUM='#550055'
GREEN='#005500'

# The drawing elements of a Lucide SVG, without its wrapper.
inner() { grep -E '^[[:space:]]*<(rect|path|circle|line|polyline)' "$SRC/$1.svg" | tr -d '\n'; }

# icon <name> <size> <background> <stroke-width> <out.png>
icon() {
  printf '<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round">%s</svg>' \
    "$2" "$2" "$4" "$(inner "$1")" \
    | rsvg-convert -w "$2" -h "$2" --background-color="$3" -o "$OUT/$5"
}

icon lock-open 68 "$PLUM"  2   open_plum.png
icon lock      68 "$GREEN" 2   lock_green.png
icon lock-open 60 "$PLUM"  2   open_bubble.png
icon check     68 "$PLUM"  2   check_plum.png
icon check     68 "$GREEN" 2   check_green.png
icon x         52 "$PLUM"  2.5 x_plum.png
icon x         52 "$GREEN" 2.5 x_green.png

# Launcher: plum disc with a white open padlock, transparent corners.
printf '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" viewBox="0 0 40 40"><circle cx="20" cy="20" r="20" fill="%s"/><g transform="translate(7 7) scale(1.0833)" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' \
  "$PLUM" "$(inner lock-open)" \
  | rsvg-convert -w 40 -h 40 -o "$OUT/launcher.png"

# Glance row: small discs like the two halves, white padlock, pre-composited on
# the black glance background.
# disc <icon> <size> <colour> <out.png>
disc() {
  printf '<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="0 0 40 40"><rect width="40" height="40" fill="#000000"/><circle cx="20" cy="20" r="20" fill="%s"/><g transform="translate(7 7) scale(1.0833)" fill="none" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' \
    "$2" "$2" "$3" "$(inner "$1")" \
    | rsvg-convert -w "$2" -h "$2" -o "$OUT/$4"
}

disc lock-open 34 "$PLUM"  glance_open.png
disc lock      34 "$GREEN" glance_lock.png
