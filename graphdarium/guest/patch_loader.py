#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Let the network BPF loader in an APEX payload run on a kernel without a BPF JIT.

The guest's kernel interprets BPF programs. Three branches of the loader become
NOPs, in place: the two for a JIT sysctl it cannot write and the one for a
program whose translated length is zero. The offsets belong to the pinned
release, and each instruction is checked before it is replaced.

usage: patch_loader.py APEX_PAYLOAD
"""

import struct
import subprocess
import sys

BLOCK = 4096
NOP = 0xD503201F
LOADER = "/bin/netbpfload"
# File offset, mask and value of the instruction that must be there.
SITES = (
    (0x67BC, 0x7F00001F, 0x36000000),  # tbz w0, #0 after bpf_jit_enable
    (0x67D8, 0x7F00001F, 0x36000000),  # tbz w0, #0 after bpf_jit_kallsyms
    (0x97EC, 0xFF00001F, 0x5400000A),  # b.ge to "Kernel eBPF JIT failure"
)


def debugfs(image: str, command: str) -> bytes:
    return subprocess.run(["debugfs", "-R", command, image], check=True, capture_output=True).stdout


def main(image: str) -> None:
    loader = debugfs(image, f"cat {LOADER}")
    blocks = [int(value) for value in debugfs(image, f"blocks {LOADER}").split()]
    with open(image, "r+b") as payload:
        for offset, mask, value in SITES:
            word = struct.unpack_from("<I", loader, offset)[0]
            if word & mask != value:
                raise SystemExit(f"{LOADER}: unexpected instruction {word:#010x} at {offset:#x}")
            position = blocks[offset // BLOCK] * BLOCK + offset % BLOCK
            payload.seek(position)
            if payload.read(4) != loader[offset : offset + 4]:
                raise SystemExit(f"{LOADER}: the block map does not match")
            payload.seek(position)
            payload.write(struct.pack("<I", NOP))


main(*sys.argv[1:])
