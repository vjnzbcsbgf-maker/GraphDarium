#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Write each partition of a staged system disk to a file and check its digest.

usage: split_disk.py GUEST_DIR OUTPUT_DIR
"""

import hashlib
import json
import sys
from pathlib import Path


def main(guest: str, output: str) -> None:
    layout = json.loads((Path(guest) / "partition-layout.json").read_text())
    with open(Path(guest) / "system.img", "rb") as disk:
        for partition in layout["system_disk"]["partitions"]:
            disk.seek(partition["start_bytes"])
            data = disk.read(partition["size_bytes"])
            if hashlib.sha256(data[: partition["image_bytes"]]).hexdigest() != partition["sha256"]:
                raise SystemExit(f"{partition['name']} does not match the layout")
            (Path(output) / f"{partition['name']}.img").write_bytes(data)


main(*sys.argv[1:])
