#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Screenshot the mock application's Home in the iOS Simulator.
# usage: capture.sh OUTPUT.png
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
PRODUCTS=$ROOT/.build/graphdarium-preview
DEVICE=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
print(next(d["udid"] for _, ds in sorted(json.load(sys.stdin)["devices"].items(), reverse=True)
           for d in ds if d["name"].startswith("iPhone 1")))')
xcodebuild -project "$ROOT/Andarium/Andarium.xcodeproj" -scheme AndariumPreview \
	-destination "platform=iOS Simulator,id=$DEVICE" \
	-derivedDataPath "$ROOT/.build/graphdarium-derived" \
	CONFIGURATION_BUILD_DIR="$PRODUCTS" build
xcrun simctl bootstatus "$DEVICE" -b
xcrun simctl install "$DEVICE" "$PRODUCTS/AndariumPreview.app"
xcrun simctl launch "$DEVICE" com.imxieyi.AndariumPreview
sleep 20
xcrun simctl io "$DEVICE" screenshot "$1"
