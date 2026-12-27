#!/bin/bash
# Runs a test command with a time limit and a free-disk floor. XCUITest records the simulator's screen into
# one file that grows until the run ends, so a hung run can otherwise fill the disk.
#
# usage: bounded.sh <simulator-udid> <command...>
# env:   MAX_MINUTES (default 360), MIN_FREE_GB (default 40), CHECK_SECONDS (default 30)
# exit:  the command's status, or 124 when it was stopped or not started; the reason goes to stderr.
set -u
udid=$1; shift
max=$(( ${MAX_MINUTES:-360} * 60 )); floor=${MIN_FREE_GB:-40}; every=${CHECK_SECONDS:-30}
free_gb() { df -g "$HOME" | awk 'NR==2 { print $4 }'; }

free=$(free_gb)
(( free >= floor )) || { echo "STOPPED: not started, ${free} GB free is under the ${floor} GB floor" >&2; exit 124; }

"$@" &
pid=$!
stop() {
  kill -TERM $pid 2>/dev/null
  for _ in $(seq 30); do kill -0 $pid 2>/dev/null || break; sleep 1; done
  kill -KILL $pid 2>/dev/null
  xcrun simctl shutdown "$udid" 2>/dev/null   # ends the test runner and its recording
}
trap 'stop; exit 130' INT TERM HUP

SECONDS=0; next=$every
while kill -0 $pid 2>/dev/null; do
  sleep 1
  (( SECONDS >= next || SECONDS >= max )) || continue
  next=$(( SECONDS + every )); reason=
  free=$(free_gb)
  (( SECONDS >= max )) && reason="ran past $(( max / 60 )) minutes"
  (( free < floor )) && reason="${free} GB free is under the ${floor} GB floor"
  if [ -n "$reason" ] && kill -0 $pid 2>/dev/null; then
    stop
    echo "STOPPED: $reason" >&2
    exit 124
  fi
done
wait $pid
