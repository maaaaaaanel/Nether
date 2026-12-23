#!/bin/bash
# Builds for CI. Nothing here signs anything.
#   xcode.sh resolve
#   xcode.sh build <scheme> <sdk> <arch>
set -uo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
build="${BUILD_DIR:-$root/build}"
resolved="$root/Nether.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
mkdir -p "$build/logs"
cd "$root"

common=(-project Nether.xcodeproj -clonedSourcePackagesDirPath "$build/packages")

# Prints every distinct error of a log, so one run shows all of them.
report_errors() {
    echo "::group::Errors in $1"
    grep -E "(error:|fatal error|Undefined symbols|ld: |\*\* .* FAILED)" "$1" | sort -u | head -200
    echo "::endgroup::"
    tail -40 "$1"
}

case "${1:-}" in
resolve)
    xcodebuild -version
    log="$build/logs/resolve.log"
    if ! xcodebuild -resolvePackageDependencies "${common[@]}" -scheme "Nether" > "$log" 2>&1; then
        report_errors "$log"
        exit 1
    fi
    sed -n '/Resolved source packages/,$p' "$log"
    cp "$resolved" "$build/logs/Package.resolved"
    # The same pins everywhere: this checkout, CI and the MacBook.
    python3 Scripts/check_project.py
    ;;
build)
    scheme="$2" sdk="$3" arch="$4"
    case "$sdk" in
    iphonesimulator) platform="iOS Simulator" ;;
    iphoneos) platform="iOS" ;;
    appletvsimulator) platform="tvOS Simulator" ;;
    appletvos) platform="tvOS" ;;
    *) echo "Unknown SDK $sdk"; exit 2 ;;
    esac
    # Keep going after the first error, so one paid run shows all of them.
    defaults write com.apple.dt.Xcode IDEBuildingContinueBuildingAfterErrors -bool YES

    log="$build/logs/$scheme-$sdk-$arch.log"
    start=$SECONDS
    xcodebuild build "${common[@]}" -scheme "$scheme" -configuration Debug \
        -destination "generic/platform=$platform" -derivedDataPath "$build/derived" \
        -onlyUsePackageVersionsFromResolvedFile \
        ARCHS="$arch" CODE_SIGNING_ALLOWED=NO \
        COMPILATION_CACHE_ENABLE_CACHING=YES COMPILATION_CACHE_CAS_PATH="$build/compile-cache" \
        > "$log" 2>&1
    status=$?
    echo "$scheme for $sdk ($arch): exit $status after $((SECONDS - start)) s"
    if [ $status -ne 0 ]; then
        report_errors "$log"
        exit $status
    fi
    echo "::group::Warnings in our own code"
    grep -E "$root/(App|Packages)/.*warning:" "$log" | sort -u
    echo "::endgroup::"

    app="$build/derived/Build/Products/Debug-$sdk/$scheme.app"
    if [ "$scheme" != "Nether TV Preview" ]; then
        Scripts/ci/check-engine.sh "$app" "$arch"
    fi
    ;;
*)
    echo "Usage: xcode.sh resolve | build <scheme> <sdk> <arch>"
    exit 2
    ;;
esac
