#!/bin/bash
# Runs the built app in a Simulator with sample data, checks the engine's report and takes screenshots.
#   screenshots.sh iphone|ipad|appletv
set -uo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
build="${BUILD_DIR:-$root/build}"
kind="$1"
products="$build/derived/Build/Products"
bundle_id="com.example.nether"
mkdir -p "$build/screenshots" "$build/logs"

case "$kind" in
iphone) app="$products/Debug-iphonesimulator/Nether.app" ;;
ipad) app="$products/Debug-iphonesimulator/Nether.app" ;;
appletv) app="$products/Debug-appletvsimulator/Nether TV.app" ;;
*) echo "Usage: screenshots.sh iphone|ipad|appletv"; exit 2 ;;
esac

device="$(python3 "$root/Scripts/ci/pick_simulator.py" "$kind")" || exit 1
udid="${device%% *}"
echo "Using ${device#* }"

xcrun simctl boot "$udid" || exit 1
trap 'xcrun simctl shutdown "$udid"' EXIT
xcrun simctl bootstatus "$udid" -b > /dev/null || exit 1
[ "$kind" = appletv ] || xcrun simctl status_bar "$udid" override --time 9:41 --batteryState charged --batteryLevel 100
xcrun simctl install "$udid" "$app" || exit 1

for tab in home library settings; do
    if ! xcrun simctl launch --terminate-running-process "$udid" "$bundle_id" \
        --sample-data --write-engine-report --tab "$tab"; then
        echo "The app did not launch"
        exit 1
    fi
    # The first launch on a new Simulator is slow.
    if [ "$tab" = home ]; then sleep 20; else sleep 6; fi
    # Captured first: `| grep -q` would close the pipe early, and pipefail would report that as a crash.
    running="$(xcrun simctl spawn "$udid" launchctl list)"
    if ! grep -qE "^[0-9]+.*$bundle_id" <<< "$running"; then
        echo "The app is no longer running: it crashed on the $tab tab"
        find ~/Library/Logs/DiagnosticReports -name 'Nether*' -exec cp {} "$build/logs/" \;
        exit 1
    fi
    xcrun simctl io "$udid" screenshot "$build/screenshots/$kind-$tab.png" || exit 1
done

container="$(xcrun simctl get_app_container "$udid" "$bundle_id" data)" || exit 1
cp "$container/Library/Caches/engine-report.json" "$build/logs/engine-report-$kind.json" || exit 1
python3 "$root/Scripts/ci/check_engine_report.py" "$build/logs/engine-report-$kind.json"
