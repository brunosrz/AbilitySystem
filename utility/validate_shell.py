#!/usr/bin/env python3
"""Run ShellCheck in a pinned container, using Podman or Docker."""

from __future__ import annotations

import shutil
import subprocess
import sys
from pathlib import Path


IMAGE = "docker.io/koalaman/shellcheck:v0.11.0"


def main() -> int:
    local_shellcheck = shutil.which("shellcheck")
    if local_shellcheck:
        version = subprocess.run(
            [local_shellcheck, "--version"], capture_output=True, text=True, check=False
        )
        if version.returncode == 0 and "version: 0.11.0" in version.stdout.splitlines():
            return subprocess.run(
                [local_shellcheck, "--external-sources", *sys.argv[1:]], check=False
            ).returncode

    container_engine = shutil.which("podman") or shutil.which("docker")
    if container_engine is None:
        print("shellcheck requires Podman or Docker on PATH", file=sys.stderr)
        return 2

    repository_root = Path.cwd().resolve()
    filenames = [
        Path(filename).resolve().relative_to(repository_root)
        for filename in sys.argv[1:]
    ]
    if not filenames:
        return 0

    command = [
        container_engine,
        "run",
        "--rm",
        "--pull=missing",
        "--network=none",
        "--volume",
        f"{repository_root}:/work:ro",
        "--workdir",
        "/work",
        IMAGE,
        "--external-sources",
        *(str(filename) for filename in filenames),
    ]
    return subprocess.run(command, check=False).returncode


if __name__ == "__main__":
    sys.exit(main())
