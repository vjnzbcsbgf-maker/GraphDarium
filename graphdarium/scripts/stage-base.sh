#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Stage what the application build embeds under .build: the runtime frameworks
# and the system image of the pinned upstream IPA. Run on macOS.
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
# shellcheck source=graphdarium/scripts/base.env
source "$ROOT/graphdarium/scripts/base.env"
WORK=$ROOT/.build/graphdarium-base
FRAMEWORKS=$ROOT/.build/kernarium-xcframeworks
SYSTEM=$ROOT/.build/andarium-system

rm -rf -- "$WORK" "$FRAMEWORKS" "$SYSTEM"
mkdir -p -- "$WORK" "$FRAMEWORKS"
curl -fL --retry 4 -o "$WORK/base.ipa" "$BASE_IPA_URL"
echo "$BASE_IPA_SHA256  $WORK/base.ipa" | shasum -a 256 -c -
unzip -q "$WORK/base.ipa" -d "$WORK"
rm -f -- "$WORK/base.ipa"
APP=$WORK/Payload/Andarium.app
for framework in "$APP"/Frameworks/*.framework; do
	codesign --remove-signature "$framework"
	xcodebuild -create-xcframework -framework "$framework" \
		-output "$FRAMEWORKS/$(basename "$framework" .framework).xcframework"
done
mv -- "$APP/andarium-system" "$SYSTEM"
rm -rf -- "$WORK"
