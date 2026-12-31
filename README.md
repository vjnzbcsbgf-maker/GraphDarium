<img src="graphdarium/logo/graphdarium.svg" width="96" alt="">

# GraphDarium

A fork of [Andarium](https://github.com/imxieyi/Kernarium), which runs Android on iPhone and iPad, that aims to run a guest built from the GrapheneOS sources instead of LineageOS.

**Status:** the application is built and published here. Its Android system is still Andarium's LineageOS 24 image; a GrapheneOS-based image does not exist yet.

## Build

The [`IPA` workflow](.github/workflows/ipa.yml) builds the application from this source and publishes it as a pre-release. It reuses the runtime frameworks and system image of the pinned upstream release ([`graphdarium/scripts/base.env`](graphdarium/scripts/base.env)).

An Android image needs an x86_64 Linux builder with 64 GiB of memory and 400 GiB of free disk ([`android/lineage-24`](android/lineage-24/README.md)).

## Limits

A guest inside an iOS application cannot have GrapheneOS's hardware-backed protections: verified boot, hardware attestation and memory tagging.

The rest of the documentation is upstream's: [`docs/`](docs/README.md).

## License

GPL-2.0-or-later, except where a file's SPDX header says otherwise; see [`LICENSES/`](LICENSES/). Andarium and Kernarium are by imxieyi and contributors. GraphDarium is an independent project, not affiliated with or endorsed by GrapheneOS, LineageOS or Andarium's author.
