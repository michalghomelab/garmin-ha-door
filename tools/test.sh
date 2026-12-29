#!/bin/bash
# Unit tests in the Connect IQ simulator. Build first, in the native ciq
# container (the compiler takes minutes under Rosetta), then run in the sim one:
#   docker compose run --rm -T ciq tools/build.sh test
#   docker compose run --rm -T sim tools/test.sh
# Exit 0 only when every test passed. Full output: bin/test.log
set -u
cd "$(dirname "$0")/.."
rm -f bin/test.log
[ -f bin/test.prg ] || { echo "bin/test.prg missing: run tools/build.sh test first" >&2; exit 1; }
if [ -n "$(find app -newer bin/test.prg -type f -not -path 'app/local/*' | head -1)" ]; then
  echo "bin/test.prg is older than the sources: run tools/build.sh test first" >&2
  exit 1
fi

. tools/sim-env.sh

# monkeydo fails until the simulator listens; retry for up to 60 s.
for _ in $(seq 1 60); do
  monkeydo bin/test.prg fr955 -t >bin/test.log 2>&1
  grep -q "RESULTS" bin/test.log && break
  sleep 1
done
cat bin/test.log
grep -q "PASSED" bin/test.log && ! grep -qE "FAILED|ERROR" bin/test.log
