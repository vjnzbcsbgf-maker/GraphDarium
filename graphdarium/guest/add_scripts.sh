#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Add the start scripts of Andarium's system to an unpacked system_ext, with the
# labels odm_sepolicy.cil gives rules to. usage: add_scripts.sh ANDROID_OVERLAY SYSTEM_EXT
set -euo pipefail
SOURCE=$1/tools TARGET=$2
add() { # MODE GROUP LABEL FILE DIRECTORY
	install -o 0 -g "$2" -m "$1" "$SOURCE/$4" "$TARGET/$5/$4"
	setfattr -n security.selinux -v "u:object_r:$3:s0" "$TARGET/$5/$4"
}
for name in wifi_network time_zone language keyboard_default reclaim_boot_apps; do
	add 755 2000 "kernarium_${name}_exec" "kernarium_$name.sh" bin
	add 644 0 system_file "kernarium_$name.rc" etc/init
done
add 644 0 system_file kernarium_safe_mode.rc etc/init
