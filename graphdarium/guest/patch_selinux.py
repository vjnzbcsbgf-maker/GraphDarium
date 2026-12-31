#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Let applications start on a kernel without GrapheneOS's per-process flags.

`selinux_android_setcontext2` fails when /proc/self/attr has no
`grapheneos_flags`, which only GrapheneOS's kernel does. The branch to that
failure becomes a NOP, in place: the flags are still set where they exist. The
offset belongs to the pinned release and the instructions are checked.

usage: patch_selinux.py LIBSELINUX
"""

import struct
import sys

NOP = 0xD503201F
BRANCH = 0x19FCC
# bl setgrapheneos_flags; tbnz w0, #31, error
EXPECTED = ((BRANCH - 4, 0xFC000000, 0x94000000), (BRANCH, 0xFFF8001F, 0x37F80000))


def main(path: str) -> None:
    with open(path, "r+b") as library:
        for offset, mask, value in EXPECTED:
            library.seek(offset)
            word = struct.unpack("<I", library.read(4))[0]
            if word & mask != value:
                raise SystemExit(f"{path}: unexpected instruction {word:#010x} at {offset:#x}")
        library.seek(BRANCH)
        library.write(struct.pack("<I", NOP))


main(*sys.argv[1:])
