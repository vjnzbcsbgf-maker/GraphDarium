#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Download the pinned GrapheneOS release, check its signature and unpack the
# system partitions. usage: fetch.sh OUTPUT_DIR
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source=graphdarium/guest/guest.env
source "$HERE/guest.env"
OUT=$1
NAME=$GOS_DEVICE-install-$GOS_VERSION
mkdir -p "$OUT/sparse"
cd "$OUT"
curl -fsSL --retry 4 -O "https://releases.grapheneos.org/$NAME.zip.sig" -O "https://releases.grapheneos.org/$NAME.zip"
printf '%s\n' "$GOS_SIGNER" >signer
ssh-keygen -Y verify -f signer -I "${GOS_SIGNER%% *}" -n 'factory images' -s "$NAME.zip.sig" <"$NAME.zip"
unzip -qoj "$NAME.zip" "$NAME/super_*.img" -d sparse
rm -- "$NAME.zip"
mapfile -t parts < <(printf '%s\n' sparse/super_*.img | sort -V)
simg2img "${parts[@]}" super.img
rm -r -- sparse
python3 -I "$HERE/unpack_super.py" super.img .
rm -- super.img
