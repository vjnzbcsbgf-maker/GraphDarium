#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Put GrapheneOS's system, system_ext and product on Andarium's boot image,
# vendor and odm, and write a staged system directory. Run as root on Linux.
# WORK_DIR and OUTPUT_DIR must not exist yet; WORK_DIR is left behind.
# usage: assemble.sh TOOLS_DIR GRAPHENEOS_DIR ANDARIUM_SYSTEM_DIR SETUP_APK WORK_DIR OUTPUT_DIR
set -euo pipefail
shopt -s nullglob
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO=$(CDPATH= cd -- "$HERE/../.." && pwd)
# shellcheck source=graphdarium/guest/guest.env
source "$HERE/guest.env"
TOOLS=$1 GOS=$2 BASE=$3 SETUP=$4 WORK=$5 OUT=$6
LEVEL=${EROFS_LEVEL:-9}
mkdir "$WORK" "$OUT"
mkdir "$WORK"/{base,images,mount,tree} "$OUT"/{boot,guest,root}
T=$WORK/tree

python3 -I "$HERE/split_disk.py" "$BASE/guest" "$WORK/base"
for name in system system_ext product; do
	mount -o loop,ro "$GOS/$name.img" "$WORK/mount"
	cp -a --preserve=all "$WORK/mount" "$T/$name" || { umount "$WORK/mount"; exit 1; }
	umount "$WORK/mount"
	rmdir "$T/$name/lost+found"
done
for name in vendor odm; do
	"$TOOLS/fsck.erofs" --xattrs --extract="$T/$name" "$WORK/base/$name.img" >/dev/null
done

# In place, unlike sed -i: a new file would lose its SELinux label.
edit() { # EXPRESSION FILE...
	local expression=$1 file
	shift
	for file; do
		sed -E "$expression" "$file" >"$WORK/edit"
		cat "$WORK/edit" >"$file"
	done
}

# What serves a Pixel's own hardware, Google's closed components included.
P=${T:?}/product X=${T:?}/system_ext
rm -r -- "${P:?}"/priv-app/{PixelCameraServices,EuiccGoogle,ImsServiceEntitlement} "${P:?}/app/SafetyRegulatoryInfo"
rm -- "${P:?}/etc/vintf/compatibility_matrix.xml"
rm -- "${P:?}"/overlay/{*panther*,Pixel*,Google*,SettingsOverlayG*,SettingsGoogle{Synthetic,Panther}*,SettingsIntelligenceGoogle*,SystemUIG[XS]*,SystemUIGoogleSynthetic*,Udfps*,TrafficLight*,Euicc*,GlanceableHub*,ManagedProvisioningPixel*,ClearCallingSettings*}.apk
rm -r -- "${X:?}"/priv-app/{ShannonRcs,ShannonIms,EuiccGoogleOverlay,EuiccSupportPixel,EuiccSupportPixelPermissions,OemRilService,HbmSVManager,PixelQualifiedNetworksService} \
	"${X:?}"/app/{PersistentBackgroundCameraServices,PixelNfc,OemRilHookService}
rm -- "${X:?}"/etc/init/{init.gs_watchdogd,vendor.google.edgetpu_app_service@1.0-service}.rc \
	"${X:?}/bin/gs_watchdogd" "${X:?}"/bin/hw/vendor.google.edgetpu* \
	"${X:?}"/etc/vintf/manifest/{com.google.pixel.camera.services@1.0-service-google,vendor.google.edgetpu_app_service@1.0-service}.xml
# GrapheneOS's updates are for its own devices.
rm -r -- "$T/system/system/priv-app/Updater"
# Test sensors.
rm -- "${X:?}"/apex/com.android.hardware.biometrics.{face,fingerprint}.virtual.apex

# GrapheneOS is 64-bit alone.
edit 's/^(ro\.(vendor|odm)\.product\.cpu\.abilist)=.*/\1=arm64-v8a/; s/^(ro\.(vendor|odm)\.product\.cpu\.abilist32)=.*/\1=/; s/^ro\.zygote=.*/ro.zygote=zygote64/' \
	"$T/vendor/build.prop" "$T/odm/etc/build.prop"
