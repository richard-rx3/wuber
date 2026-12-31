#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Run isolated Discord tests and package only reviewed source and blank settings."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BOT = ROOT / "discord"
FILES = (".gitignore", "LICENSE", "README.md", "bot.test.mjs", "discord.mjs",
         "register.mjs", "worker.mjs", "wrangler.example.json")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--zip", type=Path, help="Write a new source archive")
    args = parser.parse_args()
    if BOT.is_symlink() or any((BOT / name).is_symlink() for name in FILES):
        raise SystemExit("Symlinks are not permitted")
    content = {"discord/" + name: (BOT / name).read_bytes() for name in FILES}
    cfg = json.loads(content["discord/wrangler.example.json"])
    if "BOT_TOKEN" in cfg["vars"] or any(v != "" for v in cfg["vars"].values()):
        raise SystemExit("Keep the example variables empty")
    if (BOT / "LICENSE").read_bytes() != (ROOT / "Wuber/LICENSE").read_bytes():
        raise SystemExit("Use the repository GPL licence")
    subprocess.run(["node", "--test", "bot.test.mjs"], cwd=BOT, check=True)
    subprocess.run(["node", "register.mjs"], cwd=BOT, stdout=subprocess.DEVNULL, check=True)
    import tempfile
    with tempfile.TemporaryDirectory() as folder:
        for name in FILES:
            (Path(folder) / name).write_bytes(content["discord/" + name])
        subprocess.run([sys.executable, "scrub-check.py", folder, "--patterns",
                        "scrub-patterns.public.txt"], cwd=ROOT, check=True)
    if not args.zip:
        return
    args.zip.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(args.zip, "x") as archive:
        for name, data in sorted(content.items()):
            info = zipfile.ZipInfo(name, (2026, 12, 31, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            archive.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
    with zipfile.ZipFile(args.zip) as archive:
        if archive.testzip() or set(archive.namelist()) != set(content) or any(
                archive.read(name) != data for name, data in content.items()):
            raise SystemExit("Bot archive verification failed")
    print("SHA-256", hashlib.sha256(args.zip.read_bytes()).hexdigest(), args.zip.name)


if __name__ == "__main__":
    main()
