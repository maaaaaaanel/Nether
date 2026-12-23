#!/bin/bash
# Proves from the built app that AetherEngine's optional components are compiled in.
#   check-engine.sh <app> <arch>
# AetherEngine compiles each of these types only when its trait is on.
set -uo pipefail

app="$1" arch="$2"
symbols="$(mktemp)"
trap 'rm -f "$symbols"' EXIT

# A debug build keeps the code in <name>.debug.dylib beside a small launcher.
for binary in "$app"/"$(basename "$app" .app)" "$app"/*.dylib; do
    [ -f "$binary" ] && nm -arch "$arch" "$binary" >> "$symbols" 2>/dev/null
done

status=0
check() {
    local count
    count=$(grep -c "$2" "$symbols")
    if [ "$count" -gt 0 ]; then
        echo "OK       $1: $count symbols match $2"
    else
        echo "MISSING  $1: no symbol matches $2"
        status=1
    fi
}
check DualLayerDolbyVision DoviFelComposer
check TrueHDObjectAudio TrueHDObjectAudioDecoder
check "TrueHDObjectAudio (LibTrueHD linked)" " [Tt] _truehd_atmos_"
# PlayerEngine/Package.swift leaves DTS:X out before Xcode 27.
xcode="$(xcodebuild -version | sed -nE 's/^Xcode ([0-9]+).*/\1/p')"
if [ "$xcode" -ge 27 ]; then
    check DTSXObjectAudio DTSXObjectAudioDecoder
else
    echo "LEFT OUT DTSXObjectAudio: it does not compile with Xcode $xcode"
fi

for name in avcodec avformat avutil; do
    if [ -d "$app/Frameworks/AetherLib$name.framework" ]; then
        echo "OK       AetherLib$name.framework is embedded"
    else
        echo "MISSING  AetherLib$name.framework"
        status=1
    fi
done
exit $status
