# Sourced by test.sh and sim-shot.sh inside the sim container: starts a virtual
# display and the Connect IQ simulator, with its files in $tmp.
tmp=$(mktemp -d)
ciq=/root/.Garmin/ConnectIQ
PATH="$(ls -d $ciq/Sdks/connectiq-sdk-lin-*/bin | sort | tail -1):$PATH"
export PATH
# Rosetta cannot reserve JavaScriptCore's huge "Gigacage"; without this the
# simulator crashes as soon as it shows the device.
export GIGACAGE_ENABLED=no
# Its own copy of the simulator's settings: simulators running at the same time
# rewrite the shared simulator.ini and trip over each other.
mkdir -p "$tmp/home/.Garmin/ConnectIQ"
ln -s $ciq/Devices $ciq/Fonts $ciq/Sdks "$tmp/home/.Garmin/ConnectIQ/"
cp $ciq/*.ini $ciq/*.cfg "$tmp/home/.Garmin/ConnectIQ/" 2>/dev/null || true
export HOME="$tmp/home"

Xvfb :99 -screen 0 1400x1400x24 >/dev/null 2>&1 &
export DISPLAY=:99
simulator >"$tmp/simulator.log" 2>&1 &
sim=$!
