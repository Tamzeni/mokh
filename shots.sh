#!/bin/sh
# Simulator screenshots of Mokh. Needs a Debug build installed on the simulator: the launch options
# used here (-open, -level, -roundSeconds, -demoData, -statsTab) are compiled out of Release builds.
# The simulator is $SIM (default "iPhone 18 Pro").
#
# Debug aid (default): every game mid-round at a given level, then Home and Stats.
#   ./shots.sh <out-dir> [level] [seconds-into-round]
#
# Store mode: Home, Stats and the chosen games at full resolution, status bar 9:41 with a full
# battery, demo data, opaque PNGs ready for App Store Connect (see docs/app-store/screenshots.md).
#   SIM="iPhone 18 Pro Max" ./shots.sh --store <out-dir> [gameID ...]
#   LEVEL (default 6) sets the games' level, WAIT (default 6) the seconds before each capture.
set -e
dev=${SIM:-iPhone 18 Pro}
app=com.tamzeni.mokh

launch() {
  xcrun simctl terminate "$dev" "$app" >/dev/null 2>&1 || true
  xcrun simctl launch "$dev" "$app" "$@" >/dev/null
}

if [ "${1:-}" != "--store" ]; then
  out=${1:?out dir}; level=${2:-1}; wait=${3:-4}
  mkdir -p "$out"
  ids=$(grep -o '\.[a-zA-Z]*,' Mokh/Core/Catalog.swift | tr -d '.,')
  for id in $ids; do
    launch -open "$id" -level "$level" -roundSeconds 30
    sleep $((wait + 3))
    xcrun simctl io "$dev" screenshot "$out/$id.png" >/dev/null 2>&1
  done
  for tab in home stats; do
    if [ $tab = stats ]; then launch -demoData -statsTab; else launch -demoData; fi
    sleep $((wait + 3))
    xcrun simctl io "$dev" screenshot "$out/_$tab.png" >/dev/null 2>&1
  done
  xcrun simctl terminate "$dev" "$app" >/dev/null 2>&1 || true
  exit 0
fi

shift
out=${1:?out dir}; shift
[ $# -gt 0 ] || set -- ricochet pourOver sumDrop crossroads gridRecall inkClash
level=${LEVEL:-6}; wait=${WAIT:-6}
mkdir -p "$out"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"; xcrun simctl status_bar "$dev" clear >/dev/null 2>&1 || true' EXIT

xcrun simctl bootstatus "$dev" -b >/dev/null
xcrun simctl status_bar "$dev" override --time 9:41 --batteryState charged --batteryLevel 100 \
  --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4 --dataNetwork wifi --operatorName ''

# Capture, then flatten: App Store Connect rejects alpha, and a JPEG round trip at top quality drops it.
shot() {
  xcrun simctl io "$dev" screenshot --type=png --mask=ignored "$tmp/raw.png" >/dev/null 2>&1
  sips -s format jpeg -s formatOptions 100 "$tmp/raw.png" --out "$tmp/flat.jpg" >/dev/null
  sips -s format png "$tmp/flat.jpg" --out "$out/$1.png" >/dev/null
  size=$(sips -g pixelWidth -g pixelHeight "$out/$1.png" | awk '/pixelWidth/{w=$2} /pixelHeight/{h=$2} END{print w "x" h}')
  alpha=$(sips -g hasAlpha "$out/$1.png" | awk '/hasAlpha/{print $2}')
  [ "$alpha" = no ] || { echo "error: $out/$1.png still has an alpha channel" >&2; exit 1; }
  case $size in
    1320x2868|1290x2796|1260x2736|1206x2622|1179x2556|1284x2778|1242x2688|2064x2752|2048x2732) ;;
    *) echo "warning: $out/$1.png is $size, not an accepted iPhone or 13-inch iPad screenshot size" >&2 ;;
  esac
  echo "$out/$1.png $size"
}

launch -demoData
sleep "$wait"; shot home
launch -demoData -statsTab
sleep "$wait"; shot stats
for id in "$@"; do
  launch -demoData -open "$id" -level "$level" -roundSeconds 60
  sleep "$wait"; shot "$id"
done
xcrun simctl terminate "$dev" "$app" >/dev/null 2>&1 || true
