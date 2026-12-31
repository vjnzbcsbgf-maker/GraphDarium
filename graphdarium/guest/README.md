# GrapheneOS-based guest

Assembles the system image GraphDarium embeds: `system`, `system_ext` and
`product` of a signed GrapheneOS release for the Pixel 7, on the boot image,
`vendor` and `odm` of the Andarium release the application is built from.
Neither project builds or endorses the result.

- `guest.env` pins the GrapheneOS release, its signing key and the host tools.
- `tools.sh`, `fetch.sh` and `assemble.sh` run in that order on Linux, the last
  one as root; the [IPA workflow](../../.github/workflows/ipa.yml) is the
  canonical use.
- `translate.sh` makes the [ahead-of-time code](../../tools/aot/README.md) of
  GrapheneOS's libraries, which replaces the Andarium release's, and
  `stamp_translation.py` binds it to the one system it ships with. The
  [translation workflow](../../.github/workflows/translation.yml) compares it
  with the interpreter. The system server's compiled Java is left out: it is
  larger than one unit of a blob.
- The assembly removes what serves a Pixel's hardware, Google's closed
  components included, and GrapheneOS's updater, and compiles one enforcing SELinux policy from both
  systems.
- Five files of `system` differ from GrapheneOS's. The network BPF loader
  accepts a kernel without a BPF JIT ([`patch_loader.py`](patch_loader.py)); its
  APEX is signed with a key made for the build and thrown away. `libselinux`
  starts applications on a kernel without GrapheneOS's per-process flags
  ([`patch_selinux.py`](patch_selinux.py)), and `libmeminfo` reports an absent
  GPU memory map instead of aborting ([`patch_meminfo.py`](patch_meminfo.py)).
  The application compatibility list exempts its applications from secure app
  spawning ([`patch_compat.py`](patch_compat.py)); its package is signed as the
  APEX is. `adbd` is Andarium's, which the application talks to.
- `system_ext` also carries Andarium's start scripts ([`add_scripts.sh`](add_scripts.sh)):
  they join the virtual Wi-Fi, take the host's language and time zone, and free
  the memory of applications that only ran at boot.
- [`setup`](setup) is a privileged application that puts the screen lock in place
  of the setup wizard's biometric step, which never ends on a device without a
  biometric sensor.
- The manifest marks the image an unsigned proof, so the application never
  starts it on data another system wrote.

GrapheneOS's kernel, verified boot, hardware attestation, memory tagging and
updates do not exist in the guest, and the per-application restrictions its
kernel enforces (dynamic code loading, native debugging) have no effect. Secure
app spawning starts switched off, because of its cost on an emulated CPU. The
guest helpers of Andarium's own `system` (speech, clipboard, text messages,
display edges, 32-bit applications) are absent.
