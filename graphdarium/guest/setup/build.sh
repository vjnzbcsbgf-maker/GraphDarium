#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Build the setup step with an Android SDK and sign it with a key made for this
# build and thrown away. usage: build.sh ANDROID_SDK NEW_WORK_DIR OUTPUT_APK
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SDK=$1 WORK=$2 OUTPUT=$3
newest() { find "$1" -mindepth 1 -maxdepth 1 -name "$2" | sort -V | tail -1; }
BUILD_TOOLS=$(newest "$SDK/build-tools" '[0-9]*.[0-9]')
PLATFORM=$(newest "$SDK/platforms" 'android-3[6-9]')
mkdir "$WORK"
"$BUILD_TOOLS/aapt2" link --manifest "$HERE/AndroidManifest.xml" -I "$PLATFORM/android.jar" -o "$WORK/base.apk"
javac --release 17 -Xlint:all,-options -Werror -cp "$PLATFORM/android.jar" -d "$WORK/classes" \
	"$HERE/BiometricStepActivity.java"
"$BUILD_TOOLS/d8" --release --min-api 36 --lib "$PLATFORM/android.jar" --output "$WORK" \
	"$WORK"/classes/app/graphdarium/setup/*.class
(cd "$WORK" && zip -q base.apk classes.dex)
"$BUILD_TOOLS/zipalign" -f 4 "$WORK/base.apk" "$WORK/aligned.apk"
openssl req -x509 -newkey rsa:4096 -nodes -keyout "$WORK/key.pem" -out "$WORK/cert.pem" -days 10000 \
	-subj /CN=GraphDarium 2>/dev/null
openssl pkcs8 -topk8 -nocrypt -in "$WORK/key.pem" -outform DER -out "$WORK/key.pk8"
"$BUILD_TOOLS/apksigner" sign --key "$WORK/key.pk8" --cert "$WORK/cert.pem" --v4-signing-enabled false \
	--out "$OUTPUT" "$WORK/aligned.apk"
rm -f -- "${WORK:?}/key.pem" "${WORK:?}/key.pk8"
"$BUILD_TOOLS/apksigner" verify "$OUTPUT"
