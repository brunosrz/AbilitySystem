"""Validate that engine, godot-cpp, LimboAI, and plugin version pins agree."""

from __future__ import annotations

import argparse
import ast
import configparser
import re
import subprocess
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def read_dependencies(path: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    for line_number, line in enumerate(
        path.read_text(encoding="utf-8").splitlines(), 1
    ):
        content = line.split("#", 1)[0].strip()
        if not content:
            continue
        if "=" not in content:
            raise ValueError(f"{path}:{line_number}: expected KEY=VALUE")
        key, value = (part.strip() for part in content.split("=", 1))
        if not key or not value:
            raise ValueError(f"{path}:{line_number}: dependency key/value is empty")
        if key in values:
            raise ValueError(f"{path}:{line_number}: duplicate dependency key {key}")
        values[key] = value.strip("\"'")
    return values


def version_pair(value: str, label: str) -> tuple[int, int]:
    match = re.fullmatch(r"(\d+)\.(\d+)(?:\.\d+)?(?:[-+][\w.-]+)?", value)
    if not match:
        raise ValueError(f"{label} is not a semantic version: {value!r}")
    return int(match.group(1)), int(match.group(2))


def validate_version_alignment(values: dict[str, str]) -> None:
    required = (
        "GODOT_VERSION",
        "GODOT_STATUS",
        "GODOT_VERSION_FOR_EXPORT",
        "GODOT_GDEXTENSION_API_VERSION",
        "PROJECT_INTEGRATION_VERSION",
    )
    missing = [key for key in required if not values.get(key)]
    if missing:
        raise ValueError(f"deps.env is missing required pins: {', '.join(missing)}")

    godot = values["GODOT_VERSION"]
    expected_export = f"{godot}-{values['GODOT_STATUS']}"
    if values["GODOT_VERSION_FOR_EXPORT"] != expected_export:
        raise ValueError(
            "GODOT_VERSION_FOR_EXPORT must match GODOT_VERSION and GODOT_STATUS "
            f"({expected_export})"
        )

    godot_pair = version_pair(godot, "GODOT_VERSION")
    api_pair = version_pair(values["GODOT_GDEXTENSION_API_VERSION"], "GDExtension API")
    if godot_pair != api_pair:
        raise ValueError(
            "GODOT_GDEXTENSION_API_VERSION must match the configured Godot major/minor "
            f"({godot_pair[0]}.{godot_pair[1]})"
        )


def _read_plugin_config(path: Path) -> configparser.ConfigParser:
    parser = configparser.ConfigParser(interpolation=None)
    if not parser.read(path, encoding="utf-8"):
        raise ValueError(f"could not read plugin metadata: {path}")
    return parser


def _limbo_version(path: Path) -> str:
    assignments: dict[str, ast.expr] = {}
    for node in ast.walk(ast.parse(path.read_text(encoding="utf-8"))):
        if isinstance(node, ast.Assign) and len(node.targets) == 1:
            target = node.targets[0]
            if isinstance(target, ast.Name):
                assignments[target.id] = node.value

    values: dict[str, int | str] = {}
    for name in ("major", "minor", "patch", "status"):
        expression = assignments.get(name)
        if expression is None:
            raise ValueError(f"LimboAI version source has no {name} pin")
        value = ast.literal_eval(expression)
        if name == "status" and not isinstance(value, str):
            raise ValueError("LimboAI version status must be a string")
        if name != "status" and (not isinstance(value, int) or value < 0):
            raise ValueError(f"LimboAI version {name} must be a non-negative integer")
        values[name] = value

    version = ".".join(str(values[name]) for name in ("major", "minor", "patch"))
    if values["status"]:
        version += f"-{values['status']}"
    return version


def _git_revision(path: Path) -> str:
    return subprocess.run(
        ["git", "-C", str(path), "rev-parse", "HEAD"],
        check=True,
        capture_output=True,
        text=True,
    ).stdout.strip()


def validate_repository(root: Path = ROOT) -> None:
    values = read_dependencies(root / "deps.env")
    validate_version_alignment(values)

    plugin = _read_plugin_config(root / "addons/ability_system/plugin.cfg")
    plugin_version = plugin.get("plugin", "godot", fallback="").strip("\"'")
    if version_pair(plugin_version, "plugin.cfg Godot version") != version_pair(
        values["GODOT_VERSION"], "GODOT_VERSION"
    ):
        raise ValueError("plugin.cfg Godot version does not match deps.env")

    descriptor = _read_plugin_config(root / "gdextension/ability_system.gdextension")
    api_version = values["GODOT_GDEXTENSION_API_VERSION"]
    compatibility_minimum = descriptor.get(
        "configuration", "compatibility_minimum", fallback=""
    ).strip("\"'")
    if not compatibility_minimum:
        raise ValueError("GDExtension descriptor has no compatibility_minimum")
    if version_pair(compatibility_minimum, "compatibility_minimum") > version_pair(
        values["GODOT_VERSION"], "GODOT_VERSION"
    ):
        raise ValueError("GDExtension minimum is newer than the configured Godot build")

    godot_cpp = root / "godot-cpp"
    if not (godot_cpp / "SConstruct").is_file():
        raise ValueError(
            "godot-cpp submodule is missing; initialize recursive submodules"
        )
    api_file = (
        godot_cpp
        / "gdextension"
        / f"extension_api-{api_version.replace('.', '-')}.json"
    )
    if not api_file.is_file():
        raise ValueError(
            f"godot-cpp does not contain the configured API: {api_version}"
        )
    cpp_tools = (godot_cpp / "tools/godotcpp.py").read_text(encoding="utf-8")
    supported = re.search(r"supported_api_versions\s*=\s*\[(.*?)\]", cpp_tools, re.S)
    if not supported or f'"{api_version}"' not in supported.group(1):
        raise ValueError(f"godot-cpp build tooling does not support API {api_version}")

    limbo_root = root / "src/limboai"
    version_source = limbo_root / "limboai_version.py"
    version_header = limbo_root / "util/limboai_version.gen.h"
    if not version_source.is_file():
        raise ValueError("LimboAI source submodule or version source is missing")
    limbo_version = _limbo_version(version_source)
    if limbo_version != values["PROJECT_INTEGRATION_VERSION"]:
        raise ValueError(
            "PROJECT_INTEGRATION_VERSION does not match the LimboAI source pin "
            f"({limbo_version})"
        )
    limbo_revision = _git_revision(limbo_root)
    if version_header.is_file():
        header = version_header.read_text(encoding="utf-8")
        revision_match = re.search(
            r'^#define LIMBOAI_VERSION_HASH "([0-9a-f]{40})"$', header, re.M
        )
        if not revision_match or revision_match.group(1) != limbo_revision:
            raise ValueError(
                "LimboAI generated version header does not match the submodule commit"
            )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT)
    args = parser.parse_args()
    try:
        validate_repository(args.root.resolve())
    except (
        OSError,
        ValueError,
        configparser.Error,
        subprocess.CalledProcessError,
    ) as error:
        print(f"dependency pin validation failed: {error}", file=sys.stderr)
        return 1
    print("Godot, godot-cpp, LimboAI, and plugin pins are consistent")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
