**Experimental.** The Android system in this preview is assembled from the official GrapheneOS release for the Pixel 7 on [Andarium 1.4](https://github.com/imxieyi/Kernarium/releases/tag/andarium-1.4)'s drivers. It is a modified, unofficial system: not GrapheneOS, and not supported by the GrapheneOS project.

New in this preview:

- The first setup can be finished. It used to return to *Location services* for ever, because its next step needs a fingerprint or face sensor; it now offers the screen lock there, which can be skipped.
- The libraries GrapheneOS runs most are translated to the iPhone's instructions in advance, as Andarium does with LineageOS's. Until now every instruction was translated while it ran.
- Applications that open slowly are no longer closed as if they had stopped. Earlier previews gave them less time than Andarium does.
- Android keeps the applications used last open for longer when memory is short, instead of closing each one as soon as it leaves the screen.
- GrapheneOS's updater is gone: its updates are for Pixels.

Before installing:

- It cannot start on the data of an earlier preview. Erase that Android in the app, or install this one apart. Erasing deletes what is inside that Android.
- The first start takes several minutes: GrapheneOS compiles its applications in advance.
- Earlier previews start and run on an iPhone. Each new one is tested in an emulated arm64 machine only, which does not have the iPhone's graphics path.

What it does not have:

- GrapheneOS's own kernel. Its hardened features are absent, and two switches of an application's *Exploit protection* settings, dynamic code loading and native code debugging, show but do not restrict anything.
- *Secure app spawning*, which starts switched off: on an emulated processor it takes longer than Android waits for an application. It can be switched on in Settings, for the system or for one application, at that price.
- Verified boot, hardware attestation, memory tagging and GrapheneOS updates. They need a Pixel's hardware or GrapheneOS's signature.
- Andarium's helpers inside Android: clipboard sync, speech, text messages, screen edges and 32-bit applications.

Needs iOS 26 or later and an A14 or newer. Give Android 2.5 GiB of memory or more: with 1.5 GiB, which the app chooses without the Increased Memory Limit entitlement, it spent most of its time moving memory in tests and stopped responding. The IPA has no signing identity: AltStore, SideStore or LiveContainer signs it on install.

GraphDarium is not affiliated with GrapheneOS, LineageOS or the author of Andarium.
