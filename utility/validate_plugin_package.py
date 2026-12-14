"""Validate the plugin package and emit a deterministic artifact manifest."""

from __future__ import annotations

import argparse
import configparser
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path, PurePosixPath
from typing import Any


ROOT = Path(__file__).resolve().parents[1]
PLUGIN_DIR = "addons/ability_system"
DESCRIPTOR = "ability_system.gdextension"
MANIFEST_NAME = "artifact-manifest.json"
REQUIRED_PACKAGE_FILES = (
    "plugin.cfg",
    DESCRIPTOR,
    "README.md",
    "README.pt.md",
    "release_note.md",
    "release_note.pt.md",
    "LICENSE",
)
EXPECTED_LIBRARY_KEYS = {
    "android.debug.arm64",
    "android.debug.x86_64",
    "android.release.arm64",
    "android.release.x86_64",
    "ios.debug.arm64",
    "ios.release.arm64",
    "linux.debug.arm64",
    "linux.debug.x86_64",
    "linux.release.arm64",
    "linux.release.x86_64",
    "macos.debug",
    "macos.release",
    "web.debug.wasm32",
    "web.release.wasm32",
    "windows.debug.x86_64",
    "windows.release.x86_64",
}
DOC_LINE_MINIMUMS = {
    "README.md": 250,
    "README.pt.md": 250,
    "release_note.md": 150,
    "release_note.pt.md": 150,
}


class CaseSensitiveConfigParser(configparser.ConfigParser):
    """Keep Godot's case-sensitive class names in the [icons] section."""

    def optionxform(self, optionstr: str) -> str:
        return optionstr


def parse_godot_config(path: Path) -> configparser.ConfigParser:
    parser = CaseSensitiveConfigParser(interpolation=None, strict=False)
    if not parser.read(path, encoding="utf-8"):
        raise ValueError(f"could not read Godot config: {path}")
    return parser


def resolve_package_resource(package_dir: Path, value: str) -> Path:
    resource = value.strip().strip('"')
    prefix = f"res://{PLUGIN_DIR}/"
    if not resource.startswith(prefix):
        raise ValueError(f"resource path must begin with {prefix}: {value}")
    relative = PurePosixPath(resource[len(prefix) :])
    if not relative.parts or any(part in (".", "..") for part in relative.parts):
        raise ValueError(f"invalid package resource path: {value}")
    return package_dir.joinpath(*relative.parts)


def check_file(path: Path, description: str) -> None:
    if not path.is_file() or path.stat().st_size == 0:
        raise ValueError(f"required {description} is missing or empty: {path}")


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def parse_version(value: str, description: str) -> tuple[int, int, int]:
    match = re.fullmatch(
        r"(\d+)\.(\d+)(?:\.(\d+))?(?:[-+][0-9A-Za-z.-]+)?", value.strip()
    )
    if not match:
        raise ValueError(f"invalid {description}: {value}")
    major, minor, patch = match.groups()
    return int(major), int(minor), int(patch or 0)


