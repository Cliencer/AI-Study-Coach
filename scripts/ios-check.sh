#!/bin/bash
# Run the same smoke test on an available iPhone and iPad simulator.
set -euo pipefail
cd "$(dirname "$0")/.."
if ! xcrun --sdk iphonesimulator --show-sdk-path >/dev/null 2>&1; then
    echo "iOS Simulator SDK missing. Select a full Xcode installation with DEVELOPER_DIR." >&2
    exit 1
fi
for family in iPhone iPad; do
    device=$(xcrun simctl list devices available --json | python3 -c '
import json, sys
family = sys.argv[1]
devices = json.load(sys.stdin)["devices"]
options = [item for runtime, group in devices.items() if ".iOS-" in runtime
           for item in group if item["name"].startswith(family) and item["isAvailable"]]
if not options:
    sys.exit("No available simulator for " + family)
print(next((d["udid"] for d in options if d["state"]=="Booted"), options[-1]["udid"]))' "$family")
    xcodebuild -project Tideleaf.xcodeproj -scheme Tideleaf -destination "platform=iOS Simulator,id=$device" \
        -derivedDataPath .build/DerivedData -parallel-testing-enabled NO test
done
