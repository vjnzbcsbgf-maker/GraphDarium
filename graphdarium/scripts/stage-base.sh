#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Stage what the application build embeds under .build: the runtime frameworks
# of the pinned upstream IPA, a system image and the ahead-of-time code of its
# libraries. Run on macOS.
# usage: stage-base.sh [SYSTEM_DIR TRANSLATION_DIR]  (default: the upstream IPA's own)
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
WORK=$ROOT/.build/graphdarium-base
FRAMEWORKS=$ROOT/.build/kernarium-xcframeworks
SYSTEM=$ROOT/.build/andarium-system

rm -rf -- "${ROOT:?}/.build/graphdarium-base" "${ROOT:?}/.build/kernarium-xcframeworks" "${ROOT:?}/.build/andarium-system"
mkdir -p -- "$FRAMEWORKS"
"$ROOT/graphdarium/scripts/fetch-base.sh" "$WORK"
APP=$WORK/Payload/Andarium.app
if [ $# -gt 0 ]; then
	python3 -B "$ROOT/graphdarium/guest/stamp_translation.py" "$2" "$1" \
		"$ROOT/Andarium/Andarium/Shared/Acknowledgements.json"
	AOT=$APP/Frameworks/UmlArm64Aot.framework
	minimum=$(plutil -extract MinimumOSVersion raw "$AOT/Info.plist")
	xcrun -sdk iphoneos clang -target "arm64-apple-ios$minimum" -dynamiclib \
		-install_name @rpath/UmlArm64Aot.framework/UmlArm64Aot "-DAOT_BLOB=\"$2/blob.bin\"" \
		"$ROOT/darwin/cpu/arm64/aot/aot_blob.S" -o "$AOT/UmlArm64Aot"
	python3 -B "$ROOT/graphdarium/scripts/record_translation.py" "$AOT" "$2"
	codesign --force --sign - "$AOT"
fi
for framework in "$APP"/Frameworks/*.framework; do
	codesign --remove-signature "$framework"
	xcodebuild -create-xcframework -framework "$framework" \
		-output "$FRAMEWORKS/$(basename "$framework" .framework).xcframework"
done
mv -- "${1:-$APP/andarium-system}" "$SYSTEM"
rm -rf -- "${WORK:?}"
