"""Unit tests for the GDExtension package contract validator."""

from __future__ import annotations

import tempfile
import unittest
import json
from pathlib import Path

from utility.validate_plugin_package import (
    EXPECTED_LIBRARY_KEYS,
    validate_manifest,
    validate_package,
    write_manifest,
)


class PluginPackageValidatorTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temporary_directory = tempfile.TemporaryDirectory()
        self.package_dir = (
            Path(self.temporary_directory.name) / "addons" / "ability_system"
        )
        (self.package_dir / "bin").mkdir(parents=True)
        (self.package_dir / "icons").mkdir()
        self._write(
            "plugin.cfg",
            """[plugin]
name="AbilitySystem"
version="0.1.0"
godot="4.6"
icon="icons/test.svg"
script=""
""",
        )
        library_lines = []
        self.library_files = {}
        for key in sorted(EXPECTED_LIBRARY_KEYS):
            filename = f"{key.replace('.', '_')}.bin"
            library_lines.append(f'{key}="res://addons/ability_system/bin/{filename}"')
            self.library_files[key] = filename
        descriptor = (
            '[configuration]\nentry_symbol="as_library_init"\n'
            'compatibility_minimum="4.2"\n\n[libraries]\n'
            + "\n".join(library_lines)
            + '\n\n[icons]\nAbilitySystem="res://addons/ability_system/icons/test.svg"\n'
        )
        self._write("ability_system.gdextension", descriptor)
        for name, minimum in (
            ("README.md", 250),
            ("README.pt.md", 250),
            ("release_note.md", 150),
            ("release_note.pt.md", 150),
        ):
            self._write(name, "\n".join(f"line {index}" for index in range(minimum)))
        self._write("LICENSE", "license text\n")
        self._write("icons/test.svg", "<svg/>\n")
        for filename in self.library_files.values():
            self._write(
                f"bin/{filename}", "not a real binary, only a non-empty fixture\n"
            )

    def tearDown(self) -> None:
        self.temporary_directory.cleanup()

    def _write(self, relative_path: str, content: str) -> Path:
        path = self.package_dir / relative_path
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8")
        return path

    def test_accepts_complete_package_and_returns_binary_metadata(self) -> None:
        libraries = validate_package(self.package_dir)

        self.assertEqual(len(libraries), len(EXPECTED_LIBRARY_KEYS))
        linux_library = next(
            row for row in libraries if row["descriptor_key"] == "linux.debug.x86_64"
        )
        self.assertEqual(linux_library["target"], "editor")
        self.assertEqual(linux_library["architecture"], "x86_64")
        self.assertEqual(len(linux_library["sha256"]), 64)

    def test_rejects_a_missing_library(self) -> None:
        (self.package_dir / "bin" / self.library_files["linux.debug.x86_64"]).unlink()

        with self.assertRaisesRegex(ValueError, "library linux.debug.x86_64"):
            validate_package(self.package_dir)

    def test_rejects_an_incomplete_platform_matrix(self) -> None:
        descriptor = self.package_dir / "ability_system.gdextension"
        content = descriptor.read_text(encoding="utf-8")
        line = next(
            line
            for line in content.splitlines()
            if line.startswith("linux.debug.x86_64=")
        )
        descriptor.write_text(content.replace(line + "\n", ""), encoding="utf-8")

        with self.assertRaisesRegex(ValueError, "matrix is incomplete"):
            validate_package(self.package_dir)

    def test_rejects_a_godot_api_minimum_newer_than_the_build_target(self) -> None:
        descriptor = self.package_dir / "ability_system.gdextension"
        content = descriptor.read_text(encoding="utf-8").replace(
            'compatibility_minimum="4.2"', 'compatibility_minimum="4.7"'
        )
        descriptor.write_text(content, encoding="utf-8")

        with self.assertRaisesRegex(ValueError, "newer than package target"):
            validate_package(self.package_dir)

    def test_rejects_plugin_metadata_for_another_godot_minor(self) -> None:
        plugin_config = self.package_dir / "plugin.cfg"
        content = plugin_config.read_text(encoding="utf-8").replace(
            'godot="4.6"', 'godot="4.7"'
        )
        plugin_config.write_text(content, encoding="utf-8")

        with self.assertRaisesRegex(ValueError, "targets Godot 4.7"):
            validate_package(self.package_dir)

    def test_accepts_native_plugin_without_a_gdscript_entry_point(self) -> None:
        self._write(
            "plugin.cfg",
            """[plugin]
name="AbilitySystem"
version="0.1.0"
godot="4.6"
icon="icons/test.svg"
""",
        )

        self.assertEqual(
            len(validate_package(self.package_dir)), len(EXPECTED_LIBRARY_KEYS)
        )

    def test_rejects_a_missing_declared_plugin_script(self) -> None:
        plugin_config = self.package_dir / "plugin.cfg"
        content = plugin_config.read_text(encoding="utf-8") + (
            'script="res://addons/ability_system/plugin.gd"\n'
        )
        plugin_config.write_text(content, encoding="utf-8")

        with self.assertRaisesRegex(ValueError, "plugin script is missing or empty"):
            validate_package(self.package_dir)

    def test_rejects_an_unreferenced_binary(self) -> None:
        self._write("bin/stale.so", "stale binary\n")

        with self.assertRaisesRegex(ValueError, "unreferenced"):
            validate_package(self.package_dir)

    def test_rejects_a_missing_descriptor_icon(self) -> None:
        (self.package_dir / "icons/test.svg").unlink()

        with self.assertRaisesRegex(ValueError, "plugin icon"):
            validate_package(self.package_dir)

    def test_rejects_a_missing_license(self) -> None:
        (self.package_dir / "LICENSE").unlink()

        with self.assertRaisesRegex(ValueError, "LICENSE"):
            validate_package(self.package_dir)

    def test_rejects_short_user_documentation(self) -> None:
        self._write("README.md", "too short\n")

        with self.assertRaisesRegex(ValueError, "at least 250"):
            validate_package(self.package_dir)

    def test_manifest_is_deterministic_and_rejects_missing_checksums(self) -> None:
        libraries = validate_package(self.package_dir)
        manifest_path = write_manifest(
            self.package_dir, Path(__file__).resolve().parents[2], libraries
        )
        first_manifest = manifest_path.read_bytes()
        write_manifest(self.package_dir, Path(__file__).resolve().parents[2], libraries)
        self.assertEqual(manifest_path.read_bytes(), first_manifest)
        validate_manifest(self.package_dir, libraries)

        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        manifest["files"].pop()
        manifest_path.write_text(json.dumps(manifest), encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "incomplete"):
            validate_manifest(self.package_dir, libraries)

    def test_manifest_rejects_a_corrupted_package_file(self) -> None:
        libraries = validate_package(self.package_dir)
        write_manifest(self.package_dir, Path(__file__).resolve().parents[2], libraries)
        icon_path = self.package_dir / "icons" / "test.svg"
        icon_path.write_text("<svg><broken/></svg>\n", encoding="utf-8")

        with self.assertRaisesRegex(ValueError, "checksums do not match"):
            validate_manifest(self.package_dir, libraries)

    def test_manifest_rejects_a_missing_package_file(self) -> None:
        libraries = validate_package(self.package_dir)
        write_manifest(self.package_dir, Path(__file__).resolve().parents[2], libraries)
        (self.package_dir / "LICENSE").unlink()

        with self.assertRaisesRegex(ValueError, "checksums do not match"):
            validate_manifest(self.package_dir, libraries)


if __name__ == "__main__":
    unittest.main()