def validate_package(package_dir: Path) -> list[dict[str, str]]:
    """Check package metadata and every library/icon referenced by the descriptor."""
    package_dir = package_dir.resolve()
    for relative in REQUIRED_PACKAGE_FILES:
        check_file(package_dir / relative, relative)

    for relative, minimum in DOC_LINE_MINIMUMS.items():
        line_count = len(
            (package_dir / relative).read_text(encoding="utf-8").splitlines()
        )
        if line_count < minimum:
            raise ValueError(
                f"{relative} has {line_count} lines; at least {minimum} are required"
            )

    plugin_config = parse_godot_config(package_dir / "plugin.cfg")
    if not plugin_config.has_section("plugin"):
        raise ValueError("plugin.cfg is missing the [plugin] section")
    for field in ("name", "version", "godot", "icon"):
        if not plugin_config.get("plugin", field, fallback="").strip():
            raise ValueError(f"plugin.cfg is missing plugin.{field}")
    plugin_script = (
        plugin_config.get("plugin", "script", fallback="").strip().strip('"')
    )
    if plugin_script:
        script_resource = resolve_package_resource(package_dir, plugin_script)
        check_file(script_resource, "plugin script")
    expected_engine = parse_deps_env(ROOT / "deps.env").get("GODOT_VERSION", "")
    plugin_engine = plugin_config.get("plugin", "godot").strip().strip('"')
    if not expected_engine:
        raise ValueError("deps.env is missing GODOT_VERSION")
    if (
        parse_version(plugin_engine, "plugin.cfg Godot version")[:2]
        != parse_version(expected_engine, "configured Godot version")[:2]
    ):
        raise ValueError(
            f"plugin.cfg targets Godot {plugin_engine}, but this package is built for {expected_engine}"
        )
    plugin_icon = plugin_config.get("plugin", "icon").strip().strip('"')
    if plugin_icon.startswith("res://"):
        check_file(resolve_package_resource(package_dir, plugin_icon), "plugin icon")
    else:
        check_file(package_dir / plugin_icon, "plugin icon")

    descriptor = parse_godot_config(package_dir / DESCRIPTOR)
    for section in ("configuration", "libraries", "icons"):
        if not descriptor.has_section(section):
            raise ValueError(f"{DESCRIPTOR} is missing the [{section}] section")
    if not descriptor.get("configuration", "entry_symbol", fallback="").strip():
        raise ValueError(f"{DESCRIPTOR} is missing configuration.entry_symbol")
    compatibility_minimum = (
        descriptor.get("configuration", "compatibility_minimum", fallback="")
        .strip()
        .strip('"')
    )
    if not compatibility_minimum:
        raise ValueError(f"{DESCRIPTOR} is missing configuration.compatibility_minimum")
    if parse_version(
        compatibility_minimum, "GDExtension compatibility_minimum"
    ) > parse_version(expected_engine, "configured Godot version"):
        raise ValueError(
            f"GDExtension requires Godot {compatibility_minimum}, newer than package target {expected_engine}"
        )

    library_rows: list[dict[str, str]] = []
    library_paths: set[str] = set()
    for key, value in descriptor.items("libraries"):
        library_path = resolve_package_resource(package_dir, value)
        check_file(library_path, f"library {key}")
        relative_path = library_path.relative_to(package_dir).as_posix()
        if relative_path in library_paths:
            raise ValueError(f"multiple library entries point to {relative_path}")
        library_paths.add(relative_path)
        key_parts = key.split(".")
        target = {"debug": "editor", "release": "template_release"}.get(
            key_parts[1] if len(key_parts) > 1 else "", "unknown"
        )
        architecture = key_parts[2] if len(key_parts) > 2 else "universal"
        library_rows.append(
            {
                "platform": key_parts[0],
                "target": target,
                "architecture": architecture,
                "descriptor_key": key,
                "path": relative_path,
                "sha256": sha256_file(library_path),
            }
        )
    if not library_rows:
        raise ValueError(f"{DESCRIPTOR} contains no library entries")
    library_keys = {row["descriptor_key"] for row in library_rows}
    if library_keys != EXPECTED_LIBRARY_KEYS:
        raise ValueError(
            "GDExtension library matrix is incomplete or unsupported; "
            f"missing={sorted(EXPECTED_LIBRARY_KEYS - library_keys)}, "
            f"unexpected={sorted(library_keys - EXPECTED_LIBRARY_KEYS)}"
        )

    for key, value in descriptor.items("icons"):
        check_file(resolve_package_resource(package_dir, value), f"icon {key}")

    declared_files = {row["path"] for row in library_rows}
    binary_dir = package_dir / "bin"
    actual_files = {
        path.relative_to(package_dir).as_posix()
        for path in binary_dir.iterdir()
        if path.is_file()
    }
    if actual_files != declared_files:
        missing = sorted(declared_files - actual_files)
        extra = sorted(actual_files - declared_files)
        raise ValueError(
            f"binary directory mismatch; missing={missing}, unreferenced={extra}"
        )

    for path in package_dir.rglob("*"):
        if path.is_symlink():
            raise ValueError(f"package contains a symbolic link: {path}")

    return sorted(library_rows, key=lambda row: row["descriptor_key"])


