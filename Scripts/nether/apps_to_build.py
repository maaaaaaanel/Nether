#!/usr/bin/env python3
# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
"""Which apps a change needs built. Reads the changed files, one per line, and prints `apps=<JSON>` for the workflow.

A platform's own folders need only its app. Anything not known here needs both, and so does an empty list.
"""
import json
import sys

TV = {"name": "Apple TV", "scheme": "Rivulet", "platform": "tvOS", "sdk": "appletvos"}
MOBILE = {"name": "iPhone and iPad", "scheme": "Rivulet iOS", "platform": "iOS", "sdk": "iphoneos"}

ONLY_TV = ("Rivulet/", "TopShelfExtension/", "AssetPackExtension/")
ONLY_MOBILE = ("RivuletiOS/",)
# In no app, or, for the release notes, only text that the other app can do without.
NEITHER = ("RivuletTests/", "NativePlaybackTests/", "RivuletMac/", ".github/", "Docs/",
           "RivuletCore/Nether/NetherChangelog.swift", "Scripts/nether/apps_to_build.py")


def apps(files):
    tv = mobile = False
    for file in files:
        if file.startswith(NEITHER) or file.endswith(".md"):
            continue
        only_tv, only_mobile = file.startswith(ONLY_TV), file.startswith(ONLY_MOBILE)
        tv |= not only_mobile
        mobile |= not only_tv
    if not tv and not mobile:
        tv = mobile = True
    return [app for app, wanted in ((TV, tv), (MOBILE, mobile)) if wanted]


if __name__ == "__main__":
    print("apps=" + json.dumps(apps(line.strip() for line in sys.stdin if line.strip())))
