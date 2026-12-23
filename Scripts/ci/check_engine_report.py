"""Checks what the running app says about its engine: right version, traits built in, right FFmpeg."""

import json
import pathlib
import re
import sys

REQUIRED = {"DualLayerDolbyVision", "TrueHDObjectAudio", "DTSXObjectAudio"}

report = json.loads(pathlib.Path(sys.argv[1]).read_text())
print(json.dumps(report, indent=2, sort_keys=True))

manifest = (pathlib.Path(__file__).parents[2] / "Packages/PlayerEngine/Package.swift").read_text()
pinned = re.search(r'exact: "([^"]+)"', manifest).group(1)
built_in = {c["id"] for c in report["components"] if c["isBuiltIn"]}

problems = []
if report.get("engineVersion") != pinned:
    problems.append(f"engine is {report.get('engineVersion')}, expected {pinned}")
if REQUIRED - built_in:
    problems.append(f"traits not compiled in: {', '.join(sorted(REQUIRED - built_in))}")
if report.get("failure"):
    problems.append(f"the engine did not start: {report['failure']}")
ffmpeg = report.get("ffmpeg")
if not ffmpeg or "ERROR" in ffmpeg:
    problems.append(f"unexpected FFmpeg line: {ffmpeg}")
if problems:
    sys.exit("FAILED: " + "; ".join(problems))
print("OK: engine version, traits and FFmpeg are as expected")