def parse_deps_env(path: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        value = line.strip()
        if not value or value.startswith("#") or "=" not in value:
            continue
        key, setting = value.split("=", 1)
        values[key.strip()] = setting.strip().strip('"')
    return values


def collect_submodule_pins(root: Path) -> dict[str, str]:
    result = subprocess.run(
        ["git", "submodule", "status", "--recursive"],
        cwd=root,
        check=True,
        capture_output=True,
        text=True,
    )
    pins: dict[str, str] = {}
    for line in result.stdout.splitlines():
        match = re.fullmatch(r"([ +\-U])([0-9a-f]{40})\s+(.+)", line)
        if not match:
            raise ValueError(f"unrecognized submodule status: {line}")
        state, revision, path = match.groups()
        if state != " ":
            raise ValueError(
                f"submodule is not checked out at its recorded pin: {path}"
            )
        pins[path] = revision
    if not pins:
        raise ValueError("no initialized submodules found for the package manifest")
    return dict(sorted(pins.items()))


def write_manifest(
    package_dir: Path, root: Path, libraries: list[dict[str, str]]
) -> Path:
    version = (root / "VERSION").read_text(encoding="utf-8").strip()
    deps = parse_deps_env(root / "deps.env")
    source_revision = subprocess.run(
        ["git", "rev-parse", "HEAD"],
        cwd=root,
        check=True,
        capture_output=True,
        text=True,
    ).stdout.strip()
    package_files = [
        {
            "path": path.relative_to(package_dir).as_posix(),
            "sha256": sha256_file(path),
        }
        for path in sorted(package_dir.rglob("*"))
        if path.is_file() and path.name != MANIFEST_NAME
    ]
    manifest: dict[str, Any] = {
        "schema_version": 1,
        "project_version": version,
        "source_revision": source_revision,
        "godot_api_version": deps.get("GODOT_GDEXTENSION_API_VERSION", "unknown"),
        "dependency_versions": {
            key: value
            for key, value in sorted(deps.items())
            if key.endswith("_VERSION") or key.endswith("_REF") or key.endswith("_VER")
        },
        "submodule_commits": collect_submodule_pins(root),
        "libraries": libraries,
        "files": package_files,
    }
    manifest_path = package_dir / MANIFEST_NAME
    manifest_path.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )
    return manifest_path


def validate_manifest(
    package_dir: Path, libraries: list[dict[str, str]], root: Path = ROOT
) -> None:
    """Reject incomplete or stale manifests and verify every recorded checksum."""
    manifest_path = package_dir / MANIFEST_NAME
    check_file(manifest_path, MANIFEST_NAME)
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    required_fields = {
        "schema_version",
        "project_version",
        "source_revision",
        "godot_api_version",
        "dependency_versions",
        "submodule_commits",
        "libraries",
        "files",
    }
    if not isinstance(manifest, dict) or not required_fields.issubset(manifest):
        raise ValueError("artifact manifest is missing required fields")
    if manifest["schema_version"] != 1:
        raise ValueError("artifact manifest has an unsupported schema version")
    if not re.fullmatch(r"[0-9a-f]{40}", str(manifest["source_revision"])):
        raise ValueError("artifact manifest has an invalid source revision")
    if not re.fullmatch(r"\d+\.\d+", str(manifest["godot_api_version"])):
        raise ValueError("artifact manifest has an invalid Godot API version")
    if (
        not isinstance(manifest["dependency_versions"], dict)
        or not manifest["dependency_versions"]
    ):
        raise ValueError("artifact manifest has no dependency versions")
    if (
        not isinstance(manifest["submodule_commits"], dict)
        or not manifest["submodule_commits"]
    ):
        raise ValueError("artifact manifest has no submodule commits")
    if manifest["libraries"] != libraries:
        raise ValueError("artifact manifest library matrix does not match the package")

    file_rows = manifest["files"]
    if not isinstance(file_rows, list):
        raise ValueError("artifact manifest files must be an array")
    recorded: dict[str, str] = {}
    for row in file_rows:
        if not isinstance(row, dict) or set(row) != {"path", "sha256"}:
            raise ValueError("artifact manifest contains an invalid file entry")
        path, checksum = row["path"], row["sha256"]
        if not isinstance(path, str) or not isinstance(checksum, str):
            raise ValueError("artifact manifest contains a non-string file entry")
        if path in recorded or not re.fullmatch(r"[0-9a-f]{64}", checksum):
            raise ValueError(
                f"artifact manifest contains an invalid checksum entry: {path}"
            )
        recorded[path] = checksum
    actual = {
        path.relative_to(package_dir).as_posix(): sha256_file(path)
        for path in package_dir.rglob("*")
        if path.is_file() and path != manifest_path
    }
    if recorded != actual:
        raise ValueError(
            "artifact manifest is incomplete or its package checksums do not match"
        )


