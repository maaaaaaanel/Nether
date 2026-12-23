"""Checks that need no Apple tools: pins, traits, licence texts, and nothing personal committed."""

import json
import pathlib
import re
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parents[1]
problems = []


def expect(condition, message):
    if not condition:
        problems.append(message)


def read(path):
    return (root / path).read_text()


manifest = read("Packages/PlayerEngine/Package.swift")
exact = re.search(r'AetherEngine",\s*exact: "([^"]+)"', manifest)
expect(exact, "PlayerEngine must pin AetherEngine with exact:")
for trait in ("DualLayerDolbyVision", "TrueHDObjectAudio", "DTSXObjectAudio"):
    expect(f'"{trait}"' in manifest, f"trait {trait} is missing from PlayerEngine")

resolved = json.loads(read("Nether.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"))
pins = {pin["identity"]: pin["state"].get("version") for pin in resolved["pins"]}
if exact:
    expect(pins.get("aetherengine") == exact.group(1), "Package.resolved and PlayerEngine disagree on AetherEngine")
expect("libtruehd" in pins, "LibTrueHD is not resolved, so the TrueHDObjectAudio trait is off")

licences = read("App/Shared/Settings/Licences.swift")
for name in ("AetherEngine", "FFmpegBuild", "LibDovi", "LibTrueHD"):
    versions = set(re.findall(rf"/{name}/tree/([\d.]+)", licences))
    expect(versions == {pins.get(name.lower())}, f"Licences.swift links {name} {versions}, pinned is {pins.get(name.lower())}")
named = {file for group in re.findall(r"files: \[([^\]]*)\]", licences) for file in re.findall(r'"([^"]+)"', group)}
present = {path.stem for path in (root / "App/Shared/Licences").glob("*.txt")}
expect(named == present, f"licence texts and Licences.swift differ: {sorted(named ^ present)}")

project = read("Nether.xcodeproj/project.pbxproj")
expect("DEVELOPMENT_TEAM" not in project, "a signing team was written into the project; move it to Config/Local.xcconfig")
expect("CODE_SIGN_ENTITLEMENTS" not in project, "entitlements were added; a free Apple account allows very few")

for source in (root / "Packages/PlexKit/Sources").rglob("*.swift"):
    match = re.search(r"^import (UIKit|SwiftUI|AVFoundation|AVKit)\b", source.read_text(), re.M)
    expect(not match, f"{source.relative_to(root)} imports a UI framework")

tracked = subprocess.run(["git", "ls-files"], cwd=root, check=True, capture_output=True, text=True).stdout.splitlines()
for path in tracked:
    if path == "Config/Local.xcconfig" or path.endswith((".p8", ".p12", ".cer", ".mobileprovision")):
        problems.append(f"{path} must not be committed")

if problems:
    sys.exit("\n".join(f"FAILED: {problem}" for problem in problems))
print("Project checks passed")