edit '/^(mmd\.zram|mm\.zram|ro\.strongbox|ro\.quick_start|ro\.postinstall|ro\.product\.ab_ota|ro\.vendor\.camera|ro\.frameworks\.camera2|persist\.vendor|euicc|persist\.radio|ro\.zram_backing|persist\.bluetooth|ro\.bluetooth|ro\.thermal_warmreset|ro\.preventative_fsck|ro\.fuse\.bpf|traced\.relay)/d' \
	"$P/etc/build.prop"
edit 's/^(ro\.product\.(product|system_ext)\.(brand|manufacturer))=.*/\1=GraphDarium/; s/^(ro\.product\.(product|system_ext)\.(device|name))=.*/\1=graphdarium/; s/^(ro\.product\.(product|system_ext)\.model)=.*/\1=GraphDarium Virtual Device/; s/^(ro\.build\.flavor)=.*/\1=graphdarium-user/' \
	"$P/etc/build.prop" "$X/etc/build.prop"
edit 's/^(ro\.product\.(odm|vendor)\.model)=.*/\1=GraphDarium Virtual Device/' "$T/vendor/build.prop" "$T/odm/etc/build.prop"
# It needs a hypervisor.
edit '/^ro\.config\.isolated_compilation_enabled=/d' "$X/etc/build.prop"
# Starting every application from a new runtime takes longer on an emulated CPU
# than Android waits for it, so secure app spawning starts switched off. Even
# without it, GrapheneOS's applications can take longer to open than the
# launcher's multiplier (3 or 5) allows, and Android ends one that was only slow.
printf '%s\n' service.sf.prime_shader_cache=0 ro.adb.secure=1 >>"$X/etc/build.prop"
printf '%s\n' persist.adb.tcp.port=5555 sys.use_memfd=true aaudio.mmap_policy=1 aaudio.mmap_exclusive_policy=1 \
	audio.timecheck.timeout_duration_ms=300000 audio.timecheck.second_chance_duration_ms=200000 \
	apexd.config.use_fiemap=false ro.camera.enableLazyHal=true persist.sys.strictmode.disable=true \
	ro.hw_timeout_multiplier=10 persist.security.exec_spawn=false \
	ro.config.vc_call_vol_steps=15 ro.config.vc_call_vol_default=15 ro.config.media_vol_default=15 \
	ro.config.alarm_vol_default=7 ro.config.system_vol_default=7 ro.config.assistant_vol_default=15 \
	>>"$P/etc/build.prop"
# A guest's memory is a fraction of a Pixel's, and starting an application again
# is what it does slowest: low memory alone ends the oldest cached applications
# and not the ones used last.
printf '%s\n' ro.lmk.lowmem_min_oom_score=920 ro.lmk.psi_partial_stall_ms=200 >>"$P/etc/build.prop"

