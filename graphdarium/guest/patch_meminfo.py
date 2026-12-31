#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Let the framework run without the kernel's per-process GPU memory map.

The guest's kernel has no tracing BPF programs, so nothing creates the
`gpu_mem_total` map. The map's constructor aborts system_server over it, though
its callers handle an unavailable map. The branch to that abort goes to the
function's return instead. The offset belongs to the pinned release and the
instruction is checked.

usage: patch_meminfo.py LIBMEMINFO
"""

import struct
import sys

BRANCH = 0x1C184
ABORT = 0x37F80E08  # tbnz w8, #31, abort
RETURN = 0x37F80CE8  # tbnz w8, #31, the epilogue


def main(path: str) -> None:
    with open(path, "r+b") as library:
        library.seek(BRANCH)
        word = struct.unpack("<I", library.read(4))[0]
        if word != ABORT:
            raise SystemExit(f"{path}: unexpected instruction {word:#010x} at {BRANCH:#x}")
        library.seek(BRANCH)
        library.write(struct.pack("<I", RETURN))


main(*sys.argv[1:])
