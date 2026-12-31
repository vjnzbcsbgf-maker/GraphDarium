#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Stage what the application build embeds under .build: the runtime frameworks
# of the pinned upstream IPA and a system image. Run on macOS.
# usage: stage-base.sh [SYSTEM_DIR]  (default: the upstream IPA's own system)
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
WORK=$ROOT/.build/graphdarium-base
FRAMEWORKS=$ROOT/.build/kernarium-xcframeworks
SYSTEM=$ROOT/.build/andarium-system

rm -rf -- "${ROOT:?}/.build/graphdarium-base" "${ROOT:?}/.build/kernarium-xcframeworks" "${ROOT:?}/.build/andarium-system"
mkdir -p -- "$FRAMEWORKS"
"$ROOT/graphdarium/scripts/fetch-base.sh" "$WORK"
APP=$WORK/Payload/Andarium.app
for framework in "$APP"/Frameworks/*.framework; do
	codesign --remove-signature "$framework"
	xcodebuild -create-xcframework -framework "$framework" \
		-output "$FRAMEWORKS/$(basename "$framework" .framework).xcframework"
done
mv -- "${1:-$APP/andarium-system}" "$SYSTEM"
rm -rf -- "${WORK:?}"
