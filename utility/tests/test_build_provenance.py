"""Regression tests for dependency-pin and module-artifact provenance checks."""

from __future__ import annotations

import json
import subprocess
import tempfile
import unittest
from pathlib import Path

from utility.create_module_manifest import create_manifest, validate_manifest
from utility.validate_dependency_pins import (
    _limbo_version,
    read_dependencies,
    validate_version_alignment,
)


class DependencyPinTests(unittest.TestCase):
    def test_reads_quoted_and_unquoted_dependency_values(self) -> None:
        with tempfile.TemporaryDirectory() as temporary_directory:
            path = Path(temporary_directory) / "deps.env"
            path.write_text('VERSION=4.6\nSTATUS="stable"\n', encoding="utf-8")

            self.assertEqual(
                read_dependencies(path), {"VERSION": "4.6", "STATUS": "stable"}
            )

    def test_rejects_a_mismatched_export_version(self) -> None:
        values = {
            "GODOT_VERSION": "4.6.2",
            "GODOT_STATUS": "stable",
            "GODOT_VERSION_FOR_EXPORT": "4.7-stable",
            "GODOT_GDEXTENSION_API_VERSION": "4.6",
            "PROJECT_INTEGRATION_VERSION": "1.8.1",
        }

        with self.assertRaisesRegex(ValueError, "GODOT_VERSION_FOR_EXPORT"):
            validate_version_alignment(values)

    def test_rejects_an_api_version_for_another_godot_minor(self) -> None:
        values = {
            "GODOT_VERSION": "4.6.2",
            "GODOT_STATUS": "stable",
            "GODOT_VERSION_FOR_EXPORT": "4.6.2-stable",
            "GODOT_GDEXTENSION_API_VERSION": "4.7",
            "PROJECT_INTEGRATION_VERSION": "1.8.1",
        }

        with self.assertRaisesRegex(ValueError, "must match the configured Godot"):
            validate_version_alignment(values)

    def test_reads_limboai_version_without_generated_build_header(self) -> None:
        with tempfile.TemporaryDirectory() as temporary_directory:
            path = Path(temporary_directory) / "limboai_version.py"
            path.write_text(
                'major = 1\nminor = 8\npatch = 1\nstatus = ""\n',
                encoding="utf-8",
            )

            self.assertEqual(_limbo_version(path), "1.8.1")


class ModuleManifestTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temporary_directory = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary_directory.name) / "source"
        self.root.mkdir()
        (self.root / "deps.env").write_text(
            "ZYRIS_REPO=example/ZyrisEngine\n"
            "ZYRIS_VER=0.3.0\n"
            "GODOT_VERSION=4.6.2\n"
            "PROJECT_INTEGRATION_VERSION=1.8.1\n"
            "FLOAT_PRECISION=single\n"
            "SCONS_VERSION=4.10.1\n",
            encoding="utf-8",
        )
        subprocess.run(["git", "init", "-q", str(self.root)], check=True)
        subprocess.run(
            ["git", "-C", str(self.root), "config", "user.name", "Test"], check=True
        )
        subprocess.run(
            ["git", "-C", str(self.root), "config", "user.email", "test@example.com"],
            check=True,
        )
        subprocess.run(["git", "-C", str(self.root), "add", "deps.env"], check=True)
        subprocess.run(
            ["git", "-C", str(self.root), "commit", "-qm", "fixture"], check=True
        )
        self.artifact_dir = self.root / "artifact"
        self.artifact_dir.mkdir()
        (self.artifact_dir / "engine.bin").write_bytes(b"native module build")

    def tearDown(self) -> None:
        self.temporary_directory.cleanup()

    def _create_manifest(self) -> Path:
        return create_manifest(
            self.artifact_dir,
            root=self.root,
            platform="linux",
            architecture="x86_64",
            target="editor",
            module="standard",
            zyris_version="0.3.0",
            zyris_revision="a" * 40,
        )

    def test_creates_and_validates_manifest_for_artifacts(self) -> None:
        manifest_path = self._create_manifest()

        manifest = validate_manifest(self.artifact_dir)
        self.assertEqual(manifest_path.name, "artifact-manifest.json")
        self.assertEqual(manifest["build"]["platform"], "linux")
        self.assertEqual(manifest["files"][0]["path"], "engine.bin")

    def test_preserves_first_submodule_status_marker(self) -> None:
        dependency = Path(self.temporary_directory.name) / "dependency"
        dependency.mkdir()
        subprocess.run(["git", "init", "-q", str(dependency)], check=True)
        subprocess.run(
            ["git", "-C", str(dependency), "config", "user.name", "Test"],
            check=True,
        )
        subprocess.run(
            [
                "git",
                "-C",
                str(dependency),
                "config",
                "user.email",
                "test@example.com",
            ],
            check=True,
        )
        (dependency / "dependency.txt").write_text("dependency\n", encoding="utf-8")
        subprocess.run(
            ["git", "-C", str(dependency), "add", "dependency.txt"], check=True
        )
        subprocess.run(
            ["git", "-C", str(dependency), "commit", "-qm", "fixture"],
            check=True,
        )
        subprocess.run(
            [
                "git",
                "-C",
                str(self.root),
                "-c",
                "protocol.file.allow=always",
                "submodule",
                "add",
                "-q",
                str(dependency),
                "vendor/dependency",
            ],
            check=True,
        )
        subprocess.run(
            ["git", "-C", str(self.root), "add", ".gitmodules", "vendor"],
            check=True,
        )
        subprocess.run(
            ["git", "-C", str(self.root), "commit", "-qm", "add dependency"],
            check=True,
        )

        manifest_path = self._create_manifest()
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        self.assertIn("vendor/dependency", manifest["submodule_commits"])

    def test_rejects_artifact_changed_after_manifest_creation(self) -> None:
        self._create_manifest()
        (self.artifact_dir / "engine.bin").write_bytes(b"modified")

        with self.assertRaisesRegex(ValueError, "checksums do not match"):
            validate_manifest(self.artifact_dir)

    def test_rejects_unlisted_artifact(self) -> None:
        self._create_manifest()
        (self.artifact_dir / "extra.bin").write_bytes(b"unlisted")

        with self.assertRaisesRegex(ValueError, "checksums do not match"):
            validate_manifest(self.artifact_dir)

    def test_rejects_manifest_with_missing_build_metadata(self) -> None:
        manifest_path = self._create_manifest()
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        del manifest["build"]["target"]
        manifest_path.write_text(json.dumps(manifest), encoding="utf-8")

        with self.assertRaisesRegex(ValueError, "incomplete build metadata"):
            validate_manifest(self.artifact_dir)

    def test_rejects_symbolic_links_in_artifact_directory(self) -> None:
        self._create_manifest()
        (self.artifact_dir / "external.bin").symlink_to(self.root / "deps.env")

        with self.assertRaisesRegex(ValueError, "symbolic link"):
            validate_manifest(self.artifact_dir)


if __name__ == "__main__":
    unittest.main()
