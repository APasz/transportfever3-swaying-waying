"""Check sway adaptation and rest geometry for vanilla content or an author's models."""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import tempfile
import zipfile
from dataclasses import dataclass, field
from pathlib import Path, PurePosixPath
from typing import cast

NAMESPACE = re.compile(r"[\w.-]+")
RAIL_FOLDERS = {("vehicle", "train"), ("vehicle", "waggon"), ("vehicle", "tram")}
REPOSITORY = Path(__file__).resolve().parents[1]
DEFAULT_GAME_DIR = Path.home() / ".local/share/Steam/steamapps/common/Transport Fever 3"


@dataclass
class Options:
    target: Path | None = None
    dependency: list[Path] = field(default_factory=list)
    namespace: str | None = None
    strict: bool = False
    verbose: bool = False
    game_dir: Path = Path(os.environ.get("TPF3_GAME_DIR", DEFAULT_GAME_DIR))


@dataclass(frozen=True)
class Mod:
    namespace: str
    content: Path

    def resource(self, path: Path) -> str:
        return f"{self.namespace}::/{path.relative_to(self.content).as_posix()}"


def lua_string(value: str) -> str:
    escaped: list[str] = []
    for character in value:
        if character in ('"', "\\"):
            escaped.append("\\" + character)
        elif ord(character) < 32 or ord(character) == 127:
            escaped.append(f"\\{ord(character):03d}")
        else:
            escaped.append(character)
    return '"' + "".join(escaped) + '"'


def read_mod_id(manifest: Path) -> str:
    metadata = cast(object, json.loads(manifest.read_text(encoding="utf-8-sig")))
    match metadata:
        case {"modId": str(mod_id)} if NAMESPACE.fullmatch(mod_id):
            return mod_id
        case _:
            raise ValueError(f"Invalid modId in {manifest}")


def read_mod(path: Path, namespace: str | None = None) -> Mod:
    folder = path.parent if path.is_file() else path
    for parent in (folder, *folder.parents):
        manifest = parent / "mod.json"
        if manifest.is_file():
            mod_id = read_mod_id(manifest)
            if namespace is not None and namespace != mod_id:
                raise ValueError(f"--namespace conflicts with {manifest}: {mod_id}")
            content = parent / "content"
            return Mod(mod_id, content if content.is_dir() else parent)
    if not path.is_file() or path.suffix != ".mdl":
        raise ValueError(f"No mod.json found for {path}; a standalone target must be a .mdl file")
    mod_id = "author_model" if namespace is None else namespace
    if not NAMESPACE.fullmatch(mod_id):
        raise ValueError(f"Invalid namespace: {mod_id}")
    return Mod(mod_id, folder)


def extract_base(game: Path, staging: Path, include_models: bool) -> list[str]:
    base = game / "base/content"
    resources: set[str] = set()

    def destination(path: PurePosixPath) -> Path | None:
        if include_models and path.suffix == ".mdl" and path.parts[:2] in RAIL_FOLDERS:
            resources.add("::/" + path.as_posix())
        elif path.suffix not in (".lua", ".tl"):
            return None
        target = staging / path
        target.parent.mkdir(parents=True, exist_ok=True)
        return target

    if not base.is_dir():
        if include_models:
            raise ValueError(f"Game content not found: {base}; use --game-dir")
        return []
    for archive in sorted(base.rglob("*.zip")):
        folder = PurePosixPath(archive.parent.relative_to(base))
        with zipfile.ZipFile(archive) as zipped:
            for member in zipped.infolist():
                if member.is_dir():
                    continue
                relative = PurePosixPath(member.filename)
                if relative.is_absolute() or ".." in relative.parts:
                    raise ValueError(f"Invalid archive member: {archive}: {member.filename}")
                target = destination(folder / relative)
                if target is not None:
                    with zipped.open(member) as source_file, target.open("wb") as output:
                        shutil.copyfileobj(source_file, output)
    # Unpacked game content takes precedence over archived resources.
    for source in base.rglob("*"):
        if not source.is_file():
            continue
        target = destination(PurePosixPath(source.relative_to(base)))
        if target is not None:
            _ = shutil.copyfile(source, target)
    return sorted(resources)


