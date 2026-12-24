#!/bin/bash
# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
# testflight.sh build <scheme> <platform>: turns this throwaway checkout into Nether and archives it, unsigned.
# testflight.sh upload <platform>: signs the archive for the App Store Connect team and sends it, for internal testers only.
# The logs are public: they must never show a name, a key or a team.
set -euo pipefail
cd "$(dirname "$0")/../.."
archive=build/Nether.xcarchive

errors() {
  grep -E "error:|Undefined symbols|ld: |FAILED" "$1" | sort -u | head -100 |
    sed -E 's/((Apple|iPhone|iOS|Mac) (Distribution|Development|Developer)): [^"(]*/\1: (name hidden) /g' || true
}

build() {
  xcodebuild -version
  defaults write com.apple.dt.Xcode IDEBuildingContinueBuildingAfterErrors -bool YES
  python3 Scripts/nether/apply.py
  xcodebuild -resolvePackageDependencies -project Rivulet.xcodeproj -scheme "$1" \
    -clonedSourcePackagesDirPath SourcePackages > resolve.log 2>&1 || { errors resolve.log; exit 1; }
  python3 Scripts/nether/check_fork.py

  # Unsigned: signing while building needs a development certificate and a registered device on the account.
  xcodebuild archive -project Rivulet.xcodeproj -scheme "$1" -configuration Release \
    -destination "generic/platform=$2" -archivePath "$archive" -derivedDataPath build/data \
    -clonedSourcePackagesDirPath SourcePackages CODE_SIGNING_ALLOWED=NO > build.log 2>&1 || { errors build.log; exit 1; }

  app="$(find "$archive/Products/Applications" -maxdepth 1 -name '*.app')"
  # The upload takes the app's capabilities from its signature, so give it a placeholder one that has them.
  python3 Scripts/nether/testflight_sign.py "$app"
  ls "$archive/dSYMs"
  Scripts/nether/check-engine.sh "$app" "$archive/dSYMs"
}

upload() {
  key="$(mktemp -d)/AuthKey.p8"
  trap 'rm -f "$key"' EXIT
  (umask 077 && printf '%s\n' "$ASC_KEY" > "$key")
  cat > build/export.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key><string>app-store-connect</string>
	<key>destination</key><string>upload</string>
	<key>signingStyle</key><string>automatic</string>
	<key>teamID</key><string>$NETHER_TEAM_ID</string>
	<key>iCloudContainerEnvironment</key><string>Production</string>
	<key>manageAppVersionAndBuildNumber</key><false/>
	<key>testFlightInternalTestingOnly</key><true/>
</dict>
</plist>
PLIST
  if ! xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist build/export.plist -exportPath build/export \
    -allowProvisioningUpdates -authenticationKeyPath "$key" -authenticationKeyID "$ASC_KEY_ID" \
    -authenticationKeyIssuerID "$ASC_ISSUER_ID" > upload.log 2>&1; then
    errors upload.log
    echo "::error::Apple did not accept the $1 app. The lines above say why"
    exit 1
  fi
  echo "::notice::Sent the $1 app to Apple. TestFlight shows it once Apple has processed it, usually within an hour"
}

case "${1:-}" in
  build) build "$2" "$3" ;;
  upload) upload "$2" ;;
  *) echo "Usage: testflight.sh build <scheme> <platform> | upload <platform>"; exit 2 ;;
esac
