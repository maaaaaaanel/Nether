#!/bin/bash
# Proves from the built app that AetherEngine's optional parts are compiled in, and that Nether's language files are:
# check-engine.sh <app> [folder of dSYMs]. An archive takes the symbols out of the app and keeps them in the dSYMs of the same build.
set -uo pipefail
app="$1"
symbols="$(mktemp)"
trap 'rm -f "$symbols"' EXIT
for binary in "$app/$(basename "$app" .app)" "$app"/*.dylib ${2:+"$2"/*.dSYM/Contents/Resources/DWARF/*}; do
    [ -f "$binary" ] && nm -arch arm64 "$binary" >> "$symbols" 2> /dev/null
done
status=0
check() {
    local count
    count=$(grep -c "$2" "$symbols")
    if [ "$count" -gt 0 ]; then
        echo "OK       $1: $count symbols"
    else
        echo "MISSING  $1: no symbol matches $2"
        status=1
    fi
}
check DualLayerDolbyVision DoviFelComposer
check TrueHDObjectAudio TrueHDObjectAudioDecoder
check DTSXObjectAudio DTSXObjectAudioDecoder
# The Portuguese texts and, on Apple TV, Nether's page in the system's Settings.
has() {
    if [ -s "$app/$1" ]; then echo "OK       $1"; else echo "MISSING  $1"; status=1; fi
}
has pt-PT.lproj/Localizable.strings
if /usr/libexec/PlistBuddy -c "Print :CFBundleSupportedPlatforms" "$app/Info.plist" | grep -q AppleTV; then
    has Settings.bundle/Root.plist
    has Settings.bundle/pt-PT.lproj/Root.strings
fi
exit $status
