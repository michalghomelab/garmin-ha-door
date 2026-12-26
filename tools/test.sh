#!/bin/bash
# Unit tests in the Connect IQ simulator, inside the sim container:
#   docker compose run --rm -T sim tools/test.sh
# Exit 0 only when every test passed. Full output: bin/test.log
set -u
cd "$(dirname "$0")/.."
SDK_BIN=$(ls -d /root/.Garmin/ConnectIQ/Sdks/connectiq-sdk-lin-*/bin | sort | tail -1)
export PATH="$SDK_BIN:$PATH"
# Rosetta cannot reserve JavaScriptCore's huge "Gigacage" (simulator crash otherwise).
export GIGACAGE_ENABLED=no
mkdir -p bin
rm -f bin/test.log
monkeyc -f app/test.jungle -d fr955 -t -w -y /keys/developer_key.der -o bin/test.prg || exit 1

Xvfb :99 -screen 0 1280x1024x24 >/dev/null 2>&1 &
export DISPLAY=:99
simulator >bin/simulator.log 2>&1 &

# monkeydo fails until the simulator listens; retry for up to 60 s.
for _ in $(seq 1 60); do
  monkeydo bin/test.prg fr955 -t >bin/test.log 2>&1
  grep -q "RESULTS" bin/test.log && break
  sleep 1
done
cat bin/test.log
grep -q "PASSED" bin/test.log && ! grep -qE "FAILED|ERROR" bin/test.log
