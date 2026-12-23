#!/bin/bash
# Writes Config/Local.xcconfig with your signing team and bundle ID. Run it on the Mac:
#   bash Scripts/setup-signing.sh
# Works with the bash and openssl that come with macOS.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
target="$root/Config/Local.xcconfig"

if [ -f "$target" ]; then
    echo "Config/Local.xcconfig already exists:"
    cat "$target"
    echo "Delete it first if you want to start again."
    exit 0
fi

# Every "Apple Development" certificate names its team in the OU field.
subjects=""
pem=""
while IFS= read -r line; do
    pem="$pem$line"$'\n'
    if [ "$line" = "-----END CERTIFICATE-----" ]; then
        subjects="$subjects$(printf '%s' "$pem" | openssl x509 -noout -subject)"$'\n'
        pem=""
    fi
done < <(security find-certificate -a -c "Apple Development" -p 2>/dev/null)
teams="$(printf '%s' "$subjects" | sed -nE 's/.*OU ?= ?([A-Z0-9]{10}).*/\1/p' | sort -u)"

if [ -z "$teams" ]; then
    echo "No Apple Development certificate found on this Mac."
    echo "In Xcode: Settings > Accounts > your Apple ID > Manage Certificates > + > Apple Development."
    echo "Then run this script again."
    exit 1
fi
if [ "$(printf '%s\n' "$teams" | wc -l)" -gt 1 ]; then
    echo "More than one team found:"
    printf '%s\n' "$teams"
    read -r -p "Type the one to use: " team
else
    team="$teams"
fi

echo "The bundle ID is the app's unique name, for example com.yourname.nether."
read -r -p "Bundle ID: " bundle
if ! printf '%s' "$bundle" | grep -Eq '^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$'; then
    echo "Use only letters, digits, hyphens and dots, with at least one dot."
    exit 1
fi

printf 'DEVELOPMENT_TEAM = %s\nNETHER_BUNDLE_ID = %s\n' "$team" "$bundle" > "$target"
echo "Wrote Config/Local.xcconfig. In Xcode, wait a few seconds or reopen the project."
