#!/bin/bash
# Builds one app unsigned and proves the engine parts are in it: build.sh tvos | ios [package]
# "package" also leaves Nether-<platform>.ipa for sideloading, without extensions: a free Apple ID cannot sign them all.
# Used by Codemagic. GitHub's nether.yml runs the same steps. The app must never be made public.
set -euo pipefail
cd "$(dirname "$0")/../.."

case "${1:-}" in
  tvos) scheme="Rivulet"; platform="tvOS"; sdk="appletvos" ;;
  ios) scheme="Rivulet iOS"; platform="iOS"; sdk="iphoneos" ;;
  *) echo "Usage: build.sh tvos | ios [package]"; exit 2 ;;
esac

version="$(xcodebuild -version)"
echo "$version"
[ "${version%%$'\n'*}" = "Xcode $(cat .xcode-version)" ] || { echo "This needs Xcode $(cat .xcode-version)"; exit 1; }
defaults write com.apple.dt.Xcode IDEBuildingContinueBuildingAfterErrors -bool YES

python3 Scripts/nether/apply.py
xcodebuild -resolvePackageDependencies -project Rivulet.xcodeproj -scheme "$scheme" \
  -clonedSourcePackagesDirPath SourcePackages | sed -n '/Resolved source packages/,$p'
python3 Scripts/nether/check_fork.py

status=0
xcodebuild build -project Rivulet.xcodeproj -scheme "$scheme" -configuration Release \
  -destination "generic/platform=$platform" -derivedDataPath build \
  -clonedSourcePackagesDirPath SourcePackages CODE_SIGNING_ALLOWED=NO > build.log 2>&1 || status=$?
if [ "$status" -ne 0 ]; then
  grep -E "error:|Undefined symbols|ld: |FAILED" build.log | sort -u | head -200 || true
fi
tail -30 build.log
[ "$status" -eq 0 ] || exit "$status"

app="$(find "build/Build/Products/Release-$sdk" -maxdepth 1 -name 'Rivulet*.app' | head -1)"
echo "Checking $app"
Scripts/nether/check-engine.sh "$app"

if [ "${2:-}" = package ]; then
  rm -rf package && mkdir -p package/Payload
  ditto "$app" package/Payload/Nether.app
  rm -rf package/Payload/Nether.app/PlugIns package/Payload/Nether.app/Extensions
  (cd package && zip -qry "../Nether-$platform.ipa" Payload)
  unzip -tq "Nether-$platform.ipa"
  ls -lh "Nether-$platform.ipa"
fi
