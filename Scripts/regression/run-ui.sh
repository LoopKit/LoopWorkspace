#!/bin/bash
# Run LoopUITests scenarios against an installed-per-scenario Loop.app.
#
# usage: run-ui.sh <out-dir> [tags]      tags: comma-separated, e.g. LOOP-1561,LOOP-2045 (default: all)
# env:   UDID (default: Test-ui), DERIVED_DATA (default: ~/dev/loopdev-test-dd), HOST_PORT (8765),
#        BUILD=0 to skip build-for-testing; bounded.sh reads MAX_MINUTES and MIN_FREE_GB
set -uo pipefail

ws=$(cd "$(dirname "$0")/../.." && pwd)
out=$1; tags=${2:-}
UDID=${UDID:-$(cat ~/dev/loopdev-test-runs/Test-ui.udid)}
DD=${DERIVED_DATA:-$HOME/dev/loopdev-test-dd}
PORT=${HOST_PORT:-8765}
APP=$DD/Build/Products/Debug-iphonesimulator/Loop.app
mkdir -p "$out"

xcrun simctl boot "$UDID" 2>/dev/null
common=(-workspace "$ws/LoopWorkspace.xcworkspace" -scheme LoopUITests
        -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD")

if [ "${BUILD:-1}" = 1 ]; then
  # LoopWorkspace builds Loop with every plugin; the LoopUITests scheme builds only the test bundle.
  xcodebuild -workspace "$ws/LoopWorkspace.xcworkspace" -scheme LoopWorkspace -destination "platform=iOS Simulator,id=$UDID" \
    -derivedDataPath "$DD" build > "$out/build.log" 2>&1 &&
  xcodebuild "${common[@]}" build-for-testing >> "$out/build.log" 2>&1 || { echo "build failed: $out/build.log"; exit 2; }
fi

bundled=$DD/Build/Products/Debug-iphonesimulator/LoopUITests-Runner.app/PlugIns/LoopUITests.xctest/Features
diff -rq "$ws/Loop/LoopUITests/Features" "$bundled" > /dev/null ||
  { echo "the test bundle's feature files differ from Loop/LoopUITests/Features; rebuild (BUILD=1)"; exit 2; }

python3 "$ws/Scripts/regression/uitest-host.py" "$UDID" "$APP" "$PORT" 2> "$out/host.log" &
host=$!
trap 'kill $host 2>/dev/null' EXIT

TEST_RUNNER_bundleIdentifier=$(defaults read "$APP/Info" CFBundleIdentifier) \
TEST_RUNNER_uitestHostPort=$PORT TEST_RUNNER_tags=$tags \
  "$ws/Scripts/regression/bounded.sh" "$UDID" \
  xcodebuild "${common[@]}" -resultBundlePath "$out/ui.xcresult" test-without-building > "$out/ui.log" 2>&1
status=$?

python3 "$ws/Scripts/regression/ui-summary.py" "$out/ui.log" | tee "$out/summary.txt"
grep '^STOPPED:' "$out/ui.log" | tee -a "$out/summary.txt"
exit $status