def lua_environment() -> dict[str, str]:
    environment = os.environ.copy()
    compiler = shutil.which(os.environ.get("TL", "tl"))
    if compiler is None:
        candidate = Path.home() / ".luarocks/bin/tl"
        compiler = str(candidate) if candidate.is_file() else None
    if compiler:
        # Teal is pure Lua; expose its installation to a different standalone Lua version.
        share = Path(compiler).absolute().parent.parent / "share/lua"
        paths = [
            str(folder / pattern) for folder in sorted(share.glob("*")) for pattern in ("?.lua", "?/init.lua")
        ]
        environment["LUA_PATH"] = ";".join([*paths, environment.get("LUA_PATH", ";;")])
    return environment


def require_models(resources: list[str]) -> list[str]:
    if not resources:
        raise ValueError("No model files found")
    return resources


def discover_models(target: Path, namespace: str | None) -> tuple[Mod, list[str]]:
    if not target.exists():
        raise ValueError(f"Target not found: {target}")
    if target.is_file() and target.suffix != ".mdl":
        raise ValueError(f"Target must be a .mdl file: {target}")
    owner = read_mod(target, namespace)
    folder = owner.content if owner.content.is_relative_to(target) else target
    models = (
        [target] if target.is_file() else sorted(path for path in folder.rglob("*.mdl") if path.is_file())
    )
    return owner, require_models([owner.resource(model) for model in models])


def resource_roots(mods: list[Mod]) -> dict[str, Path]:
    roots: dict[str, Path] = {}
    for mod in mods:
        if mod.namespace == "apasz_swaying_waying":
            raise ValueError(
                "The checker loads Swaying Waying from this checkout; do not supply it as a dependency"
            )
        if mod.namespace in roots and roots[mod.namespace] != mod.content:
            raise ValueError(f"Conflicting resource namespace: {mod.namespace}")
        roots[mod.namespace] = mod.content
    return roots


def lua_manifest(
    roots: dict[str, Path], resources: list[str], *, strict: bool, verbose: bool, author: bool
) -> str:
    folders = ",".join(f"[{lua_string(name)}]={lua_string(str(root))}" for name, root in roots.items())
    models = ",".join(map(lua_string, resources))
    return (
        "return {\n"
        f"roots = {{{folders}}},\n"
        f"resources = {{{models}}},\n"
        f"strict = {json.dumps(strict)}, verbose = {json.dumps(verbose)}, author = {json.dumps(author)}\n"
        "}\n"
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    _ = parser.add_argument(
        "target",
        nargs="?",
        type=Path,
        help=".mdl file, mod directory, or content directory; omit for vanilla",
    )
    _ = parser.add_argument(
        "--dependency",
        action="append",
        type=Path,
        help="mod directory supplying required resources; repeat as needed",
    )
    _ = parser.add_argument("--namespace", help="resource namespace for a standalone .mdl without mod.json")
    _ = parser.add_argument(
        "--strict", action="store_true", help="also fail on skipped rail models or adaptation warnings"
    )
    _ = parser.add_argument(
        "--verbose", action="store_true", help="show per-LOD adaptation details and resource diagnostics"
    )
    _ = parser.add_argument("--game-dir", type=Path)
    args = parser.parse_args(namespace=Options())
    target = args.target.resolve() if args.target else None
    if args.namespace is not None and target is None:
        parser.error("--namespace requires a target model")
    try:
        mods: list[Mod] = []
        for dependency in args.dependency:
            if not dependency.is_dir():
                raise ValueError(f"Dependency directory not found: {dependency}")
            mods.append(read_mod(dependency.resolve()))
        resources: list[str] = []
        if target is not None:
            owner, resources = discover_models(target, args.namespace)
            mods.append(owner)
        roots = resource_roots(mods)
        with tempfile.TemporaryDirectory(prefix="swaying-models-") as directory:
            staging = Path(directory)
            roots[""] = staging / "base"
            vanilla_resources = extract_base(args.game_dir, roots[""], target is None)
            if target is None:
                resources = require_models(vanilla_resources)
            manifest = staging / "models.lua"
            _ = manifest.write_text(
                lua_manifest(
                    roots, resources, strict=args.strict, verbose=args.verbose, author=target is not None
                ),
                encoding="utf-8",
            )
            completed = subprocess.run(
                [os.environ.get("LUA", "lua"), "scripts/check_game_models.lua", str(manifest)],
                cwd=REPOSITORY,
                env=lua_environment(),
                check=False,
            )
            return completed.returncode
    except (OSError, ValueError, zipfile.BadZipFile) as error:
        parser.error(str(error))


if __name__ == "__main__":
    raise SystemExit(main())
