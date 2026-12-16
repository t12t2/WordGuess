#!/usr/bin/env python3
"""Check every locked Swift dependency against OSV by URL/version and commit.

Only public dependency coordinates are sent. Network and malformed-response errors
fail the check rather than producing a misleading clean result.
"""
import json
from pathlib import Path
import sys
import urllib.request

lockfile = Path(__file__).resolve().parents[1] / "WordGuess.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
pins = json.loads(lockfile.read_text())["pins"]
if not pins:
    sys.exit("No locked dependencies found")
queries = []
labels = []
for pin in pins:
    state = pin["state"]
    location = pin["location"].removesuffix(".git")
    if not location.startswith("https://github.com/") or not state.get("version") or not state.get("revision"):
        sys.exit(f"Unpinned or unexpected dependency: {pin['identity']}")
    # OSV SwiftURL names omit the scheme and .git suffix; GitHub paths are case-insensitive.
    queries.extend([
        {"package": {"ecosystem": "SwiftURL", "name": location.removeprefix("https://").lower()}, "version": state["version"]},
        {"commit": state["revision"]},
    ])
    labels.extend([pin["identity"], pin["identity"]])

pending = list(zip(labels, queries))
findings = set()
while pending:
    request = urllib.request.Request(
        "https://api.osv.dev/v1/querybatch",
        data=json.dumps({"queries": [query for _, query in pending]}).encode(),
        headers={"Content-Type": "application/json"}, method="POST",
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        results = json.load(response)["results"]
    if len(results) != len(pending):
        sys.exit("Incomplete response from OSV")
    following = []
    for (label, query), result in zip(pending, results):
        for vulnerability in result.get("vulns", []):
            findings.add((label, vulnerability["id"]))
        if result.get("next_page_token"):
            following.append((label, {**query, "page_token": result["next_page_token"]}))
    pending = following

for label, advisory in sorted(findings):
    print(f"{label}: https://osv.dev/vulnerability/{advisory}")
if findings:
    sys.exit(1)
print(f"No known OSV advisories matched {len(pins)} locked Swift dependencies.")
print("Prebuilt binary internals and undisclosed vulnerabilities require separate review.")
