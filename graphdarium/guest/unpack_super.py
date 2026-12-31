#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Write the system, system_ext and product partitions of a raw super image.

usage: unpack_super.py SUPER OUTPUT_DIR
"""

import struct
import sys

WANTED = {"system_a": "system", "system_ext_a": "system_ext", "product_a": "product"}
SECTOR = 512


def main(path: str, output: str) -> None:
    with open(path, "rb") as disk:
        disk.seek(4096)
        if struct.unpack("<I", disk.read(4))[0] != 0x616C4467:
            raise SystemExit("not a super image")
        disk.seek(4096 * 3)
        metadata = disk.read(65536)
        if struct.unpack("<I", metadata[:4])[0] != 0x414C5030:
            raise SystemExit("the super image has no partition table")
        header = struct.unpack("<I", metadata[8:12])[0]

        def rows(index: int) -> list[bytes]:
            offset, count, size = struct.unpack_from("<III", metadata, 80 + index * 12)
            start = header + offset
            return [metadata[start + n * size : start + (n + 1) * size] for n in range(count)]

        extents = [struct.unpack("<QIQ", row[:20]) for row in rows(1)]
        for row in rows(0):
            name = row[:36].rstrip(b"\0").decode()
            _, first, count = struct.unpack("<III", row[36:48])
            if name not in WANTED:
                continue
            with open(f"{output}/{WANTED[name]}.img", "wb") as image:
                for sectors, kind, start in extents[first : first + count]:
                    if kind != 0:
                        raise SystemExit(f"{name} has an extent that is not linear")
                    disk.seek(start * SECTOR)
                    left = sectors * SECTOR
                    while left:
                        block = disk.read(min(left, 1 << 24))
                        if not block:
                            raise SystemExit(f"{name} is truncated")
                        image.write(block)
                        left -= len(block)


main(*sys.argv[1:])
