#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Exempt the applications GrapheneOS knows from secure app spawning.

An application in GrapheneOS's compatibility list gets secure app spawning
whatever the system's setting, unless the list exempts it. This sets the
exemption in every entry, in place. An application's own switch still wins.

usage: patch_compat.py APP_COMPAT_CONFIGS_PB
"""

import sys
from pathlib import Path

CONFIGS, SETTINGS, CHANGES = 1, 2, 5  # field numbers of the list, an entry and its settings
EXEMPTION = 1 << 7
VARINT, BYTES = 0, 2


def read_varint(data: bytes, at: int) -> tuple[int, int]:
    value = shift = 0
    while True:
        byte = data[at]
        value |= (byte & 0x7F) << shift
        at, shift = at + 1, shift + 7
        if byte < 0x80:
            return value, at


def varint(value: int) -> bytes:
    out = bytearray()
    while value > 0x7F:
        out.append(value & 0x7F | 0x80)
        value >>= 7
    out.append(value)
    return bytes(out)


def fields(data: bytes) -> list[tuple[int, int, int | bytes]]:
    at, found = 0, []
    while at < len(data):
        key, at = read_varint(data, at)
        value, at = read_varint(data, at)
        if key & 7 == BYTES:
            found.append((key >> 3, BYTES, data[at : at + value]))
            at += value
        elif key & 7 == VARINT:
            found.append((key >> 3, VARINT, value))
        else:
            raise SystemExit(f"unexpected wire type {key & 7}")
    return found


def message(content: list[tuple[int, int, int | bytes]]) -> bytes:
    out = b""
    for number, wire, value in content:
        out += varint(number << 3 | wire)
        out += varint(value) if wire == VARINT else varint(len(value)) + value
    return out


def exempt(settings: bytes) -> bytes:
    content = fields(settings)
    changes = next((value for number, _, value in content if number == CHANGES), 0)
    return message([field for field in content if field[0] != CHANGES] + [(CHANGES, VARINT, changes | EXEMPTION)])


def main(path: str) -> None:
    configs = fields(Path(path).read_bytes())
    patched = []
    for number, wire, entry in configs:
        content = fields(entry)
        if number != CONFIGS or [field[0] for field in content].count(SETTINGS) != 1:
            raise SystemExit(f"{path}: not the expected list")
        patched.append(
            (number, wire, message([(n, w, exempt(v) if n == SETTINGS else v) for n, w, v in content]))
        )
    Path(path).write_bytes(message(patched))


main(*sys.argv[1:])
