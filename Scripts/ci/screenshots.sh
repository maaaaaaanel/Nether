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

container="$(xcrun simctl get_app_container "$udid" "$bundle_id" data)" || exit 1
report="$container/Library/Caches/engine-report.json"

is_running() {
    # Captured first: `| grep -q` would close the pipe early, and pipefail would report that as a crash.
    local jobs
    jobs="$(xcrun simctl spawn "$udid" launchctl list)"
    grep -qE "^[0-9]+.*$bundle_id" <<< "$jobs"
}

# Launches one tab and waits until the app reports that it is on screen.
show() {
    xcrun simctl terminate "$udid" "$bundle_id" 2> /dev/null
    rm -f "$report"
    # Apple TV goes back to its Home Screen first, and a launch during that animation can stay in the background.
    sleep 4
    xcrun simctl launch "$udid" "$bundle_id" --sample-data --write-engine-report --tab "$1" || return 1
    for _ in $(seq 1 30); do
        [ -f "$report" ] && return 0
        sleep 1
    done
    return 1
}

for tab in home library settings; do
    if ! show "$tab"; then
        echo "The $tab tab did not come on screen, trying once more"
        xcrun simctl io "$udid" screenshot "$build/logs/$kind-$tab-not-shown.png"
        if ! show "$tab"; then
            echo "FAILED: the $tab tab did not come on screen"
            find ~/Library/Logs/DiagnosticReports -name 'Nether*' -exec cp {} "$build/logs/" \;
            exit 1
        fi
    fi
    # Let the opening animation finish.
    sleep 4
    xcrun simctl io "$udid" screenshot "$build/screenshots/$kind-$tab.png" || exit 1
    if ! is_running; then
        echo "FAILED: the app crashed on the $tab tab"
        find ~/Library/Logs/DiagnosticReports -name 'Nether*' -exec cp {} "$build/logs/" \;
        exit 1
    fi
    echo "OK: $tab was on screen"
done

cp "$report" "$build/logs/engine-report-$kind.json" || exit 1
python3 "$root/Scripts/ci/check_engine_report.py" "$build/logs/engine-report-$kind.json"
