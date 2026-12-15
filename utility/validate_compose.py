#!/usr/bin/env python3
"""Validate local and AWS Compose files using an installed Compose provider."""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


def find_compose_command() -> list[str] | None:
    podman_compose = shutil.which("podman-compose")
    if podman_compose:
        return [podman_compose]

    docker = shutil.which("docker")
    if docker:
        return [docker, "compose"]

    podman = shutil.which("podman")
    if podman:
        return [podman, "compose"]
    return None


def main() -> int:
    compose_command = find_compose_command()
    if compose_command is None:
        print(
            "validate-compose requires podman-compose, Podman Compose, or Docker Compose on PATH",
            file=sys.stderr,
        )
        return 2

    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8") as env_file:
        env_file.write("NAKAMA_DB_PASSWORD=pre-commit-placeholder\n")
        env_file.write("NAKAMA_IMAGE=docker.io/library/alpine:latest\n")
        env_file.write("NAKAMA_DOMAIN=gameserver.example.invalid\n")
        env_file.flush()

        environment = os.environ.copy()
        environment.update(
            {
                "NAKAMA_DB_PASSWORD": "pre-commit-placeholder",
                "NAKAMA_IMAGE": "docker.io/library/alpine:latest",
                "NAKAMA_DOMAIN": "gameserver.example.invalid",
            }
        )

        for filename in sys.argv[1:]:
            compose_file = Path(filename).resolve()
            command = [
                *compose_command,
                "--env-file",
                env_file.name,
                "--file",
                str(compose_file),
                "config",
            ]
            result = subprocess.run(
                command,
                check=False,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.PIPE,
                text=True,
                env=environment,
            )
            if result.returncode != 0:
                print(f"Compose validation failed for {compose_file}:", file=sys.stderr)
                print(result.stderr, file=sys.stderr, end="")
                return result.returncode
    return 0


if __name__ == "__main__":
    sys.exit(main())
