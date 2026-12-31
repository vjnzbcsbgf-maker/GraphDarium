**Experimental.** The Android system in this preview is assembled from the official GrapheneOS release for the Pixel 7 on [Andarium 1.4](https://github.com/imxieyi/Kernarium/releases/tag/andarium-1.4)'s drivers. It is a modified, unofficial system: not GrapheneOS, and not supported by the GrapheneOS project.

Before installing:

- It cannot start on the data of an earlier preview. Erase that Android in the app, or install this one apart. Erasing deletes what is inside that Android.
- The first start takes several minutes: GrapheneOS compiles its applications in advance.
- Tested in an emulated arm64 machine only, where Android starts to completion. Not yet tested on an iPhone, whose graphics path the emulated machine does not have.

What it does not have:

- GrapheneOS's own kernel. Its hardened features are absent, and two switches of an application's *Exploit protection* settings, dynamic code loading and native code debugging, show but do not restrict anything.
- *Secure app spawning*, which starts switched off: on an emulated processor it takes longer than Android waits for an application. It can be switched on in Settings, for the system or for one application, at that price.
- Verified boot, hardware attestation, memory tagging and GrapheneOS updates. They need a Pixel's hardware or GrapheneOS's signature.
- Andarium's helpers inside Android: clipboard sync, speech, text messages, screen edges and 32-bit applications.

Needs iOS 26 or later and an A14 or newer. The Increased Memory Limit entitlement is optional: without it, Android gets less memory. The IPA has no signing identity: AltStore, SideStore or LiveContainer signs it on install.

GraphDarium is not affiliated with GrapheneOS, LineageOS or the author of Andarium.
