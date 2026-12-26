#!/bin/sh
# Build inside the ciq container: docker compose run --rm -T ciq tools/build.sh <release|test|iq>
# (dev builds with the owner's token are built by the owner only, see README).
set -eu
cd "$(dirname "$0")/.."
KEY=/keys/developer_key.der
mkdir -p bin
case "${1:-}" in
  release) monkeyc -f app/monkey.jungle -d fr955 -w -y "$KEY" -o bin/garmin-ha-door.prg ;;
  test)    monkeyc -f app/test.jungle -d fr955 -t -w -y "$KEY" -o bin/test.prg ;;
  iq)      monkeyc -f app/monkey.jungle -e -r -w -y "$KEY" -o bin/garmin-ha-door.iq ;;
  *) echo "usage: $0 release|test|iq" >&2; exit 2 ;;
esac
