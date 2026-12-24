#!/usr/bin/env python3
"""Turns a checkout into Nether for a build: name, bundle ID, signing team, entitlements and wording.

Rivulet's own files stay as they are in git, so its updates merge without conflicts. Run this on a throwaway checkout
(CI does), never commit what it changes. It stops when something it expects has moved, usually after an upstream merge.

The bundle ID and team come from NETHER_BUNDLE_ID and NETHER_TEAM_ID, or the git-ignored Nether.local.json
(see Nether.example.json). Without them the app gets a placeholder ID and no team, which is enough for an unsigned build.
"""
import datetime
import json
import os
import pathlib
import plistlib
import re
import sys

import language

root = pathlib.Path(__file__).resolve().parents[2]
local = root / "Nether.local.json"
settings = json.loads(local.read_text()) if local.exists() else {}
bundle_id = os.environ.get("NETHER_BUNDLE_ID") or settings.get("bundleID") or "local.nether.app"
team = os.environ.get("NETHER_TEAM_ID") or settings.get("teamID") or ""
if not re.fullmatch(r"[A-Za-z0-9.-]+", bundle_id) or not re.fullmatch(r"[A-Z0-9]{10}|", team):
    sys.exit("The bundle ID or team ID is not in the right form")


def replace(path, pattern, new, count):
    file = root / path
    text, found = re.subn(pattern, lambda match: match.expand(new), file.read_text(), flags=re.S | re.M)
    if found != count:
        sys.exit(f"{path}: expected {count} of {pattern!r}, found {found}. Upstream changed it: update Scripts/nether/apply.py")
    file.write_text(text)


def plist(path, change):
    file = root / path
    with file.open("rb") as stream:
        data = plistlib.load(stream)
    change(data)
    with file.open("wb") as stream:
        plistlib.dump(data, stream, sort_keys=False)


# The project
project = "Rivulet.xcodeproj/project.pbxproj"
replace(project, r"PRODUCT_BUNDLE_IDENTIFIER = com\.gstudios\.rivulet(\.\w+)?;", rf"PRODUCT_BUNDLE_IDENTIFIER = {bundle_id}\1;", 10)
replace(project, r"INFOPLIST_KEY_CFBundleDisplayName = Rivulet;", "INFOPLIST_KEY_CFBundleDisplayName = Nether;", 4)
# A new build number each time. With the same one, tvOS keeps showing an older build's icon and launch picture.
# Not a plain number on purpose: Rivulet's release notes, which describe its own builds, then stay closed.
now = datetime.datetime.now(datetime.timezone.utc)
replace(project, r"CURRENT_PROJECT_VERSION = \d+;", f"CURRENT_PROJECT_VERSION = {now:%y%m%d}.{now.hour * 100 + now.minute};", 12)
text = (root / project).read_text()
(root / project).write_text(re.sub(r"DEVELOPMENT_TEAM = \w+;", f'DEVELOPMENT_TEAM = "{team}";', text))
# The speech model extension serves files only the author hosts; the script uploads symbols to the author's server.
for item, uses in {"C400000E000000000000000E": "PBXTargetDependency",
                   "C40000050000000000000005": "Embed ExtensionKit Extensions",
                   "F14974A8D7DB440F9A22ACBF": "Upload dSYMs to Sentry"}.items():
    replace(project, rf"^\t\t\t\t{item} /\* {uses} \*/,\n", "", 1)

# Capabilities: iCloud and, on Apple TV, the app group that feeds the Top Shelf, both under Nether's own names.
# Left out: App Attest (the author's servers), CarPlay (Apple grants it per account on request) and Apple TV users.
group, container = f"group.{bundle_id}", f"iCloud.{bundle_id}.sync"


def capabilities(data):
    for key in ("com.apple.developer.user-management", "com.apple.developer.devicecheck.appattest-environment", "com.apple.developer.carplay-video"):
        data.pop(key, None)
    if "com.apple.security.application-groups" in data:
        data["com.apple.security.application-groups"] = [group]
    if "com.apple.developer.icloud-container-identifiers" in data:
        data["com.apple.developer.icloud-container-identifiers"] = [container]


for path in ("Rivulet/Rivulet.entitlements", "RivuletiOS/RivuletiOS.entitlements", "TopShelfExtension/TopShelfExtension.entitlements"):
    plist(path, capabilities)
for path in ("Rivulet/Services/Cache/TopShelfCache.swift", "TopShelfExtension/TopShelfCache.swift"):
    replace(path, r'"group\.com\.bain\.Rivulet"', f'"{group}"', 1)
replace("RivuletCore/Sync/AccountVault.swift", r'"iCloud\.com\.gstudios\.rivulet\.sync"', f'"{container}"', 1)


def tv(data):
    for key in ("BAAppGroupID", "BAHasManagedAssetPacks", "BAUsesAppleHosting"):
        del data[key]
    data["NSLocalNetworkUsageDescription"] = data["NSLocalNetworkUsageDescription"].replace("Rivulet", "Nether")


def phone(data):
    del data["UIApplicationSceneManifest"]["UISceneConfigurations"]["CPTemplateApplicationSceneSessionRoleApplication"]
    data["CFBundleDisplayName"] = "Nether"
    # Settings > Apps > Nether > Language, also on a device with a single language.
    data["UIPrefersShowingLanguageSettings"] = True
    data["NSLocalNetworkUsageDescription"] = data["NSLocalNetworkUsageDescription"].replace("Rivulet", "Nether")
    data["BGTaskSchedulerPermittedIdentifiers"] = [f"{bundle_id}.downloads.activity.*"]


plist("Rivulet/Info.plist", tv)
plist("RivuletiOS/Info.plist", phone)
replace("RivuletiOS/Downloads/IOSDownloadActivity.swift", r'"com\.gstudios\.rivulet\.downloads\.activity"', f'"{bundle_id}.downloads.activity"', 1)

# European Portuguese, before the wording so that it says Nether too.
replace(project, r'^(\t+)ru,$', rf'\1"{language.LANGUAGE}",\n\1ru,', 1)
language.merge()

# Wording. The code keeps Rivulet's English text as the key; the catalogs say what is shown. These stay about Rivulet.
KEEP = ("Rivulet is free and open source", "Your tip helps", "Release notes for every version", "Rivulet's license")
renamed = 0
for path in ("Rivulet", "RivuletiOS"):
    for name in ("Localizable", "InfoPlist"):
        file = root / path / f"{name}.xcstrings"
        catalog = json.loads(file.read_text())
        for key, entry in catalog["strings"].items():
            if key.startswith(KEEP):
                continue
            if "Rivulet" in key:
                entry.setdefault("localizations", {}).setdefault("en", {"stringUnit": {"state": "translated", "value": key}})
                renamed += 1
            if "localizations" in entry:
                entry["localizations"] = json.loads(json.dumps(entry["localizations"]).replace("Rivulet", "Nether"))
        file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2))
if renamed < 30:
    sys.exit(f"Only {renamed} texts mention Rivulet: the string catalogs changed, look at them")

secrets = root / "RivuletCore/Config/Secrets.swift"
secrets.write_text('enum Secrets {\n    static let sentryDSN = ""\n}\n')
print(f"This checkout now builds Nether ({renamed} texts renamed, {'with' if team else 'no'} signing team)")
