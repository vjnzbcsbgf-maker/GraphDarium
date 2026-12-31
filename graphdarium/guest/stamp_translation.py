#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Bind a translation to the staged system it is shipped with.

The runtime uses a blob only with the release its header names, by the digests
of the release's manifest and system partition (tools/aot/rewrite.py). The
application shows the notices of the libraries the blob was made from.

usage: stamp_translation.py TRANSLATION_DIR SYSTEM_DIR ACKNOWLEDGEMENTS_JSON
"""

import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "tools/aot"), str(ROOT / "Andarium/scripts")]
sys.dont_write_bytecode = True

import acknowledgements  # noqa: E402
import rewrite  # noqa: E402

# Where rewrite.build_blob writes the release: its ID, then the two digests.
ID_AT, ID_BYTES, DIGESTS_AT = 0x30, 96, 0x90


def main(translation: str, system: str, resource: str) -> None:
    manifest = (Path(system) / "release-manifest.json").read_bytes()
    release = json.loads(manifest)["release_id"].encode()
    layout = json.loads((Path(system) / "guest/partition-layout.json").read_text())
    [partition] = [p for p in layout["system_disk"]["partitions"] if p["name"] == "system"]
    if len(release) >= ID_BYTES:
        raise SystemExit("the release ID does not fit the header")
    with open(Path(translation) / "blob.bin", "r+b") as blob:
        if blob.read(len(rewrite.ENTRY_MAGIC)) != rewrite.ENTRY_MAGIC:
            raise SystemExit("not a translation blob")
        blob.seek(ID_AT)
        blob.write(release.ljust(ID_BYTES, b"\0"))
        blob.seek(DIGESTS_AT)
        blob.write(hashlib.sha256(manifest).digest() + bytes.fromhex(partition["sha256"]))

    licences = (Path(translation) / "licences.json").read_bytes()
    document = json.loads(Path(resource).read_text(encoding="utf-8"))
    [project] = [p for p in document["projects"] if p["id"] == acknowledgements.TRANSLATED_ID]
    project["texts"] = acknowledgements.notices_of(json.loads(licences))
    document["generated_from"][acknowledgements.AOT_LICENCES_KEY] = hashlib.sha256(licences).hexdigest()
    Path(resource).write_text(acknowledgements.render(document), encoding="utf-8")
    print(f"bound to {release.decode()}")


main(*sys.argv[1:])
