#!/usr/bin/env bash
# Fails when line coverage of GuitarBuddy/Core falls below a threshold.
# Usage: check-core-coverage.sh <path-to.xcresult> [minimum-percent, default 80]
set -euo pipefail

RESULT_BUNDLE="${1:?usage: check-core-coverage.sh <xcresult> [minimum-percent]}"
MINIMUM="${2:-80}"

xcrun xccov view --report --json "$RESULT_BUNDLE" | python3 -c '
import json, sys
minimum = float(sys.argv[1])
report = json.load(sys.stdin)
app = next((t for t in report["targets"] if t["name"] == "GuitarBuddy.app"), None)
if app is None:
    sys.exit("No GuitarBuddy.app target in coverage report")
core = [f for f in app["files"] if "/Core/" in f["path"]]
covered = sum(f["coveredLines"] for f in core)
executable = sum(f["executableLines"] for f in core)
if executable == 0:
    sys.exit("No executable Core lines found in coverage report")
percent = 100 * covered / executable
for f in sorted(core, key=lambda f: f["lineCoverage"]):
    name, line_percent = f["name"], 100 * f["lineCoverage"]
    if line_percent < minimum:
        print(f"  below {minimum:.0f}%: {name} {line_percent:.1f}%")
print(f"Core line coverage: {percent:.1f}% ({covered}/{executable}), minimum {minimum:.0f}%")
if percent < minimum:
    sys.exit(f"Core coverage {percent:.1f}% is below the {minimum:.0f}% minimum")
' "$MINIMUM"
