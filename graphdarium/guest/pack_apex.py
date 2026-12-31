#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Pack an unpacked APEX with every entry stored and aligned: the payload to a
page, for the loop device, and the rest to four bytes, for the package manager.
Each entry has the alignment field that makes apksigner keep its alignment.

usage: pack_apex.py DIRECTORY OUTPUT
"""

import struct
import sys
import zipfile
from pathlib import Path

PAYLOAD = "apex_payload.img"
LOCAL_HEADER = 30
FIELD = 6


def main(source: str, output: str) -> None:
    root = Path(source)
    names = sorted(path.relative_to(root).as_posix() for path in root.rglob("*") if path.is_file())
    with open(output, "wb") as file, zipfile.ZipFile(file, "w", zipfile.ZIP_STORED) as archive:
        for name in names:
            alignment = 4096 if name == PAYLOAD else 4
            entry = zipfile.ZipInfo(name, (2009, 1, 1, 0, 0, 0))
            padding = -(file.tell() + LOCAL_HEADER + len(name) + FIELD) % alignment
            entry.extra = struct.pack("<HHH", 0xD935, FIELD - 4 + padding, alignment) + bytes(padding)
            archive.writestr(entry, (root / name).read_bytes())


main(*sys.argv[1:])
