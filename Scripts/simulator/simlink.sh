#!/bin/sh
# Loop's phone and watch apps in a paired pair of Simulators, with SimLink injected so
# WatchConnectivity behaves as on devices and the link can be cut or slowed. See README.md.
#
#   simlink.sh build                    build SimLink for the iOS and watchOS Simulators
#   simlink.sh create                   create, pair and boot a phone and a watch Simulator
#   simlink.sh use <phone> <watch>      use an existing paired pair instead (UDIDs)
#   simlink.sh install <Products dir>   install Loop.app and its watch app from a build's Products folder
#   simlink.sh launch phone|watch       (re)launch an app with SimLink (and $IMPOSSIBLE_DYLIB) injected
#   simlink.sh down|up                  the phone out of the watch's reach, and back
#   simlink.sh slow <s> [large]         live messages (or only those over 2 KB) arrive <s> late
#   simlink.sh status                   the pair, the apps and the link
#   simlink.sh crown <points> [steps] [s]   turn the watch's crown; positive scrolls down
#   simlink.sh crown-to <value> <command>   turn it until <command> prints <value>
#
# Environment: SIMLINK_FILE (control file, default /tmp/simlink), SIMLINK_QUEUE (default
# /tmp/simlink-queue), SIMLINK_STATE (where the pair is remembered, default
# ~/Library/Caches/LoopSimLink), PHONE_TYPE, WATCH_TYPE, PHONE_RUNTIME, WATCH_RUNTIME (for create),
# IMPOSSIBLE_DYLIB and IMPOSSIBLE_DYLIB_WATCH (ImpossiBLE builds to inject beside SimLink),
# SIMCTL_CHILD_* (passed to the apps as usual).
set -eu
here=$(cd "$(dirname "$0")" && pwd)
state=${SIMLINK_STATE:-$HOME/Library/Caches/LoopSimLink}
LINK=${SIMLINK_FILE:-/tmp/simlink}
QUEUE=${SIMLINK_QUEUE:-/tmp/simlink-queue}
mkdir -p "$state"
[ -f "$state/pair" ] && . "$state/pair"
PHONE=${PHONE:-}; WATCH=${WATCH:-}; PHONE_ID=${PHONE_ID:-}; WATCH_ID=${WATCH_ID:-}

need_pair() {
	[ -n "$PHONE" ] && [ -n "$WATCH" ] || { echo "no Simulators: run 'simlink.sh create' or 'simlink.sh use <phone> <watch>'" >&2; exit 2; }
}
save() {
	printf 'PHONE=%s\nWATCH=%s\nPHONE_ID=%s\nWATCH_ID=%s\n' "$PHONE" "$WATCH" "$PHONE_ID" "$WATCH_ID" >"$state/pair"
}

build() {
	for t in "iphonesimulator arm64-apple-ios15.0-simulator ios" "watchsimulator arm64-apple-watchos10.0-simulator watch"; do
		set -- $t
		xcrun -sdk "$1" clang -dynamiclib -fobjc-arc -fmodules -target "$2" \
			-framework Foundation -framework WatchConnectivity -install_name @rpath/libSimLink.dylib \
			"$here/SimLink.m" -o "$state/libSimLink-$3.dylib"
		echo "built $state/libSimLink-$3.dylib"
	done
}

# The newest watchOS runtime, the iOS runtime of the same version (a pair needs them to match;
# the newest iOS otherwise), and a model of each that runtime supports, preferring an iPhone 17 Pro:
# some runtimes offer only a two-display iPhone, which breaks taps by position.
pick() {
	xcrun simctl list runtimes -j | python3 -c "
import json, sys
rs = [r for r in json.load(sys.stdin)['runtimes'] if r.get('isAvailable', True)]
w = [r for r in rs if r['platform'] == 'watchOS']
w = [r for r in w if r['identifier'] == '${WATCH_RUNTIME:-}'] or w
w = w[-1]
p = [r for r in rs if r['platform'] == 'iOS']
p = [r for r in p if r['identifier'] == '${PHONE_RUNTIME:-}'] or [r for r in p if r['version'] == w['version']] or p
p = p[-1]
def model(r, want, family):
    ts = [t['identifier'] for t in r['supportedDeviceTypes']]
    return next((t for t in want if t in ts), None) or next((t for t in ts if family in t and 'Duo' not in t), ts[0])
print(p['identifier'], model(p, ['${PHONE_TYPE:-}', 'com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro'], 'iPhone'),
      w['identifier'], model(w, ['${WATCH_TYPE:-}'], 'Apple-Watch'))
"
}

create() {
	set -- $(pick)
	PHONE=$(xcrun simctl create "Loop SimLink Phone" "$2" "$1")
	WATCH=$(xcrun simctl create "Loop SimLink Watch" "$4" "$3")
	xcrun simctl pair "$WATCH" "$PHONE" >/dev/null
	save
	# The phone fully up before the watch: booted together, the pair can stay "active, disconnected".
	xcrun simctl boot "$PHONE"; xcrun simctl bootstatus "$PHONE" -b >/dev/null; xcrun simctl boot "$WATCH"
	echo "phone $PHONE, watch $WATCH"
}

