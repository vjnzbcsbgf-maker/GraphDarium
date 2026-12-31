#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Build the application and pack an IPA with no signing identity, for tools that
# sign on install. The ad-hoc signature only carries the entitlements they read.
# usage: build-ipa.sh ABSOLUTE_PATH/OUTPUT.ipa
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
OUTPUT=$1
PRODUCTS=$ROOT/.build/graphdarium-products
STAGE=$ROOT/.build/graphdarium-ipa

xcodebuild -project "$ROOT/Andarium/Andarium.xcodeproj" -scheme Andarium \
	-configuration Release -destination 'generic/platform=iOS' \
	-derivedDataPath "$ROOT/.build/graphdarium-derived" \
	CONFIGURATION_BUILD_DIR="$PRODUCTS" CODE_SIGNING_ALLOWED=NO build
rm -rf -- "$STAGE"
mkdir -p -- "$STAGE/Payload"
cp -R "$PRODUCTS/Andarium.app" "$STAGE/Payload/"
APP=$STAGE/Payload/Andarium.app
for framework in "$APP"/Frameworks/*.framework; do
	codesign --force --sign - "$framework"
done
codesign --force --sign - --entitlements "$ROOT/Andarium/Config/Andarium.entitlements" "$APP"
codesign --verify --deep --strict "$APP"
rm -f -- "$OUTPUT"
(cd "$STAGE" && zip -qry "$OUTPUT" Payload)
