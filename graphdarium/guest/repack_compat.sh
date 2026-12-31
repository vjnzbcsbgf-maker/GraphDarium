#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Patch GrapheneOS's application compatibility list and sign its package with a
# key made for this build and thrown away. The file is rewritten in place, so it
# keeps its owner, mode and labels. usage: repack_compat.sh TOOLS_DIR APK NEW_WORK_DIR
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
TOOLS=$1 APK=$2 WORK=$3
mkdir "$WORK"
unzip -qo "$APK" -x 'META-INF/*' -d "$WORK/apk"
python3 -I "$HERE/patch_compat.py" "$WORK/apk/app_compat_configs.pb"
python3 -I "$HERE/pack_apex.py" "$WORK/apk" "$WORK/unsigned.apk"
openssl req -x509 -newkey rsa:4096 -nodes -keyout "$WORK/key.pem" -out "$WORK/cert.pem" -days 10000 \
	-subj /CN=GraphDarium 2>/dev/null
openssl pkcs8 -topk8 -nocrypt -in "$WORK/key.pem" -outform DER -out "$WORK/key.pk8"
java -jar "$TOOLS/apksigner.jar" sign --key "$WORK/key.pk8" --cert "$WORK/cert.pem" --min-sdk-version 37 \
	--v1-signing-enabled false --v2-signing-enabled false --v3-signing-enabled true --v4-signing-enabled false \
	--alignment-preserved true --out "$WORK/signed.apk" "$WORK/unsigned.apk"
rm -f -- "${WORK:?}/key.pem" "${WORK:?}/key.pk8"
java -jar "$TOOLS/apksigner.jar" verify --min-sdk-version 37 "$WORK/signed.apk"
cat "$WORK/signed.apk" >"$APK"
