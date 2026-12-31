#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Patch the BPF loader of the tethering APEX and sign it with a key made for
# this build and thrown away. The file is rewritten in place, so it keeps its
# owner, mode and labels. usage: repack_tethering.sh TOOLS_DIR APEX NEW_WORK_DIR
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
TOOLS=$1 APEX=$2 WORK=$3
mkdir "$WORK" "$WORK/apex"
unzip -qo "$APEX" -x 'META-INF/*' -d "$WORK/apex"
PAYLOAD=$WORK/apex/apex_payload.img
avb() { python3 "$TOOLS/avbtool.py" "$@"; }
salt=$(avb info_image --image "$PAYLOAD" | awk '/Salt:/{print $2}')
avb erase_footer --image "$PAYLOAD"
python3 -I "$HERE/patch_loader.py" "$PAYLOAD"
openssl genrsa -out "$WORK/key.pem" 4096 2>/dev/null
avb add_hashtree_footer --image "$PAYLOAD" --partition_name '' --hash_algorithm sha256 --salt "$salt" \
	--do_not_generate_fec --algorithm SHA256_RSA4096 --key "$WORK/key.pem" --prop apex.key:com.android.tethering
avb extract_public_key --key "$WORK/key.pem" --output "$WORK/apex/apex_pubkey"
avb verify_image --image "$PAYLOAD" --key "$WORK/key.pem"
python3 -I "$HERE/pack_apex.py" "$WORK/apex" "$WORK/unsigned.apex"
openssl req -x509 -key "$WORK/key.pem" -out "$WORK/cert.pem" -days 10000 -subj /CN=GraphDarium
openssl pkcs8 -topk8 -nocrypt -in "$WORK/key.pem" -outform DER -out "$WORK/key.pk8"
java -jar "$TOOLS/apksigner.jar" sign --key "$WORK/key.pk8" --cert "$WORK/cert.pem" --min-sdk-version 37 \
	--v1-signing-enabled false --v2-signing-enabled false --v3-signing-enabled true --v4-signing-enabled false \
	--alignment-preserved true --out "$WORK/signed.apex" "$WORK/unsigned.apex"
rm -f -- "${WORK:?}/key.pem" "${WORK:?}/key.pk8"
java -jar "$TOOLS/apksigner.jar" verify --min-sdk-version 37 "$WORK/signed.apex"
python3 -I - "$WORK/signed.apex" <<'P'
import struct, sys, zipfile
with open(sys.argv[1], "rb") as apex:
    for entry in zipfile.ZipFile(sys.argv[1]).infolist():
        apex.seek(entry.header_offset + 26)
        name, extra = struct.unpack("<HH", apex.read(4))
        alignment = 4096 if entry.filename == "apex_payload.img" else 4
        if entry.compress_type or (entry.header_offset + 30 + name + extra) % alignment:
            raise SystemExit(f"{entry.filename} is not stored on a {alignment}-byte boundary")
P
cat "$WORK/signed.apex" >"$APEX"
