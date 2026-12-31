#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Build the pinned host tools the assembly uses. Run on Debian or Ubuntu with
# the packages of the workflow installed.
# usage: tools.sh OUTPUT_DIR
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source=graphdarium/guest/guest.env
source "$HERE/guest.env"
OUT=$1
mkdir -p "$OUT/src"
OUT=$(CDPATH= cd -- "$OUT" && pwd)
fetch() { # URL COMMIT DIR
	git init -q "$OUT/src/$3"
	git -C "$OUT/src/$3" fetch -q --depth 1 "$1" "$2"
	git -C "$OUT/src/$3" checkout -q FETCH_HEAD
}
fetch https://github.com/erofs/erofs-utils "$EROFS_COMMIT" erofs
fetch https://github.com/SELinuxProject/selinux "$SELINUX_COMMIT" selinux
fetch https://android.googlesource.com/platform/external/avb "$AVB_COMMIT" avb
(
	cd "$OUT/src/erofs"
	./autogen.sh
	./configure --with-libzstd --enable-multithreading
	make -j"$(nproc)"
) >"$OUT/erofs.log" 2>&1 || { tail -20 "$OUT/erofs.log"; exit 1; }
make -s -j"$(nproc)" -C "$OUT/src/selinux/libsepol/src" libsepol.a >"$OUT/sepol.log" 2>&1
gcc -O2 -I"$OUT/src/selinux/libsepol/include" -I"$OUT/src/selinux/libsepol/cil/include" \
	"$OUT/src/selinux/secilc/secilc.c" "$OUT/src/selinux/libsepol/src/libsepol.a" -o "$OUT/secilc"
curl -fsSL --retry 4 -o "$OUT/build-tools.zip" https://dl.google.com/android/repository/build-tools_r36_linux.zip
echo "$BUILD_TOOLS_SHA256  $OUT/build-tools.zip" | sha256sum -c -
unzip -qoj "$OUT/build-tools.zip" '*/lib/apksigner.jar' -d "$OUT"
cp "$OUT/src/erofs/fsck/fsck.erofs" "$OUT/src/erofs/mkfs/mkfs.erofs" "$OUT/src/avb/avbtool.py" "$OUT/"
rm -rf "$OUT/src" "$OUT/build-tools.zip"
