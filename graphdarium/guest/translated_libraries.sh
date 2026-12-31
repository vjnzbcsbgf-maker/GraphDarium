#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Print the guest paths tools/aot translates, one a line: the libraries of its
# list as GrapheneOS names them, without the system server's compiled Java.
# GrapheneOS compiles all of it, which is more than one unit of a blob holds.
# usage: translated_libraries.sh library|boot
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
sed -nE "s|^$1 (/.*)\$|\\1|p" "$HERE/../../tools/aot/libraries.txt" |
	sed 's/graphics\.composer3-V5-ndk/graphics.composer3-V6-ndk/; /\/services\.odex$/d'
