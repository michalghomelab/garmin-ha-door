#!/bin/sh
# Build inside the ciq container: docker compose run --rm -T ciq tools/build.sh <release|test|iq> [device, default fr955]
# (dev builds with the owner's token are built by the owner only, see README).
set -eu
cd "$(dirname "$0")/.."
KEY=/keys/developer_key.der
device=${2:-fr955}
suffix=""
[ "$device" = fr955 ] || suffix="-$device"
mkdir -p bin
case "${1:-}" in
  release) monkeyc -f app/monkey.jungle -d "$device" -w -y "$KEY" -o "bin/garmin-ha-door$suffix.prg" ;;
  test)    monkeyc -f app/test.jungle -d "$device" -t -w -y "$KEY" -o "bin/test$suffix.prg" ;;
  iq)      monkeyc -f app/monkey.jungle -e -r -w -y "$KEY" -o bin/garmin-ha-door.iq ;;
  *) echo "usage: $0 release|test|iq [device]" >&2; exit 2 ;;
esac
