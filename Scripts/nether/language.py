#!/usr/bin/env python3
"""The European Portuguese texts, in pt-PT.json: language.py check | missing <build folder>.

They are kept out of Rivulet's string catalogs so its updates merge without conflicts; apply.py puts them in for a build.
"check" fails when a translation would break a text, and lists the catalogs' texts that have none.
"missing" reads what the compiler found in a build and lists every text on screen without a translation.
A text without a translation shows in English.
"""
import json
import pathlib
import re
import sys

LANGUAGE = "pt-PT"
APPS = ("Rivulet", "RivuletiOS", "TopShelfExtension")
FORMAT = re.compile(r"%(?:(\d+)\$)?(#@\w+@|lld|@|%|arg)")

root = pathlib.Path(__file__).resolve().parents[2]
texts = json.loads((pathlib.Path(__file__).parent / f"{LANGUAGE}.json").read_text())


def unit(value):
    return {"stringUnit": {"state": "translated", "value": value}}


def entry(value):
    """A translation as the catalog wants it: a text, a singular and plural, or a ready-made entry."""
    if isinstance(value, str):
        return unit(value)
    if "one" in value:
        return {"variations": {"plural": {count: unit(text) for count, text in value.items()}}}
    return value


def merge():
    """Adds the translations to both apps' catalogs. Only for a throwaway checkout: apply.py calls it."""
    for app in APPS:
        for table, translations in texts.items():
            file = root / app / f"{table}.xcstrings"
            if not file.exists():
                continue
            catalog = json.loads(file.read_text())
            for key, value in translations.items():
                # The Top Shelf has few texts; the apps get all, as Rivulet adds some to its catalogs late.
                if app == "TopShelfExtension" and key not in catalog["strings"]:
                    continue
                catalog["strings"].setdefault(key, {}).setdefault("localizations", {})[LANGUAGE] = entry(value)
            file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2))


def arguments(text):
    """The values a text takes: position and type."""
    found, position = {}, 0
    for number, kind in FORMAT.findall(text):
        if kind == "%":
            continue
        position += 1
        found[int(number or position)] = "lld" if kind.startswith("#@") else kind
    return found


def check():
    problems = []
    for key, value in texts["Localizable"].items():
        if isinstance(value, dict) and "one" not in value:
            value = value["stringUnit"]["value"]
        for text in value.values() if isinstance(value, dict) else [value]:
            source = {"library.decade": "%@", "siri.playing": "%@", "watchTogether.left": "%@"}.get(key, key)
            if arguments(text) != arguments(source):
                problems.append(f"{key!r} and {text!r} take different values")
    known = set()
    for app in APPS:
        known |= set(json.loads((root / app / "Localizable.xcstrings").read_text())["strings"])
    report(known)
    for problem in problems:
        print("PROBLEM:", problem)
    sys.exit(1 if problems else 0)


def missing(folder):
    found = set()
    for file in pathlib.Path(folder).rglob("*.stringsdata"):
        # Packages bring their own texts.
        if "Rivulet.build" not in file.parts:
            continue
        for item in json.loads(file.read_text()).get("tables", {}).get("Localizable", []):
            found.add(item["key"])
    print(f"The compiler found {len(found)} texts")
    report(found)


def report(keys):
    left = sorted(key for key in keys if re.search(r"[A-Za-z]", FORMAT.sub("", key)) and key not in texts["Localizable"])
    print(f"{LANGUAGE}: {len(texts['Localizable'])} texts, {len(left)} missing")
    for key in left:
        print("  no translation:", key)


if __name__ == "__main__":
    if sys.argv[1:] == ["check"]:
        check()
    elif len(sys.argv) == 3 and sys.argv[1] == "missing":
        missing(sys.argv[2])
    else:
        sys.exit(__doc__)
