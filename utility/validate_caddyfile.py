#!/usr/bin/env python3
"""Validate Caddyfiles with the same Caddy release used in production."""

from __future__ import annotations

import shutil
import subprocess
import sys
from pathlib import Path


IMAGE = "docker.io/library/caddy:2.11.9-alpine"


def main() -> int:
    local_caddy = shutil.which("caddy")
    if local_caddy:
        version = subprocess.run(
            [local_caddy, "version"], capture_output=True, text=True, check=False
        )
        if version.returncode == 0 and version.stdout.split()[:1] == ["v2.11.9"]:
            import os

            environment = os.environ | {"NAKAMA_DOMAIN": "gameserver.example.invalid"}
            for filename in sys.argv[1:]:
                result = subprocess.run(
                    [
                        local_caddy,
                        "validate",
                        "--config",
                        filename,
                        "--adapter",
                        "caddyfile",
                    ],
                    env=environment,
                    check=False,
                )
                if result.returncode != 0:
                    return result.returncode
            return 0

    container_engine = shutil.which("podman") or shutil.which("docker")
    if container_engine is None:
        print("validate-caddyfile requires Podman or Docker on PATH", file=sys.stderr)
        return 2

    for filename in sys.argv[1:]:
        caddyfile = Path(filename).resolve()
        command = [
            container_engine,
            "run",
            "--rm",
            "--pull=missing",
            "--network=none",
            "--env",
            "NAKAMA_DOMAIN=gameserver.example.invalid",
            "--volume",
            f"{caddyfile}:/etc/caddy/Caddyfile:ro",
            "--entrypoint",
            "caddy",
            IMAGE,
            "validate",
            "--config",
            "/etc/caddy/Caddyfile",
            "--adapter",
            "caddyfile",
        ]
        result = subprocess.run(command, check=False)
        if result.returncode != 0:
            return result.returncode
    return 0


if __name__ == "__main__":
    sys.exit(main())
