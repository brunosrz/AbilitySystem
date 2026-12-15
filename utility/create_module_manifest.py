"""Write checksummed provenance metadata beside a native module build artifact."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[1]
MANIFEST_NAME = "artifact-manifest.json"


def _sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def _run_git(root: Path, *arguments: str) -> str:
    return subprocess.run(
        ["git", *arguments], cwd=root, check=True, capture_output=True, text=True
    ).stdout.rstrip("\n")


def create_manifest(
    artifact_dir: Path,
    *,
    root: Path,
    platform: str,
    architecture: str,
    target: str,
    module: str,
    zyris_version: str,
    zyris_revision: str,
) -> Path:
    artifact_dir = artifact_dir.resolve()
    root = root.resolve()
    if not re.fullmatch(r"[0-9a-f]{40}", zyris_revision):
        raise ValueError("Zyris revision must be a full 40-character commit SHA")
    artifacts = sorted(path for path in artifact_dir.rglob("*") if path.is_file())
    if not artifacts:
        raise ValueError("module artifact directory has no files to describe")
    if any(path.is_symlink() for path in artifact_dir.rglob("*")):
        raise ValueError("module artifact directory contains a symbolic link")
    if any(path.name == MANIFEST_NAME for path in artifacts):
        raise ValueError("module artifact directory already contains a manifest")

    dependencies: dict[str, str] = {}
    for line in (root / "deps.env").read_text(encoding="utf-8").splitlines():
        content = line.split("#", 1)[0].strip()
        if "=" in content:
            key, value = (part.strip() for part in content.split("=", 1))
            dependencies[key] = value.strip("\"'")
    submodules: dict[str, str] = {}
    for line in _run_git(root, "submodule", "status", "--recursive").splitlines():
        match = re.fullmatch(r"([ +\-U])([0-9a-f]{40})\s+(.+)", line)
        if not match:
            raise ValueError(f"unrecognized submodule status: {line}")
        state, revision, path = match.groups()
        if state != " ":
            raise ValueError(f"dependency submodule is not at its pin: {path}")
        path = re.sub(r" \([^()]*\)$", "", path)
        submodules[path] = revision

    manifest: dict[str, Any] = {
        "schema_version": 1,
        "artifact_kind": "zyris-native-module",
        "source_revision": _run_git(root, "rev-parse", "HEAD"),
        "zyris": {
            "repository": dependencies.get("ZYRIS_REPO", ""),
            "version": zyris_version,
            "revision": zyris_revision,
        },
        "build": {
            "platform": platform,
            "architecture": architecture,
            "target": target,
            "module": module,
            "float_precision": dependencies.get("FLOAT_PRECISION", "unknown"),
            "scons_version": dependencies.get("SCONS_VERSION", "unknown"),
        },
        "dependency_versions": {
            key: value
            for key, value in sorted(dependencies.items())
            if key.endswith("_VERSION") or key.endswith("_VER")
        },
        "submodule_commits": dict(sorted(submodules.items())),
        "files": [
            {
                "path": path.relative_to(artifact_dir).as_posix(),
                "size_bytes": path.stat().st_size,
                "sha256": _sha256(path),
            }
            for path in artifacts
        ],
    }
    manifest_path = artifact_dir / MANIFEST_NAME
    manifest_path.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )
    validate_manifest(artifact_dir)
    return manifest_path


def validate_manifest(artifact_dir: Path) -> dict[str, Any]:
    artifact_dir = artifact_dir.resolve()
    if any(path.is_symlink() for path in artifact_dir.rglob("*")):
        raise ValueError("module artifact directory contains a symbolic link")
    path = artifact_dir / MANIFEST_NAME
    if not path.is_file():
        raise ValueError(f"module artifact manifest is missing: {path}")
    manifest = json.loads(path.read_text(encoding="utf-8"))
    if (
        manifest.get("schema_version") != 1
        or manifest.get("artifact_kind") != "zyris-native-module"
    ):
        raise ValueError("module artifact manifest has an unsupported schema or kind")
    if not re.fullmatch(r"[0-9a-f]{40}", str(manifest.get("source_revision", ""))):
        raise ValueError("module artifact manifest has an invalid source_revision")
    zyris = manifest.get("zyris")
    if (
        not isinstance(zyris, dict)
        or not isinstance(zyris.get("repository"), str)
        or not zyris.get("repository")
        or not isinstance(zyris.get("version"), str)
        or not zyris.get("version")
        or not re.fullmatch(r"[0-9a-f]{40}", str(zyris.get("revision", "")))
    ):
        raise ValueError("module artifact manifest has no full Zyris commit")
    build = manifest.get("build")
    build_fields = (
        "platform",
        "architecture",
        "target",
        "module",
        "float_precision",
        "scons_version",
    )
    if not isinstance(build, dict) or any(
        not isinstance(build.get(key), str) or not build.get(key)
        for key in build_fields
    ):
        raise ValueError("module artifact manifest has incomplete build metadata")
    if not isinstance(manifest.get("dependency_versions"), dict) or not isinstance(
        manifest.get("submodule_commits"), dict
    ):
        raise ValueError("module artifact manifest has incomplete dependency metadata")
    files = manifest.get("files")
    if not isinstance(files, list):
        raise ValueError("module artifact manifest has no file list")
    recorded: dict[str, tuple[str, int]] = {}
    for item in files:
        if not isinstance(item, dict):
            raise ValueError("module artifact manifest contains an invalid file record")
        file_path, checksum, size = (
            item.get("path"),
            item.get("sha256"),
            item.get("size_bytes"),
        )
        if (
            not isinstance(file_path, str)
            or file_path in recorded
            or not re.fullmatch(r"[0-9a-f]{64}", str(checksum))
            or not isinstance(size, int)
            or size <= 0
            or Path(file_path).is_absolute()
            or ".." in Path(file_path).parts
        ):
            raise ValueError("module artifact manifest contains invalid file metadata")
        recorded[file_path] = (str(checksum), size)
    actual = {
        file.relative_to(artifact_dir).as_posix(): (_sha256(file), file.stat().st_size)
        for file in artifact_dir.rglob("*")
        if file.is_file() and file != path
    }
    if not recorded or recorded != actual:
        raise ValueError(
            "module artifact manifest is incomplete or checksums do not match"
        )
    return manifest


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("artifact_dir", type=Path)
    parser.add_argument("--platform", required=True)
    parser.add_argument("--architecture", required=True)
    parser.add_argument("--target", required=True)
    parser.add_argument("--module", required=True)
    parser.add_argument("--zyris-version", required=True)
    parser.add_argument("--zyris-revision", required=True)
    parser.add_argument("--root", type=Path, default=ROOT)
    args = parser.parse_args()
    try:
        manifest_path = create_manifest(
            args.artifact_dir,
            root=args.root,
            platform=args.platform,
            architecture=args.architecture,
            target=args.target,
            module=args.module,
            zyris_version=args.zyris_version,
            zyris_revision=args.zyris_revision,
        )
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        print(f"module artifact manifest failed: {error}", file=sys.stderr)
        return 1
    print(f"wrote and verified {manifest_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