# A kernel without a BPF JIT or GrapheneOS's own process flags, and the adbd the
# app talks to.
python3 -I "$HERE/patch_selinux.py" "$T/system/system/lib64/libselinux.so"
python3 -I "$HERE/patch_meminfo.py" "$T/system/system/lib64/libmeminfo.so"
"$HERE/repack_tethering.sh" "$TOOLS" "$T/system/system/apex/com.android.tethering.apex" "$WORK/tethering"
"$HERE/repack_compat.sh" "$TOOLS" "$T/system/system/app/AppCompatConfig/AppCompatConfig.apk" "$WORK/compat"
"$TOOLS/fsck.erofs" --extract="$WORK/base/system" "$WORK/base/system.img" >/dev/null
cat "$WORK/base/system/system/apex/com.android.adbd.apex" >"$T/system/system/apex/com.android.adbd.apex"
"$HERE/add_scripts.sh" "$REPO/android/lineage-24/overlay" "$X"
install -d "$X/priv-app/GraphDariumSetup"
install -m 644 "$SETUP" "$X/priv-app/GraphDariumSetup/GraphDariumSetup.apk"
setfattr -n security.selinux -v u:object_r:system_file:s0 "$X/priv-app/GraphDariumSetup"{,/GraphDariumSetup.apk}
cat "$HERE/odm_sepolicy.cil" >>"$T/odm/etc/selinux/odm_sepolicy.cil"
printf '%s\n' 'sys.kernarium.adb.host_connected u:object_r:kernarium_adb_host_prop:s0 exact bool' \
	'ro.boot.kernarium.adb_key u:object_r:kernarium_adb_key_prop:s0 exact string' \
	'persist.sys.kernarium.virtwifi_saved u:object_r:kernarium_wifi_network_prop:s0 exact enum 1 2' \
	'persist.sys.kernarium.timezone_applied u:object_r:kernarium_time_zone_prop:s0 exact string' \
	'persist.sys.kernarium.keyboard_default u:object_r:kernarium_keyboard_default_prop:s0 exact bool' \
	'ro.boot.kernarium.language u:object_r:kernarium_language_boot_prop:s0 exact string' \
	>>"$T/odm/etc/selinux/odm_property_contexts"

# One policy from GrapheneOS's platform and Andarium's vendor, compiled here as
# init would, with the digests init compares before it uses it.
VERSION=$(cat "$T/vendor/etc/selinux/plat_sepolicy_vers.txt")
PLAT=$T/system/system/etc/selinux
sources=()
for file in "$PLAT/plat_sepolicy.cil" "$PLAT/plat_sepolicy_genfs_$VERSION.cil" \
	"$PLAT/mapping/$VERSION.cil" "$PLAT/mapping/$VERSION.compat.cil" \
	"$X/etc/selinux/system_ext_sepolicy.cil" "$X/etc/selinux/mapping/$VERSION.cil" "$X/etc/selinux/mapping/$VERSION.compat.cil" \
	"$P/etc/selinux/product_sepolicy.cil" "$P/etc/selinux/mapping/$VERSION.cil" \
	"$T"/vendor/etc/selinux/{plat_pub_versioned,vendor_sepolicy}.cil "$T/odm/etc/selinux/odm_sepolicy.cil"; do
	[ ! -f "$file" ] || sources+=("$file")
done
"$TOOLS/secilc" -m -M true -G -N -c 30 "${sources[@]}" -o "$WORK/policy" -f /dev/null
compiled=$T/odm/etc/selinux/precompiled_sepolicy
cat "$WORK/policy" >"$compiled"
for digest in "$PLAT/plat" "$X/etc/selinux/system_ext" "$P/etc/selinux/product"; do
	cat "${digest}_sepolicy_and_mapping.sha256" >"$compiled.$(basename "$digest")_sepolicy_and_mapping.sha256"
done

for name in system system_ext product vendor odm; do
	"$TOOLS/mkfs.erofs" "-zzstd,level=$LEVEL" -C65536 --workers="$(nproc)" -T1230768000 --quiet "$WORK/images/$name.img" "$T/$name"
done
mv -- "$WORK/base/init_boot.img" "$WORK/base/recovery.img" "$WORK/images/"
ANDROID=$REPO/android/lineage-24
python3 "$ANDROID/tools/ubd-disk.py" assemble --policy "$ANDROID/support/image/disk-policy.json" \
	--images-dir "$WORK/images" --output-dir "$WORK/disk"
mv -- "$WORK/disk/partition-layout.json" "$WORK/disk/system.img" "$OUT/guest/"
cp -- "$BASE/boot/kernel-command-line.txt" "$OUT/boot/"
cp -- "$BASE"/root/* "$OUT/root/"
python3 -I "$HERE/write_manifest.py" "$BASE/release-manifest.json" "$OUT" "$GOS_BUILD_ID" "$GOS_VERSION" "$GOS_SECURITY_PATCH"
