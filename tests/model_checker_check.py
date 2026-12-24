"""Exercise the public author checker with files, dependencies and failing models."""

import json
import subprocess
import sys
import tempfile
import unittest
import zipfile
from functools import cached_property
from pathlib import Path

REPOSITORY = Path(__file__).resolve().parents[1]
MODEL_PATH = Path('vehicle/train/author "test".mdl')
MODEL = """
return {
    lods = {{visibleTo = 400, node = {name = "body", mesh = "body.msh"}}},
    metadata = {
        transportVehicle = {carrier = "RAIL"}, railVehicle = {},
        swayingWaying = {sections = {{group = "body", lag = 0}}},
        transformatorConfig = {transformator = {name = "dependency::/custom.trf"}},
    },
}
"""
TRANSFORMATOR = 'return {updateScript = {fileName = "callback.lua@update"}}'
CALLBACK = "return {update = function() return {} end}"


def write_file(path: Path, content: str) -> None:
    _ = path.write_text(content, encoding="utf-8")


class ModelCheckerTests(unittest.TestCase):
    @cached_property
    def root(self) -> Path:
        temporary = tempfile.TemporaryDirectory(prefix="sway-checker-tests-")
        self.addCleanup(temporary.cleanup)
        return Path(temporary.name)

    @property
    def game(self) -> Path:
        return self.root / "game"

    @cached_property
    def dependency(self) -> Path:
        content = self.create_mod("dependency")
        write_file(content / "custom.trf.lua", TRANSFORMATOR)
        write_file(content / "callback.lua", CALLBACK)
        return content

    @cached_property
    def mod(self) -> Path:
        content = self.create_mod("author")
        model = content / MODEL_PATH
        model.parent.mkdir(parents=True)
        write_file(model.parent / "shared.lua", MODEL)
        write_file(model, 'function data() return ug_require("shared.lua") end')
        return content

    @property
    def model(self) -> Path:
        return self.mod / MODEL_PATH

    def create_mod(self, namespace: str) -> Path:
        root = self.root / namespace
        content = root / "content"
        content.mkdir(parents=True)
        write_file(root / "mod.json", json.dumps({"modId": namespace}))
        return content

    def run_checker(self, *arguments: str | Path) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [
                sys.executable,
                "scripts/check_game_models.py",
                "--game-dir",
                str(self.game),
                *map(str, arguments),
            ],
            cwd=REPOSITORY,
            text=True,
            capture_output=True,
            check=False,
        )

    def test_model_and_mod_directory_with_dependency(self) -> None:
        for target in (self.model, self.mod, self.mod.parent):
            with self.subTest(target=target):
                result = self.run_checker(target, "--dependency", self.dependency, "--strict", "--verbose")
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertIn("1 adapted", result.stdout)
                self.assertIn("LOD 0: applied", result.stdout)

    def test_missing_dependency_and_invalid_author_field(self) -> None:
        missing = self.run_checker(self.model, "--strict", "--verbose")
        self.assertEqual(missing.returncode, 1, missing.stdout)
        self.assertIn("--dependency", missing.stdout)
        write_file(self.model, MODEL.replace("lag = 0", "lag = -1"))
        invalid = self.run_checker(self.model, "--strict")
        self.assertEqual(invalid.returncode, 1, invalid.stdout)
        self.assertIn("swayingWaying.sections[1].lag", invalid.stdout)

    def test_teal_callback_resource(self) -> None:
        write_file(self.dependency / "custom.trf.lua", TRANSFORMATOR.replace("callback.lua", "callback.tl"))
        write_file(
            self.dependency / "callback.tl",
            "local function update(): {any}\n return {}\nend\nreturn {update = update}",
        )
        result = self.run_checker(self.model, "--dependency", self.dependency, "--strict")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("1 adapted", result.stdout)

    def test_delayed_relative_import_keeps_its_resource_namespace(self) -> None:
        write_file(
            self.dependency / "custom.trf.lua",
            'return {data = function() return ug_require("settings.lua") end}',
        )
        write_file(self.dependency / "settings.lua", TRANSFORMATOR)
        write_file(
            self.dependency / "callback.lua",
            'return {data = function() return require("callbacks/update.lua") end}',
        )
        (self.dependency / "callbacks").mkdir()
        write_file(self.dependency / "callbacks/update.lua", CALLBACK)
        result = self.run_checker(self.model, "--dependency", self.dependency, "--strict")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("1 adapted", result.stdout)

    def test_mod_directory_ignores_models_outside_content(self) -> None:
        write_file(self.mod.parent / "backup.mdl", "error('not game content')")
        result = self.run_checker(self.mod.parent, "--dependency", self.dependency, "--strict")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("1 adapted", result.stdout)

    def test_opt_out_is_successful_in_strict_mode(self) -> None:
        write_file(
            self.model,
            MODEL.replace('carrier = "RAIL"', 'carrier = "RAIL", filterTags = {"swaying_waying_none"}'),
        )
        result = self.run_checker(self.model, "--strict")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("1 opted out", result.stdout)

    def test_preserved_suspension_is_successful_in_strict_mode(self) -> None:
        animations = ", ".join(
            f'{channel} = {{type = "FILE_REF", params = {{id = "ani/{channel}.ani"}}}}'
            for channel in ("am_roll", "am_pitch", "am_lift")
        )
        write_file(
            self.model,
            MODEL.replace('mesh = "body.msh"', f'mesh = "body.msh", animations = {{{animations}}}'),
        )
        result = self.run_checker(self.model, "--strict")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("1 author-owned", result.stdout)
        self.assertIn("0 skipped", result.stdout)

    def test_camera_tags_are_classified_in_strict_mode(self) -> None:
        cases = (
            ('"swaying_waying_only_camera"', "1 camera-only"),
            ('"swaying_waying_only_camera", "swaying_waying_no_camera"', "1 opted out"),
            ('"swaying_waying_only_camera", "swaying_waying_none"', "1 opted out"),
            ('"swaying_waying_no_camera"', "1 adapted"),
        )
        for tags, expected in cases:
            with self.subTest(tags=tags):
                write_file(
                    self.model,
                    MODEL.replace('carrier = "RAIL"', f'carrier = "RAIL", filterTags = {{{tags}}}'),
                )
                result = self.run_checker(self.model, "--dependency", self.dependency, "--strict")
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertIn(expected, result.stdout)

    def test_errors_do_not_hide_other_models(self) -> None:
        write_file(self.model.parent / "broken.mdl", "error('broken model factory')")
        result = self.run_checker(self.mod, "--dependency", self.dependency)
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertIn("1 adapted", result.stdout)
        self.assertIn("broken model factory", result.stdout)
        self.assertIn("1 failed", result.stdout)

    def test_world_transform_overflow_fails_geometry_validation(self) -> None:
        scale = "{1e200,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1}"
        child = f'{{transf = {scale}, mesh = "body.msh"}}'
        write_file(
            self.model, MODEL.replace('mesh = "body.msh"', f"transf = {scale}, children = {{{child}}}")
        )
        result = self.run_checker(self.model, "--dependency", self.dependency)
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertIn("Non-finite world transform", result.stdout)

    def test_models_importing_the_same_table_are_checked_independently(self) -> None:
        write_file(self.model.parent / "second.mdl", 'return ug_require("shared.lua")')
        result = self.run_checker(self.mod, "--dependency", self.dependency, "--strict", "--verbose")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("2 adapted", result.stdout)
        self.assertEqual(result.stdout.count("LOD 0: applied"), 2)

    def test_reserved_parameter_does_not_count_as_an_adaptation(self) -> None:
        write_file(
            self.model, MODEL.replace("transformator = {", "params = {swayingWaying = {}}, transformator = {")
        )
        result = self.run_checker(self.model, "--dependency", self.dependency, "--strict")
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertIn("reserved", result.stdout)
        self.assertIn("0 adapted", result.stdout)
        self.assertIn("1 skipped", result.stdout)

    def test_namespace_conflicts_and_missing_targets(self) -> None:
        result = self.run_checker(self.model, "--namespace", "wrong")
        self.assertEqual(result.returncode, 2)
        self.assertIn("conflicts", result.stderr)
        result = self.run_checker(self.root / "missing.mdl")
        self.assertEqual(result.returncode, 2)
        self.assertIn("Target not found", result.stderr)

    def test_standalone_model_with_namespace(self) -> None:
        model = self.root / "standalone.mdl"
        write_file(model, MODEL)
        result = self.run_checker(
            model, "--namespace", "standalone", "--dependency", self.dependency, "--strict"
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("Adapted: standalone::/standalone.mdl", result.stdout)

    def test_standalone_namespace_validation(self) -> None:
        model = self.root / "standalone.mdl"
        write_file(model, MODEL)
        for namespace in ("", "invalid::/resource"):
            with self.subTest(namespace=namespace):
                result = self.run_checker(model, "--namespace", namespace)
                self.assertEqual(result.returncode, 2)
                self.assertIn("Invalid namespace", result.stderr)

    def test_escaped_model_path(self) -> None:
        model = self.root / 'quote"\\line\n7.mdl'
        write_file(model, MODEL)
        result = self.run_checker(model, "--dependency", self.dependency, "--strict")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("1 adapted", result.stdout)

    def test_vanilla_archive_mode_remains_supported(self) -> None:
        folder = self.game / "base/content/vehicle/train"
        folder.mkdir(parents=True)
        with zipfile.ZipFile(folder / "fixture.zip", "w") as archive:
            archive.writestr("directory.mdl/", "")
            archive.writestr(
                "test.mdl", MODEL.replace("dependency::/custom.trf", "::/vehicle/train/custom.trf")
            )
            archive.writestr("custom.trf.lua", TRANSFORMATOR)
            archive.writestr("callback.lua", CALLBACK)
        result = self.run_checker("--strict")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("1 adapted", result.stdout)

    def test_unpacked_vanilla_models_override_and_deduplicate_archives(self) -> None:
        folder = self.game / "base/content/vehicle/train"
        folder.mkdir(parents=True)
        for name in ("first.zip", "second.zip"):
            with zipfile.ZipFile(folder / name, "w") as archive:
                archive.writestr("test.mdl", "error('overridden archived model')")
        for name in ("test.mdl", "unpacked.mdl"):
            write_file(folder / name, MODEL)
        result = self.run_checker("--dependency", self.dependency, "--strict")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("2 adapted", result.stdout)


if __name__ == "__main__":
    _ = unittest.main()
