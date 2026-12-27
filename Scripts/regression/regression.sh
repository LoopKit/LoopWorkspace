#!/bin/zsh
# Full regression run: every unit test target, then the LoopUITests scenarios, then one short report.
#
# usage: regression.sh [out-dir]          default out-dir: ~/dev/loopdev-test-runs/regression-<date>
# env:   SKIP_UNIT=1, SKIP_UI=1, UI_TAGS=<tags>; run-unit.sh and run-ui.sh read their own env too.
# exit:  0 when nothing regressed against unit-baseline.json and ui-known-failures.txt, 1 otherwise.
set -u
HERE=${0:A:h}
WS=${HERE:h:h}
OUT=${1:-$HOME/dev/loopdev-test-runs/regression-$(date +%Y%m%d-%H%M)}
mkdir -p "$OUT"
regressed=0

if [[ ${SKIP_UNIT:-0} != 1 ]]; then
  "$HERE/run-unit.sh" "$OUT/unit" > /dev/null || regressed=1
fi
if [[ ${SKIP_UI:-0} != 1 ]]; then
  "$HERE/run-ui.sh" "$OUT/ui" "${UI_TAGS:-}" > /dev/null
  [[ -s "$OUT/ui/summary.txt" ]] || { echo "UI run produced no summary: $OUT/ui" > "$OUT/ui/summary.txt"; regressed=1; }
fi

{
  echo "Regression run $(date '+%Y-%m-%d %H:%M')  LoopWorkspace $(git -C "$WS" rev-parse --short HEAD) ($(git -C "$WS" rev-parse --abbrev-ref HEAD))"
  # Submodules checked out at something other than the commit LoopWorkspace records.
  git -C "$WS" submodule status | awk '/^[+U]/ { print "  " $2 " at " substr($1, 2, 9) " (not the recorded commit)" }'
  [[ -n $(git -C "$WS" status --porcelain --ignore-submodules=none | grep -v '^??') ]] && echo "  working tree has uncommitted changes"
  echo
  [[ -f "$OUT/unit/unit-summary.txt" ]] && cat "$OUT/unit/unit-summary.txt"
  if [[ -f "$OUT/ui/summary.txt" ]]; then
    known=$(grep -v '^#' "$HERE/ui-known-failures.txt" | cut -d'|' -f1 | sed 's/ *$//')
    grep '^scenarios:\|^STOPPED:' "$OUT/ui/summary.txt" | sed 's/^/UI    /'
    grep '^FAIL' "$OUT/ui/summary.txt" | while read -r line; do
      line=${line#FAIL  }
      key=$(echo "$line" | sed -E 's/^(.*)  at step.*/\1/')
      if echo "$known" | grep -qxF "$key"; then
        echo "KNOWN     $line  [$(grep -F "$key" "$HERE/ui-known-failures.txt" | cut -d'|' -f2- | sed 's/^ *//')]"
      else
        echo "NEW FAIL  $line"
      fi
    done
    echo "$known" | while read -r key; do
      [[ -n $key ]] && grep -qF "PASS  $key " "$OUT/ui/summary.txt" && echo "NOW PASS  $key (in ui-known-failures.txt)"
    done
  fi
  echo
  echo "Details: $OUT"
} > "$OUT/REPORT.txt"

grep -q '^NEW FAIL\|^MISSING\|STOPPED:' "$OUT/REPORT.txt" && regressed=1
cat "$OUT/REPORT.txt"
exit $regressed
