#!/bin/zsh
# Runs every unit test target in the LoopWorkspace scheme and compares the result with unit-baseline.json.
# usage: run-unit.sh <out-dir>
# env:   UDID (default: Test-unit), DERIVED_DATA (default: ~/dev/loopdev-test-dd-unit); bounded.sh reads MAX_MINUTES and MIN_FREE_GB
set -u
OUT=${1:?usage: run-unit.sh <out-dir>}
HERE=${0:A:h}
WS=${HERE:h:h}
UDID=${UDID:-$(cat ~/dev/loopdev-test-runs/Test-unit.udid)}
DD=${DERIVED_DATA:-$HOME/dev/loopdev-test-dd-unit}
mkdir -p "$OUT"
rm -rf "$OUT/unit.xcresult"

# A reused simulator can leave the LoopTests runner hanging before it connects; start from a clean one.
xcrun simctl shutdown "$UDID" 2>/dev/null
xcrun simctl erase "$UDID"
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b > /dev/null
"$HERE/bounded.sh" "$UDID" xcodebuild test -workspace "$WS/LoopWorkspace.xcworkspace" -scheme LoopWorkspace \
    -destination "id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$OUT/unit.xcresult" \
    > "$OUT/unit.log" 2>&1
echo "xcodebuild exit $?" >> "$OUT/unit.log"
xcrun simctl shutdown "$UDID" 2>/dev/null

python3 -I "$HERE/unit-summary.py" "$OUT/unit.xcresult" "$HERE/unit-baseline.json" | tee "$OUT/unit-summary.txt"
summary=$pipestatus[1]
if grep -q '^STOPPED:' "$OUT/unit.log"; then
  grep '^STOPPED:' "$OUT/unit.log" | tee -a "$OUT/unit-summary.txt"
  exit 1
fi
exit $summary
