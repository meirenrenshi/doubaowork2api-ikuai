"""Fix bind-mounted data dir ownership on iKuai / NAS hosts, then drop privileges.

The gateway runs as uid 10001 (app). On router/NAS Docker hosts the mounted host
directories are usually root:root 755, so SecurityStore cannot create its
.settings-*.tmp file and the container restart-loops at startup.

This entrypoint starts as root, chowns the two persistent directories to 10001,
then execs the command as uid 10001. No extra packages needed (pure stdlib).
"""
from __future__ import annotations

import os
import sys
from pathlib import Path

APP_UID = 10001
APP_GID = 10001
WORKDIR = Path("/app")


def persistent_dirs() -> list[Path]:
    result: list[Path] = []
    for name, default in (
        ("DOUBAO_WORK_DATA_DIR", "data"),
        ("DOUBAO_WORK_ACCOUNTS_DIR", "accounts"),
    ):
        raw = os.getenv(name) or default
        path = Path(raw).expanduser()
        if not path.is_absolute():
            path = WORKDIR / path
        result.append(path)
    return result


def fix_ownership() -> None:
    for path in persistent_dirs():
        try:
            path.mkdir(parents=True, exist_ok=True)
            os.chown(path, APP_UID, APP_GID)
            os.chmod(path, 0o700)
            for root, dirs, files in os.walk(path):
                for entry in dirs + files:
                    try:
                        os.lchown(os.path.join(root, entry), APP_UID, APP_GID)
                    except OSError:
                        pass
        except OSError as exc:
            # NTFS / exFAT bind mounts do not support chown. Keep going and let
            # the app surface a real write error if the mount is truly unusable.
            print(
                f"[entrypoint] warning: cannot fix ownership of {path}: {exc}",
                file=sys.stderr,
            )


def main() -> None:
    if len(sys.argv) < 2:
        print("[entrypoint] no command given", file=sys.stderr)
        sys.exit(1)
    if os.geteuid() == 0:
        fix_ownership()
        os.setgroups([])
        os.setgid(APP_GID)
        os.setuid(APP_UID)
    os.execvp(sys.argv[1], sys.argv[1:])


if __name__ == "__main__":
    main()
