#!/usr/bin/env python3
"""Keeps Nether in step with AetherEngine.

  engine.py check             every load option of the pinned engine is accounted for in engine_options.json
  engine.py update [version]  moves to a version (default: the newest release) and lists what is new, gone or changed

Needs git and network access. Procedure: NETHER.md, "Updating the engine".
"""
import json
import pathlib
import re
import subprocess
import sys
import tempfile

URL = "https://github.com/superuser404notfound/AetherEngine"
here = pathlib.Path(__file__).resolve().parent
root = here.parents[1]
manifest_path = here / "engine_options.json"
project_path = root / "Rivulet.xcodeproj/project.pbxproj"
resolved_path = root / "Rivulet.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
licences_path = root / "RivuletCore/OpenSourceLicenses.swift"
screen_path = root / "RivuletCore/Nether/EngineOptions.swift"
NOTICE = re.compile(r"\(tag [\d.]+, commit \w+\)")
PIN = re.compile(r'(XCRemoteSwiftPackageReference "AetherEngine" \*/ = \{\n.*?\n\t+version = )([\d.]+)(;)', re.S)
STRUCTS = ("LoadOptions", "AudioShaping", "LineArtSettings", "EWALanczosSettings", "VideoProcessingOptions")
WHERE = {"screen", "app", "skip"}


def git(*args, **kwargs):
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True, **kwargs).stdout


def fetch(version, folder):
    git("-c", "advice.detachedHead=false", "clone", "-q", "--depth", "1", "--branch", version, URL, str(folder))
    return folder


def options(source):
    """Name -> type of every public, settable option, at the top level of each struct."""
    text = "\n".join(path.read_text() for path in sorted((source / "Sources/AetherEngine").rglob("*.swift")))
    found = {}
    for struct in STRUCTS:
        body = re.search(rf"^public struct {struct}\b.*?^}}", text, re.S | re.M)
        if not body:
            continue  # Not in this version. If it went away, check reports its options as gone.
        deprecated = False
        for line in body[0].split("\n"):
            if line.strip().startswith("@available(*, deprecated"):
                deprecated = True
            match = re.match(r"    public var (\w+): (.+?)(?: = .*| \{.*)?$", line)
            if match:
                computed = re.search(r"\{$", line) and " = " not in line
                name = match[1] if struct == "LoadOptions" else f"{struct}.{match[1]}"
                # A computed value on a settings struct only describes it.
                if not deprecated and not (computed and struct != "LoadOptions"):
                    found[name] = match[2]
                deprecated = False
    return found


def cases(source):
    """Enum -> its cases, for the enums the options use."""
    text = "\n".join(path.read_text() for path in sorted((source / "Sources/AetherEngine").rglob("*.swift")))
    found = {}
    for match in re.finditer(r"^( *)public enum (\w+)\b.*?^\1}", text, re.S | re.M):
        indent = match[1] + "    "
        lines = re.findall(rf"^{indent}case ([^/\n]+)", match[0], re.M)
        found[match[2]] = [part.split("=")[0].strip() for line in lines for part in re.split(r",(?![^(]*\))", line)]
    return found


def requirements(source):
    manifest = (source / "Package.swift").read_text()
    return dict(re.findall(r'^\s*\.package\(url: "([^"]+)", (.*?)\)[,\s]*(?://.*)?$', manifest, re.M))


def engine_pins(source):
    """Identity -> pin, for the packages the engine itself was released with."""
    return {pin["identity"]: pin for pin in json.loads((source / "Package.resolved").read_text())["pins"]}


def package_problems(source):
    """Our Package.resolved must have the engine's packages as the engine asks for them, and none it has dropped."""
    ours = {pin["identity"]: pin for pin in json.loads(resolved_path.read_text())["pins"]}
    found = []
    for identity, pin in engine_pins(source).items():
        if pin["location"] not in requirements(source):
            continue
        version = pin["state"].get("version")
        if identity not in ours:
            found.append(f"Package.resolved has no {identity} {version}")
        elif ours[identity]["location"] != pin["location"] or ours[identity]["state"] != pin["state"]:
            found.append(f"Package.resolved has {identity} {ours[identity]['state'].get('version')}, the engine {version}")
    if "ffmpegbuild" in ours and "ffmpegbuild-spm" in ours:
        found.append("Package.resolved has FFmpegBuild and FFmpegBuild-SPM. SwiftPM refuses both together")
    return found


def pinned():
    return PIN.search(project_path.read_text())[2]