use() {
	PHONE=$1; WATCH=$2; save
	echo "phone $PHONE, watch $WATCH"
}

install() {
	need_pair
	app=$1/Debug-iphonesimulator/Loop.app
	[ -d "$app" ] || app=$1/Release-iphonesimulator/Loop.app
	[ -d "$app" ] || { echo "no Loop.app under $1/{Debug,Release}-iphonesimulator" >&2; exit 2; }
	watch=$app/Watch/WatchApp.app
	PHONE_ID=$(defaults read "$app/Info.plist" CFBundleIdentifier)
	WATCH_ID=$(defaults read "$watch/Info.plist" CFBundleIdentifier)
	save
	xcrun simctl install "$PHONE" "$app" && echo "phone: installed $PHONE_ID $(defaults read "$app/Info.plist" CFBundleVersion)"
	xcrun simctl install "$WATCH" "$watch" && echo "watch: installed $WATCH_ID"
}

launch() {
	need_pair
	[ -n "$PHONE_ID" ] || { echo "nothing installed: run 'simlink.sh install <Products dir>'" >&2; exit 2; }
	case "$1" in
	phone) dev=$PHONE; id=$PHONE_ID; lib=$state/libSimLink-ios.dylib; extra=${IMPOSSIBLE_DYLIB:-} ;;
	watch) dev=$WATCH; id=$WATCH_ID; lib=$state/libSimLink-watch.dylib; extra=${IMPOSSIBLE_DYLIB_WATCH:-} ;;
	*) echo "launch phone|watch" >&2; exit 2 ;;
	esac
	[ -f "$lib" ] || build
	xcrun simctl bootstatus "$dev" -b >/dev/null 2>&1 || true
	xcrun simctl terminate "$dev" "$id" 2>/dev/null || true
	SIMCTL_CHILD_DYLD_INSERT_LIBRARIES=${extra:+$extra:}$lib SIMCTL_CHILD_SIMLINK_FILE=$LINK SIMCTL_CHILD_SIMLINK_QUEUE=$QUEUE \
		xcrun simctl launch "$dev" "$id"
}

crown() { # points [steps] [seconds]
	need_pair
	[ "$here/crown.m" -ot "$state/crown" ] || clang -fobjc-arc -framework Foundation "$here/crown.m" -o "$state/crown"
	"$state/crown" "$WATCH" "$@"
}

# watchOS accelerates fast turns, so a value is reached as by hand: slow turns (30-point events,
# 0.1 s apart), each sized from how far the last one moved the value, and a read after each.
crown_to() { # value command
	i=0 rate=0 last=$1 pts=0
	while v=$(sh -c "$2"); [ "$v" != "$1" ]; do
		i=$((i + 1)); [ $i -gt 40 ] && { echo "crown-to: at $v, not $1" >&2; exit 1; }
		read -r rate pts steps <<-EOF
		$(python3 -c "
target, v, last, rate, pts = $1, $v, $last, $rate, $pts
if pts and v != last: rate = abs(v - last) / pts
p = min(max(abs(target - v) / rate * 0.8 if rate else 30, 30), 600)
print(rate, round(p if target > v else -p), max(1, round(p / 30)))")
		EOF
		last=$v
		crown "$pts" "$steps" "$(echo "$steps * 0.1" | bc)"
		pts=${pts#-}
		sleep 0.6
	done
	echo "crown: $v"
}

status() {
	echo "phone ${PHONE:-none} (${PHONE_ID:-no app}), watch ${WATCH:-none} (${WATCH_ID:-no app})"
	[ -n "$WATCH" ] && xcrun simctl list pairs | grep -A3 "$WATCH" | sed -n 's/.*(\(active, [a-z]*\)).*/pair: \1/p' | head -1
	echo "link: $(cat "$LINK" 2>/dev/null || echo up)"
}

case "${1:-}" in
build) build ;;
create) create ;;
use) [ $# -eq 3 ] || { echo "use <phone> <watch>" >&2; exit 2; }; use "$2" "$3" ;;
install) [ $# -eq 2 ] || { echo "install <Products dir>" >&2; exit 2; }; install "$2" ;;
launch) launch "${2:-}" ;;
down) echo down >"$LINK"; echo "link: down" ;;
up) rm -f "$LINK"; echo "link: up" ;;
slow) echo "slow ${2:-4}${3:+ $3}" >"$LINK"; echo "link: ${3:+large }live messages ${2:-4} s late" ;;
status) status ;;
crown) shift; [ $# -ge 1 ] || { echo "crown <points> [steps] [seconds]" >&2; exit 2; }; crown "$@" ;;
crown-to) [ $# -eq 3 ] || { echo "crown-to <value> <command>" >&2; exit 2; }; crown_to "$2" "$3" ;;
*) sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
