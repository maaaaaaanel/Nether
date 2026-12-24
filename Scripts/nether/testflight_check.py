#!/usr/bin/env python3
# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
"""Checks the TestFlight secrets with Apple before a Mac is used, and says in plain words what is missing.

Reads NETHER_BUNDLE_ID, NETHER_TEAM_ID, ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY. Never prints any of them.
"""
import base64
import json
import os
import re
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

FORMS = {
    "NETHER_BUNDLE_ID": (r"[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+", "the app ID, such as com.example.nether"),
    "NETHER_TEAM_ID": (r"[A-Z0-9]{10}", "the 10-character Team ID"),
    "ASC_KEY_ID": (r"[A-Z0-9]{8,12}", "the Key ID, next to the key's name"),
    "ASC_ISSUER_ID": (r"[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}", "the Issuer ID, above the list of keys"),
    "ASC_KEY": (r"-----BEGIN PRIVATE KEY-----[\s\S]+-----END PRIVATE KEY-----\s*", "everything in the .p8 file, first and last line included"),
}


def stop(*problems):
    for problem in problems:
        print(f"::error::{problem}")
    sys.exit(1)


def part(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=")


def token(key, key_id, issuer):
    """A pass for App Store Connect, valid for five minutes."""
    now = int(time.time())
    head = {"alg": "ES256", "kid": key_id, "typ": "JWT"}
    body = {"iss": issuer, "iat": now, "exp": now + 300, "aud": "appstoreconnect-v1"}
    text = b".".join(part(json.dumps(item).encode()) for item in (head, body))
    with tempfile.NamedTemporaryFile("w") as file:  # Only its owner can read it, and it goes away here.
        file.write(key + "\n")
        file.flush()
        made = subprocess.run(["openssl", "dgst", "-sha256", "-sign", file.name], input=text, capture_output=True)
    if made.returncode:
        stop("ASC_KEY is damaged. Paste the whole .p8 file again")
    # OpenSSL wraps the two numbers of the signature; Apple wants them plain, 32 bytes each.
    der, at, numbers = made.stdout, 2, b""
    for _ in range(2):
        length = der[at + 1]
        numbers += der[at + 2:at + 2 + length].lstrip(b"\0").rjust(32, b"\0")
        at += 2 + length
    return (text + b"." + part(numbers)).decode()


def main():
    values = {name: os.environ.get(name, "") for name in FORMS}
    stop_for = [f"The secret {name} is {'wrong' if values[name] else 'missing'}: it should be {what}"
                for name, (form, what) in FORMS.items() if not re.fullmatch(form, values[name])]
    if stop_for:
        stop(*stop_for)
    pass_ = token(values["ASC_KEY"], values["ASC_KEY_ID"], values["ASC_ISSUER_ID"])

    def ask(path, **query):
        request = urllib.request.Request(f"https://api.appstoreconnect.apple.com/v1/{path}?{urllib.parse.urlencode(query)}",
                                         headers={"Authorization": f"Bearer {pass_}"})
        try:
            with urllib.request.urlopen(request, timeout=30) as reply:
                return json.load(reply)["data"]
        except urllib.error.HTTPError as error:
            if error.code == 401:
                stop("Apple does not accept the key. Check that ASC_KEY, ASC_KEY_ID and ASC_ISSUER_ID belong together")
            if error.code == 403:
                stop("Apple refused. The key needs the Admin role, or a new agreement waits to be accepted at developer.apple.com/account")
            stop(f"Apple's server answered {error.code}. Try again later")

    app = values["NETHER_BUNDLE_ID"]
    # Apple's filter also finds longer IDs that begin the same.
    known = {item["attributes"]["identifier"]: item["id"] for item in ask("bundleIds", **{"filter[identifier]": app, "limit": 200})}
    problems = []
    for identifier, name, needs in ((app, "the app ID", {"ICLOUD", "APP_GROUPS", "PUSH_NOTIFICATIONS"}),
                                    (f"{app}.TopShelfExtension", "the app ID ending in .TopShelfExtension", {"APP_GROUPS"})):
        if identifier not in known:
            problems.append(f"Not registered at developer.apple.com: {name}")
            continue
        on = {item["attributes"]["capabilityType"] for item in ask(f"bundleIds/{known[identifier]}/bundleIdCapabilities")}
        if needs - on:
            problems.append(f"Turn on for {name}: {', '.join(sorted(needs - on))}")
    if not any(item["attributes"]["bundleId"] == app for item in ask("apps", **{"filter[bundleId]": app})):
        problems.append("App Store Connect has no app with this app ID yet")
    if problems:
        stop(*problems)
    print("Apple accepts the key, and the app and its IDs are ready")


if __name__ == "__main__":
    main()