def validate_source_contract(root: Path) -> None:
    """Check duplicated descriptors, declared build matrix, source icons, and docs."""
    addon_descriptor = root / PLUGIN_DIR / DESCRIPTOR
    source_descriptor = root / "gdextension" / DESCRIPTOR
    check_file(addon_descriptor, "addon descriptor")
    check_file(source_descriptor, "source descriptor")
    if addon_descriptor.read_bytes() != source_descriptor.read_bytes():
        raise ValueError("the addon and source GDExtension descriptors differ")

    for relative, minimum in DOC_LINE_MINIMUMS.items():
        check_file(root / relative, relative)
        line_count = len((root / relative).read_text(encoding="utf-8").splitlines())
        if line_count < minimum:
            raise ValueError(
                f"{relative} has {line_count} lines; expected at least {minimum}"
            )
    for source_name, addon_name in (
        ("README.md", f"{PLUGIN_DIR}/README.md"),
        ("README.pt.md", f"{PLUGIN_DIR}/README.pt.md"),
        ("release_note.md", f"{PLUGIN_DIR}/release_note.md"),
        ("release_note.pt.md", f"{PLUGIN_DIR}/release_note.pt.md"),
    ):
        if (root / source_name).read_bytes() != (root / addon_name).read_bytes():
            raise ValueError(f"packaged documentation is out of sync: {addon_name}")

    descriptor = parse_godot_config(addon_descriptor)
    library_keys = set(descriptor["libraries"])
    if library_keys != EXPECTED_LIBRARY_KEYS:
        raise ValueError(
            "GDExtension library matrix differs from the configured build matrix; "
            f"missing={sorted(EXPECTED_LIBRARY_KEYS - library_keys)}, "
            f"unexpected={sorted(library_keys - EXPECTED_LIBRARY_KEYS)}"
        )

    icon_directories = (root / "src/icons", root / "src/limboai/icons")
    for key, value in descriptor.items("icons"):
        resource = value.strip().strip('"')
        prefix = f"res://{PLUGIN_DIR}/icons/"
        if not resource.startswith(prefix):
            raise ValueError(f"icon resource path is invalid for {key}: {value}")
        filename = PurePosixPath(resource[len(prefix) :]).name
        if not any((directory / filename).is_file() for directory in icon_directories):
            raise ValueError(f"source icon is missing for {key}: {filename}")

    plugin_config = parse_godot_config(root / PLUGIN_DIR / "plugin.cfg")
    icon = plugin_config.get("plugin", "icon", fallback="").strip().strip('"')
    if (
        not icon
        or not (root / PLUGIN_DIR / icon).is_file()
        and not (root / "src" / "icons" / Path(icon).name).is_file()
    ):
        raise ValueError(f"plugin icon is missing: {icon}")
    plugin_engine = plugin_config.get("plugin", "godot", fallback="").strip().strip('"')
    configured_engine = parse_deps_env(root / "deps.env").get("GODOT_VERSION", "")
    if (
        parse_version(plugin_engine, "plugin.cfg Godot version")[:2]
        != parse_version(configured_engine, "configured Godot version")[:2]
    ):
        raise ValueError("plugin.cfg Godot version does not match deps.env")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--package-dir",
        type=Path,
        default=ROOT / "out" / PLUGIN_DIR,
        help="assembled plugin directory to validate",
    )
    parser.add_argument(
        "--source-contract",
        action="store_true",
        help="validate repository metadata without requiring compiled binaries",
    )
    args = parser.parse_args()

    try:
        if args.source_contract:
            validate_source_contract(ROOT)
            print("GDExtension source contract is valid")
            return 0

        package_dir = args.package_dir.resolve()
        libraries = validate_package(package_dir)
        manifest_path = write_manifest(package_dir, ROOT, libraries)
        validate_manifest(package_dir, libraries)
    except (
        OSError,
        ValueError,
        configparser.Error,
        subprocess.CalledProcessError,
    ) as error:
        print(f"plugin package validation failed: {error}", file=sys.stderr)
        return 1

    print(
        f"validated {len(libraries)} GDExtension libraries and wrote "
        f"{manifest_path.relative_to(package_dir)}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
