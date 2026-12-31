#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Download the pinned upstream IPA, check it and unpack it.
# usage: fetch-base.sh NEW_DIR [ARCHIVE_PATTERN...]
set -euo pipefail

HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source=graphdarium/scripts/base.env
source "$HERE/base.env"
OUT=$1
shift
mkdir -p -- "$OUT"
curl -fL --retry 4 -o "$OUT/base.ipa" "$BASE_IPA_URL"
echo "$BASE_IPA_SHA256  $OUT/base.ipa" | shasum -a 256 -c -
unzip -q "$OUT/base.ipa" "$@" -d "$OUT"
rm -f -- "${OUT:?}/base.ipa"
