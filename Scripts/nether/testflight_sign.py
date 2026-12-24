#!/usr/bin/env python3
# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
"""Signs an unsigned app with a placeholder signature that carries its capabilities: testflight_sign.py <app>.

An upload signs the app again for real, with the capabilities it finds in the signature. Run after apply.py, on a Mac.
"""
import os
import pathlib
import plistlib
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parents[2]
team = os.environ.get("NETHER_TEAM_ID") or "ABCDE12345"
app = pathlib.Path(sys.argv[1])


def sign(item, entitlements=None):
    extra = []
    if entitlements:
        info = plistlib.loads((item / "Info.plist").read_bytes())
        text = (root / entitlements).read_text()
        for name, value in {"TeamIdentifierPrefix": f"{team}.", "CFBundleIdentifier": info["CFBundleIdentifier"],
                            "APPATTEST_ENVIRONMENT": "production"}.items():
            text = text.replace(f"$({name})", value)
        if "$(" in text:
            sys.exit(f"{entitlements} has a value this script does not know")
        data = {"application-identifier": f"{team}.{info['CFBundleIdentifier']}",
                "com.apple.developer.team-identifier": team, **plistlib.loads(text.encode())}
        file = root / "build" / f"{item.stem}.entitlements"
        file.write_bytes(plistlib.dumps(data))
        extra = ["--entitlements", str(file), "--generate-entitlement-der"]
        print(item.name, "carries", ", ".join(sorted(data)))
    subprocess.run(["codesign", "--force", "--sign", "-", "--timestamp=none", *extra, str(item)], check=True, capture_output=True)


for item in sorted([*app.glob("Frameworks/*.framework"), *app.glob("Frameworks/*.dylib"), *app.glob("*.dylib")]):
    sign(item)
for item in [*app.glob("PlugIns/*.appex"), *app.glob("Extensions/*.appex")]:
    sign(item, f"{item.stem}/{item.stem}.entitlements")
folder = "Rivulet" if app.stem == "Rivulet" else "RivuletiOS"
sign(app, f"{folder}/{folder}.entitlements")
subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=True)
print("Placeholder signature is valid")
