"""Generate or verify mod UI settings from the compiled typed definitions."""

from __future__ import annotations

import argparse
import json
import os
import subprocess
from pathlib import Path
from typing import cast


class Options(argparse.Namespace):
    generate: bool = False


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    _ = mode.add_argument("--generate", action="store_true")
    _ = mode.add_argument("--check", action="store_true")
    args = parser.parse_args(namespace=Options())
    root = Path(__file__).resolve().parent.parent
    exported = subprocess.check_output(
        [os.environ.get("LUA", "lua"), "scripts/export_settings.lua"], cwd=root, encoding="utf-8"
    )
    expected = cast(object, json.loads(exported))
    if not isinstance(expected, list):
        raise TypeError("Expected an array of exported mod settings")
    manifest_path = root / "mod.json"
    manifest = cast(dict[str, object], json.loads(manifest_path.read_text(encoding="utf-8")))
    if manifest["params"] == expected:
        return
    if not args.generate:
        raise SystemExit("Stale mod settings: run scripts/validate.sh --generate")
    manifest["params"] = expected
    _ = manifest_path.write_text(json.dumps(manifest, indent=4, ensure_ascii=False) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
