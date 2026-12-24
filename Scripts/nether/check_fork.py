#!/usr/bin/env python3
"""Checks what an upstream merge could silently undo: engine version, traits, licence and removed workflows."""
import json
import pathlib
import re
import sys

TRAITS = {"DualLayerDolbyVision", "TrueHDObjectAudio", "DTSXObjectAudio"}
WORKFLOWS = {"nether.yml", "swiftlint.yml", "testflight.yml"}

root = pathlib.Path(__file__).resolve().parents[2]
problems = []

project = (root / "Rivulet.xcodeproj/project.pbxproj").read_text()
reference = re.search(r'XCRemoteSwiftPackageReference "AetherEngine" \*/ = \{\n(.*?)\n\t\t\};', project, re.S)
if not reference:
    sys.exit("The project has no AetherEngine reference")
pin = re.search(r"kind = exactVersion;\s*version = ([\d.]+);", reference[1])
if not pin:
    sys.exit("The project does not pin an exact AetherEngine version")
ENGINE = pin[1]
if tuple(map(int, ENGINE.split("."))) < (7, 85, 0):
    problems.append(f"AetherEngine went back to {ENGINE}; receiver passthrough needs 7.85.0 or newer")
missing = TRAITS - set(re.findall(r"^\t\t\t\t(\w+),$", reference[1], re.M))
if missing:
    problems.append(f"engine traits missing: {', '.join(sorted(missing))}")

resolved = json.loads((root / "Rivulet.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved").read_text())
pins = {pin["identity"]: pin["state"].get("version") for pin in resolved["pins"]}
if pins.get("aetherengine") != ENGINE:
    problems.append(f"Package.resolved has AetherEngine {pins.get('aetherengine')}, not {ENGINE}")
if "libtruehd" not in pins:
    problems.append("Package.resolved has no LibTrueHD")

xcode = (root / ".xcode-version").read_text().strip()
if f"xcode: {xcode}\n" not in (root / "codemagic.yaml").read_text():
    problems.append(f"codemagic.yaml does not use Xcode {xcode}")

licence = (root / "LICENSE").read_text()
if "PolyForm Noncommercial License 1.0.0" not in licence or "Required Notice: Copyright (C) 2025-2026 Bain Gurley" not in licence:
    problems.append("LICENSE lost its terms or its Required Notice")

extra = {path.name for path in (root / ".github/workflows").iterdir()} - WORKFLOWS
if extra:
    problems.append(f"unexpected workflows: {', '.join(sorted(extra))}")

for problem in problems:
    print("PROBLEM:", problem)
if problems:
    sys.exit(1)
print("Fork checks passed")
