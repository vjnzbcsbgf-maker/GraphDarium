#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Write the manifest of the assembled guest from the base image's.

It is marked an unsigned proof, so the application never starts it on data
another system wrote (`InstanceRules.decide`), and of the base image's optional
features it declares only those the guest has.

usage: write_manifest.py BASE_MANIFEST SYSTEM_DIR BUILD_ID GRAPHENEOS_VERSION SECURITY_PATCH
"""

import json
import sys
from pathlib import Path


def main(base: str, system: str, build: str, version: str, patch: str) -> None:
    root = Path(system)
    source = json.loads(Path(base).read_text())
    layout = json.loads((root / "guest/partition-layout.json").read_text())
    digest = layout["system_disk"]["sha256"]
    keep = ("schema_version", "product_family", "kernel", "root")
    manifest = {key: source[key] for key in keep if key in source}
    manifest["acceptance"] = "unsigned-proof"
    manifest["release_id"] = f"graphdarium-{version}-{digest[:8]}"
    manifest["android"] = {
        "abi_list": ["arm64-v8a"],
        "boot_options": ["safe_mode"],
        "build_id": build,
        "build_number": 1,
        "build_variant": "user",
        "major": source["android"]["major"],
        "product": "graphdarium",
        "sdk": source["android"]["sdk"],
        "security_patch": patch,
        "fingerprint": f"GraphDarium/graphdarium/graphdarium:17/{build}/{version}:user/release-keys",
    }
    manifest["producer"] = {"system_disk_sha256": digest}
    manifest["inventory"] = [
        {"path": path.relative_to(root).as_posix(), "size": path.stat().st_size}
        for path in sorted(root.rglob("*"))
        if path.is_file()
    ]
    (root / "release-manifest.json").write_text(json.dumps(manifest, indent=1, sort_keys=True) + "\n")
    print(manifest["release_id"])


main(*sys.argv[1:])
