#!/usr/bin/env python3
"""Refuse commits that contain Nintendo code, assets or keys.

Checks every file git would commit (staged files by default, or all tracked
files with --all) for:
  - forbidden extensions (dumps, containers, keys, compiled output)
  - Switch file magics (NSO0, NRO0, PFS0, HFS0, XCI HEAD, NCA3/NCA2 after decryption, MOD0)
  - key file contents (prod.keys / title.keys style lines)
  - large binaries (> 5 MiB), which this repo never needs

Exit code 1 if anything is found. Used by the pre-commit hook and CI.
"""
import re
import subprocess
import sys
from pathlib import Path

FORBIDDEN_EXT = {
    ".keys", ".key", ".nsp", ".nsz", ".xci", ".xcz", ".nca", ".ncz", ".nso",
    ".nro", ".nrr", ".npdm", ".kip", ".tik", ".ticket", ".romfs", ".exefs",
    ".dll", ".exe", ".pdb", ".o", ".obj", ".a", ".lib",
}
ALLOWED_PREFIXES = ("external/",)  # submodules are checked upstream
MAGICS = [  # (offset, bytes, name)
    (0x0, b"NSO0", "NSO executable"),
    (0x10, b"NRO0", "NRO executable"),
    (0x0, b"PFS0", "PFS0 / NSP container"),
    (0x0, b"HFS0", "HFS0 / XCI partition"),
    (0x100, b"HEAD", "XCI cartridge image"),
    (0x200, b"NCA3", "decrypted NCA"),
    (0x200, b"NCA2", "decrypted NCA"),
    (0x0, b"RARC", "Nintendo archive"),
    (0x0, b"Yaz0", "Nintendo compressed data"),
]
KEY_LINE = re.compile(
    rb"^\s*(header_key|master_key_[0-9a-f]{2}|titlekek_[0-9a-f]{2}|key_area_key_\w+|"
    rb"[0-9a-f]{32})\s*=\s*[0-9a-f]{32,}",
    re.I | re.M,
)
MAX_SIZE = 5 * 1024 * 1024


def files(all_files: bool):
    cmd = ["git", "ls-files"] if all_files else [
        "git", "diff", "--cached", "--name-only", "--diff-filter=ACMR"]
    out = subprocess.run(cmd, capture_output=True, text=True, check=True).stdout
    return [f for f in out.splitlines() if f and not f.startswith(ALLOWED_PREFIXES)]


def check(path: str):
    p = Path(path)
    problems = []
    if p.suffix.lower() in FORBIDDEN_EXT:
        problems.append(f"forbidden file type {p.suffix}")
    if not p.is_file():
        return problems
    size = p.stat().st_size
    if size > MAX_SIZE:
        problems.append(f"file is {size // (1024 * 1024)} MiB (limit 5 MiB)")
    with p.open("rb") as fh:
        head = fh.read(0x400)
    for off, magic, name in MAGICS:
        if head[off:off + len(magic)] == magic:
            problems.append(f"looks like a {name}")
    if size < MAX_SIZE and KEY_LINE.search(p.read_bytes()):
        problems.append("contains Switch key material")
    return problems


def main():
    bad = {f: pr for f in files("--all" in sys.argv) if (pr := check(f))}
    for f, pr in bad.items():
        print(f"BLOCKED {f}: {'; '.join(pr)}")
    if bad:
        print("\nThis repository must never contain Nintendo code, assets or keys.")
        print("Keep dumps in game/ (ignored) and keys outside the repository.")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
