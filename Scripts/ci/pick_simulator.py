"""Prints "<udid> <name> <runtime>" of the best installed Simulator for iphone, ipad or appletv."""

import json
import re
import subprocess
import sys

WANTED = {
    "iphone": ("iOS", ["iPhone 18 Pro", "iPhone 17 Pro", "iPhone 17"]),
    "ipad": ("iOS", ["iPad Pro 13-inch (M5)", "iPad Pro 13-inch (M4)"]),
    "appletv": ("tvOS", ["Apple TV 4K (4th generation)", "Apple TV 4K (3rd generation)"]),
}

system, names = WANTED[sys.argv[1]]
listing = subprocess.run(
    ["xcrun", "simctl", "list", "devices", "available", "--json"], check=True, capture_output=True, text=True
)
found = []
for runtime, devices in json.loads(listing.stdout)["devices"].items():
    match = re.search(rf"\.{system}-(\d+)-(\d+)", runtime)
    if not match:
        continue
    version = tuple(map(int, match.groups()))
    for device in devices:
        if device["name"] in names:
            found.append((version, -names.index(device["name"]), device["udid"], device["name"]))
if not found:
    sys.exit(f"No Simulator found for {sys.argv[1]}")
version, _, udid, name = max(found)
print(udid, name, f"({system} {version[0]}.{version[1]})")
