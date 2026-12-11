#!/usr/bin/env python3
"""Flatten AbilitySystem/src into the repository root for engine builds."""

from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REQUIRED_PROJECTED_PATHS = (
    "SCsub",
    "register_types.cpp",
    "core",
    "resources",
    "scene",
    "limboai",
)
PRESERVED_ROOT_PATHS = (
    ".git",
    ".gitignore",
    ".pre-commit-config.yaml",
    "LICENSE",
    "utils",
)


def run_git(*args: str, check: bool = True) -> str:
    result = subprocess.run(
        ["git", *args],
        cwd=ROOT,
        check=False,
        capture_output=True,
        text=True,
    )
    if check and result.returncode != 0:
        command = " ".join(("git", *args))
        raise RuntimeError(f"{command} failed:\n{result.stderr.strip()}")
    return result.stdout.strip()


def check_projection() -> None:
    if (ROOT / "src").exists():
        raise RuntimeError("The projection is incomplete: src/ still exists.")

    missing = [path for path in REQUIRED_PROJECTED_PATHS if not (ROOT / path).exists()]
    if missing:
        raise RuntimeError("The projected engine module is missing required paths: " + ", ".join(missing))

    missing_preserved = [path for path in PRESERVED_ROOT_PATHS if not (ROOT / path).exists()]
    if missing_preserved:
        raise RuntimeError("Projection removed protected root paths: " + ", ".join(missing_preserved))


def apply_projection() -> None:
    source = ROOT / "src"
    if not source.is_dir():
        check_projection()
        return

    source_limboai = run_git("ls-files", "--stage", "--", "src/limboai", check=False)
    if source_limboai.startswith("160000 "):
        run_git("submodule", "update", "--init", "--recursive", "--", "src/limboai")

    stale_limboai = ROOT / "limboai"
    if stale_limboai.exists():
        root_limboai = run_git("ls-files", "--stage", "--", "limboai", check=False)
        if root_limboai.startswith("160000 "):
            root_limboai = "submodule"
        if root_limboai != "submodule":
            files = [path for path in stale_limboai.rglob("*") if path.is_file()]
            all_ignored = bool(files) and all(
                subprocess.run(
                    ["git", "check-ignore", "--quiet", "--", path.relative_to(ROOT).as_posix()],
                    cwd=ROOT,
                    check=False,
                ).returncode
                == 0
                for path in files
            )
            if root_limboai:
                raise RuntimeError("Refusing to remove root limboai/ because it contains tracked files.")
            if not all_ignored:
                raise RuntimeError("Refusing to remove root limboai/ because it contains tracked or nonignored files.")
            run_git("clean", "-fdx", "--", "limboai")

    entries = sorted(source.iterdir(), key=lambda path: path.name)
    protected = {".gitignore", ".pre-commit-config.yaml", "LICENSE"}
    collisions = [
        entry.name
        for entry in entries
        if (ROOT / entry.name).exists() and entry.name not in protected and entry.name != "deps.env"
    ]
    if collisions:
        raise RuntimeError("Refusing to overwrite existing root paths while projecting src/: " + ", ".join(collisions))

    for entry in entries:
        run_git("mv", "--force", "--", f"src/{entry.name}", entry.name)

    source.rmdir()

    gitmodules = ROOT / ".gitmodules"
    if gitmodules.is_file():
        sections = run_git("config", "-f", ".gitmodules", "--name-only", "--list")
        if "submodule.limboai.path" in sections.splitlines():
            run_git("config", "-f", ".gitmodules", "submodule.limboai.path", "limboai")
            run_git("add", ".gitmodules")

    run_git("submodule", "absorbgitdirs", "limboai")

    check_projection()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    action = parser.add_mutually_exclusive_group(required=True)
    action.add_argument("--apply", action="store_true", help="Move src/ paths with git mv")
    action.add_argument("--check", action="store_true", help="Validate the projected tree")
    args = parser.parse_args()

    try:
        if args.apply:
            apply_projection()
        else:
            check_projection()
    except (OSError, RuntimeError) as error:
        print(f"projection: {error}", file=sys.stderr)
        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
