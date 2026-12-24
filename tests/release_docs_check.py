"""Check the offline guides, the settings table and translation revisions."""

from __future__ import annotations

import hashlib
import json
import os
import re
from collections import Counter
from pathlib import Path
from typing import TypedDict, cast
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
RELEASE = ROOT / "release"
GUIDES = RELEASE / "docs"
INDEX = RELEASE / "readme.md"
NAMES = (INDEX.name, "vehicles.md", "tracks.md")
LINK = re.compile(r"\]\(([^)]+)\)")
CODE = re.compile(r"```.*?```|`[^`\n]+`", re.DOTALL)
REVISION = re.compile(r"\n<!-- en: ([a-f0-9]{64}) -->\n\Z")


class Setting(TypedDict):
    name: str
    values: list[str]
    defaultIndex: int


def check_lowercase_paths() -> None:
    for directory in (RELEASE, ROOT / "content", ROOT / "_metadata"):
        for path in directory.rglob("*"):
            if path.name != path.name.lower():
                raise ValueError(
                    f"Use lowercase release paths: {path.relative_to(ROOT)}"
                )


def local_links(path: Path, text: str) -> set[Path]:
    links: set[Path] = set()
    for match in LINK.finditer(text):
        target = match[1]
        if target.startswith("https://"):
            continue
        if target != target.lower():
            raise ValueError(f"{path}: use a lowercase release link for {target}")
        destination = (path.parent / target).resolve()
        if not destination.is_relative_to(RELEASE) or not destination.is_file():
            raise ValueError(f"{path}: broken release link {target}")
        links.add(destination)
    return links


def check_settings(
    path: Path, text: str, labels: dict[str, str], settings: list[Setting]
) -> None:
    table = next(section for section in text.split("\n\n") if section.startswith("|"))
    actual = [
        tuple(cell.strip() for cell in row.split("|")[1:3])
        for row in table.splitlines()[2:]
    ]
    expected: list[tuple[str, str]] = []
    for setting in settings:
        default = setting["values"][setting["defaultIndex"]]
        expected.append((labels[setting["name"]], labels.get(default, default)))
    if actual != expected:
        raise ValueError(f"{path}: setting names or defaults differ from the game")


def check_translation(path: Path, text: str, english: str) -> None:
    digest = hashlib.sha256(english.encode()).hexdigest()
    revision = REVISION.search(text)
    if not revision or revision[1] != digest:
        raise ValueError(
            f"{path}: review the English changes, then update the en marker to {digest}"
        )
    if Counter(CODE.findall(english)) != Counter(CODE.findall(text)):
        raise ValueError(f"{path}: code examples or identifiers differ from English")
    structure = r"^(?:## |\| |- |\d+\. )"
    if re.findall(structure, text, re.MULTILINE) != re.findall(
        structure, english, re.MULTILINE
    ):
        raise ValueError(f"{path}: check the translated sections, tables and lists")


def main() -> None:
    check_lowercase_paths()
    catalogues = cast(
        dict[str, dict[str, str]],
        json.loads((ROOT / "strings.json").read_text(encoding="utf-8")),
    )
    settings = cast(
        list[Setting],
        json.loads((ROOT / "mod.json").read_text(encoding="utf-8"))["params"],
    )
    if game_dir := os.environ.get("TPF3_GAME_DIR"):
        archive = Path(game_dir) / "base/content/locale.zip"
        with ZipFile(archive) as game:
            locales = {
                m[1]
                for name in game.namelist()
                if (m := re.fullmatch(r"locale/([^/]+)\.lang\.lua", name))
            }
        if missing := locales - catalogues.keys():
            raise ValueError(f"Missing game locales: {sorted(missing)}")

    labels_by_folder = {key.lower(): labels for key, labels in catalogues.items()}
    if len(labels_by_folder) != len(catalogues):
        raise ValueError("Language keys must be unique after conversion to lowercase")

    expected = {GUIDES / folder / name for folder in labels_by_folder for name in NAMES}
    actual = {p for p in RELEASE.rglob("*") if p.is_file()}
    if difference := actual ^ (expected | {INDEX}):
        raise ValueError(f"Unexpected or missing release files: {sorted(difference)}")
    if local_links(INDEX, INDEX.read_text(encoding="utf-8")) != expected:
        raise ValueError(f"{INDEX}: the language index must link to every guide")

    for path in sorted(expected):
        text = path.read_text(encoding="utf-8")
        lang = path.parent.name
        siblings = {path.with_name(name) for name in NAMES} - {path}
        if local_links(path, text) != siblings | {INDEX}:
            raise ValueError(
                f"{path}: link to the language index and both other guides"
            )
        if path.name == INDEX.name:
            check_settings(path, text, labels_by_folder[lang], settings)
        if lang != "en":
            check_translation(
                path, text, (GUIDES / "en" / path.name).read_text(encoding="utf-8")
            )
    print(
        f"Release documentation passed: {len(expected)} guides in {len(catalogues)} languages"
    )


if __name__ == "__main__":
    main()
