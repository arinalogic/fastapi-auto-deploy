"""Безопасный docker login: читает .env и передаёт пароль без echo/pipe."""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

from dotenv import dotenv_values

ROOT = Path(__file__).resolve().parents[1]


def main() -> int:
    env = dotenv_values(ROOT / ".env")
    host = env.get("REGISTRY_HOST", "")
    user = env.get("REGISTRY_USER", "")
    password = env.get("REGISTRY_PASSWORD", "")

    if not host or not user or not password:
        print(
            "Missing REGISTRY_HOST, REGISTRY_USER or REGISTRY_PASSWORD in .env",
            file=sys.stderr,
        )
        return 1

    result = subprocess.run(
        ["docker", "login", host, "-u", user, "--password-stdin"],
        input=password.encode("utf-8"),
        check=False,
    )
    return result.returncode


if __name__ == "__main__":
    raise SystemExit(main())