def problems(source):
    manifest = json.loads(manifest_path.read_text())
    engine, screen, found = options(source), screen_path.read_text(), []
    for name in sorted(engine.keys() - manifest.keys()):
        found.append(f"new option {name}: {engine[name]}")
    for name in sorted(manifest.keys() - engine.keys()):
        found.append(f"engine_options.json lists {name}, which the engine no longer has")
    for name, where in manifest.items():
        kind, _, reason = where.partition(": ")
        if kind not in WHERE or (kind != "screen" and not reason):
            found.append(f'{name}: write "screen", "app: who sets it" or "skip: why"')
        path = name.replace("AudioShaping.", "audioShaping.").replace("LineArtSettings.", "lineArt.").split(".", 1)
        if kind == "screen" and not re.search(r"\b" + re.escape(name.split(".")[-1]) + r"\b", screen):
            found.append(f"{'.'.join(path)} is marked as on screen but EngineOptions.swift does not use it")
    if f"(tag {pinned()}, commit" not in licences_path.read_text():
        found.append("OpenSourceLicenses.swift names another engine version")
    return found + package_problems(source)


def check():
    with tempfile.TemporaryDirectory() as folder:
        found = problems(fetch(pinned(), pathlib.Path(folder) / "engine"))
    for problem in found:
        print("PROBLEM:", problem)
    if found:
        sys.exit(1)
    print(f"Every option of AetherEngine {pinned()} is accounted for")


def newest():
    tags = re.findall(r"refs/tags/(\d+\.\d+\.\d+)$", git("ls-remote", "--tags", URL), re.M)
    return max(tags, key=lambda tag: tuple(map(int, tag.split("."))))


def update(version):
    old = pinned()
    version = version or newest()
    if version == old:
        print(f"Already on AetherEngine {old}")
        return
    with tempfile.TemporaryDirectory() as folder:
        before = fetch(old, pathlib.Path(folder) / "old")
        after = fetch(version, pathlib.Path(folder) / "new")
        revision = git("rev-parse", "HEAD", cwd=after).strip()
        project_path.write_text(PIN.sub(rf"\g<1>{version}\g<3>", project_path.read_text()))

        text = resolved_path.read_text()
        pin = re.compile(r'("identity" : "aetherengine",.*?"revision" : ")\w+(",\s*"version" : ")[\d.]+', re.S)
        text, count = pin.subn(rf"\g<1>{revision}\g<2>{version}", text)
        if count != 1:
            sys.exit("Package.resolved has no AetherEngine entry")
        # The engine's own packages, at the versions it was released with.
        data = json.loads(text)
        old_pins, new_pins = engine_pins(before), engine_pins(after)
        kept = [pin for pin in data["pins"] if pin["identity"] not in old_pins.keys() | new_pins.keys()]
        data["pins"] = sorted(kept + list(new_pins.values()), key=lambda pin: pin["identity"])
        resolved_path.write_text(json.dumps(data, indent=2, ensure_ascii=False).replace('": ', '" : ') + "\n")

        # The LGPL wants the exact source version named.
        licences_path.write_text(NOTICE.sub(f"(tag {version}, commit {revision[:7]})", licences_path.read_text()))

        print(f"AetherEngine {old} -> {version}\n")
        was, now = options(before), options(after)
        for name in sorted(now.keys() - was.keys()):
            print(f"NEW      {name}: {now[name]}")
        for name in sorted(was.keys() - now.keys()):
            print(f"GONE     {name}")
        for name in sorted(now.keys() & was.keys()):
            if now[name] != was[name]:
                print(f"CHANGED  {name}: {was[name]} -> {now[name]}")
        was, now = cases(before), cases(after)
        for name in sorted(now.keys() & was.keys()):
            if added := [case for case in now[name] if case not in was[name]]:
                print(f"CHOICES  {name} gained {', '.join(added)}")
            if removed := [case for case in was[name] if case not in now[name]]:
                print(f"CHOICES  {name} lost {', '.join(removed)}")
        was, now = requirements(before), requirements(after)
        for url in sorted(was.keys() | now.keys()):
            if was.get(url) != now.get(url):
                print(f"PACKAGE  {url}: {was.get(url)} -> {now.get(url)} (moved in Package.resolved; update OpenSourceLicenses.swift by hand)")
        print("\nStill to do:")
        for problem in problems(after):
            print("-", problem)


if __name__ == "__main__":
    command = sys.argv[1:]
    if command == ["check"]:
        check()
    elif command[:1] == ["update"] and len(command) <= 2:
        update(command[1] if len(command) == 2 else None)
    else:
        sys.exit(__doc__)
