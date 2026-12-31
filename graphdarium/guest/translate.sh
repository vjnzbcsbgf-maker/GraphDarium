#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Translate the guest's libraries ahead of time (tools/aot). The blob holds for
# any system with the same library pages; stamp_translation.py binds it to one.
# Run as root on Linux. WORK_DIR and OUTPUT_DIR must not exist yet.
# usage: translate.sh TOOLS_DIR GRAPHENEOS_DIR ANDARIUM_SYSTEM_DIR WORK_DIR OUTPUT_DIR
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO=$(CDPATH= cd -- "$HERE/../.." && pwd)
TOOLS=$1 GOS=$2 BASE=$3 WORK=$4 OUT=$5
mkdir "$WORK"
mkdir "$WORK"/{apex,base,system}

python3 -I "$HERE/split_disk.py" "$BASE/guest" "$WORK/base"
"$TOOLS/fsck.erofs" --extract="$WORK/vendor" "$WORK/base/vendor.img" >/dev/null
mount -o loop,ro "$GOS/system.img" "$WORK/system"
arguments=(--mount "/vendor=$WORK/vendor")
mapfile -t libraries < <("$HERE/translated_libraries.sh" library; "$HERE/translated_libraries.sh" boot)
for library in "${libraries[@]}"; do
	arguments+=(--library "$library")
done
while read -r apex; do
	mkdir "$WORK/apex/$apex"
	unzip -qp "$WORK/system/system/apex/$apex.apex" apex_payload.img >"$WORK/$apex.img"
	mount -o loop,ro "$WORK/$apex.img" "$WORK/apex/$apex"
	arguments+=(--mount "/apex/$apex=$WORK/apex/$apex")
done < <(printf '%s\n' "${libraries[@]}" | sed -nE 's|^/apex/([^/]+)/.*|\1|p' | sort -u)

none=$(printf '0%.0s' {1..64})
python3 -B "$REPO/tools/aot/rewrite.py" --root "$WORK/system" "${arguments[@]}" --jobs "$(nproc)" \
	--release-id unbound --release-manifest-sha256 "$none" --system-partition-sha256 "$none" --out "$OUT"
umount "$WORK"/apex/* "$WORK/system"
