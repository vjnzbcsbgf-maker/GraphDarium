#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Record what the relinked framework of translated libraries was built from.

usage: record_translation.py FRAMEWORK TRANSLATION_DIR

stage-base.sh links the framework from this commit's sources and the given
translation, so the record its upstream copy carries no longer describes it.
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts"))
import packaged_runtime as record  # noqa: E402


def main() -> None:
    framework, translation = Path(sys.argv[1]), Path(sys.argv[2])
    family = record.family_of(framework.name.removesuffix(".framework"))
    identity = record.macho_identity(record.runtime_binary(framework))
    commit = record.head_commit(ROOT)
    if family is None or identity is None or commit is None:
        sys.exit(f"{framework.name} cannot be recorded: no known family, executable or commit")
    tree = record.Tree(ROOT)
    if changed := tree.uncommitted(family):
        sys.exit(f"runtime inputs have uncommitted changes: {record.listed(changed)}")
    external = {"aot": record.path_digest(translation)}
    stamp = record.make_record(
        framework, identity, commit, tree.digest(family), external, [], "", False
    )
    record.write_stamp(framework, stamp)


if __name__ == "__main__":
    main()
