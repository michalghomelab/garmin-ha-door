#!/bin/sh
# Put the current Connect IQ SDK's bin dir (monkeyc, monkeydo, ...) on PATH
# once an SDK has been selected with `connect-iq-sdk-manager sdk set`.
set -e
if sdk_bin=$(connect-iq-sdk-manager sdk current-path --bin --log-file /dev/null 2>/dev/null) && [ -d "$sdk_bin" ]; then
  PATH="$sdk_bin:$PATH"
  export PATH
fi
exec "$@"
