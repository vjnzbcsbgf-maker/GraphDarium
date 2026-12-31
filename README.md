<img src="graphdarium/logo/graphdarium.svg" width="96" alt="">

# GraphDarium

A fork of [Andarium](https://github.com/imxieyi/Kernarium), which runs Android on iPhone and iPad, whose Android is made from an official GrapheneOS release instead of LineageOS.

**Status:** experimental. The [releases](https://github.com/vjnzbcsbgf-maker/GraphDarium/releases) hold an IPA with no signing identity, for tools that sign on install. Its Android is a modified, unofficial system: not GrapheneOS, and not supported by the GrapheneOS project.

## Build

The [`IPA` workflow](.github/workflows/ipa.yml) makes the Android system from a pinned GrapheneOS release and the drivers of the pinned upstream IPA ([`graphdarium/guest`](graphdarium/guest/README.md)), translates its libraries ahead of time, builds the application from this source on upstream's runtime frameworks ([`graphdarium/scripts/base.env`](graphdarium/scripts/base.env)) and publishes a pre-release. The [`Translation` workflow](.github/workflows/translation.yml) compares the translated libraries with the interpreter.

## Limits

A guest inside an iOS application cannot have GrapheneOS's hardware-backed protections: verified boot, hardware attestation and memory tagging.

The rest of the documentation is upstream's: [`docs/`](docs/README.md).

## License

GPL-2.0-or-later, except where a file's SPDX header says otherwise; see [`LICENSES/`](LICENSES/). Andarium and Kernarium are by imxieyi and contributors. GraphDarium is an independent project, not affiliated with or endorsed by GrapheneOS, LineageOS or Andarium's author.
