#!/usr/bin/env python3
"""Generate Arch/Batocera pacman repo databases (hyperled.db & hyperled.files).

Pure-stdlib replacement for ``repo-add`` that runs cleanly on Ubuntu GitHub
Actions runners without pulling an Arch container, and writes dereferenced
``.db`` / ``.files`` copies suitable for static hosting on GitHub Pages.
"""

from __future__ import annotations

import argparse
import hashlib
import io
import subprocess
import tarfile
from pathlib import Path


def _parse_pkginfo(raw: str) -> dict[str, list[str]]:
    fields: dict[str, list[str]] = {}
    for line in raw.splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        k, v = line.split("=", 1)
        fields.setdefault(k.strip(), []).append(v.strip())
    return fields


def _inspect_pkg_zst(pkg_path: Path) -> tuple[dict[str, list[str]], list[str]]:
    # Decompress .pkg.tar.zst via zstd CLI into tarfile stream
    proc = subprocess.run(
        ["zstd", "-dc", str(pkg_path)],
        check=True,
        stdout=subprocess.PIPE,
    )
    pkginfo: dict[str, list[str]] = {}
    file_list: list[str] = []
    with tarfile.open(fileobj=io.BytesIO(proc.stdout), mode="r:") as tf:
        for member in tf.getmembers():
            name = member.name
            while name.startswith("./"):
                name = name[2:]
            name = name.lstrip("/")
            if name == ".PKGINFO":
                src = tf.extractfile(member)
                if src is not None:
                    pkginfo = _parse_pkginfo(src.read().decode("utf-8", errors="replace"))
            elif name and not name.startswith("."):
                file_list.append(name + ("/" if member.isdir() else ""))
    return pkginfo, sorted(file_list)


def _format_desc(pkg_path: Path, info: dict[str, list[str]]) -> str:
    data = pkg_path.read_bytes()
    md5 = hashlib.md5(data).hexdigest()
    sha256 = hashlib.sha256(data).hexdigest()

    def first(key: str, default: str = "") -> str:
        vals = info.get(key)
        return vals[0] if vals else default

    sections: list[tuple[str, list[str]]] = [
        ("FILENAME", [pkg_path.name]),
        ("NAME", [first("pkgname", "hyperled")]),
        ("BASE", [first("pkgbase", first("pkgname", "hyperled"))]),
        ("VERSION", [first("pkgver", "1.0.0-1")]),
        ("DESC", [first("pkgdesc", "HyperLED for Batocera")]),
        ("GROUPS", info.get("group", ["sys-services"])),
        ("CSIZE", [str(len(data))]),
        ("ISIZE", [first("size", "0")]),
        ("MD5SUM", [md5]),
        ("SHA256SUM", [sha256]),
        ("URL", [first("url", "https://github.com/wholee/HyperLED")]),
        ("LICENSE", info.get("license", ["MIT"])),
        ("ARCH", [first("arch", "x86_64")]),
        ("BUILDDATE", [first("builddate", "0")]),
        ("PACKAGER", [first("packager", "HyperLED CI")]),
    ]
    lines: list[str] = []
    for key, vals in sections:
        clean_vals = [v for v in vals if v]
        if not clean_vals:
            continue
        lines.append(f"%{key}%")
        lines.extend(clean_vals)
        lines.append("")
    return "\n".join(lines) + "\n"


def _add_bytes(tf: tarfile.TarFile, arcname: str, payload: bytes) -> None:
    ti = tarfile.TarInfo(name=arcname)
    ti.size = len(payload)
    ti.mode = 0o644
    tf.addfile(ti, io.BytesIO(payload))


def build_repo_db(repo_dir: Path, db_name: str = "hyperled") -> None:
    pkgs = sorted(repo_dir.glob("*.pkg.tar.zst"))
    if not pkgs:
        raise SystemExit(f"No .pkg.tar.zst files found in {repo_dir}")

    db_tar_gz = repo_dir / f"{db_name}.db.tar.gz"
    files_tar_gz = repo_dir / f"{db_name}.files.tar.gz"

    with tarfile.open(db_tar_gz, "w:gz") as db_tf, tarfile.open(files_tar_gz, "w:gz") as files_tf:
        for pkg in pkgs:
            info, file_list = _inspect_pkg_zst(pkg)
            pkgname = (info.get("pkgname") or ["hyperled"])[0]
            pkgver = (info.get("pkgver") or ["1.0.0-1"])[0]
            entry_dir = f"{pkgname}-{pkgver}"
            desc_bytes = _format_desc(pkg, info).encode("utf-8")
            files_bytes = ("%FILES%\n" + "\n".join(file_list) + "\n").encode("utf-8")
            _add_bytes(db_tf, f"{entry_dir}/desc", desc_bytes)
            _add_bytes(files_tf, f"{entry_dir}/desc", desc_bytes)
            _add_bytes(files_tf, f"{entry_dir}/files", files_bytes)

    # Static HTTP hosts (GitHub Pages) require dereferenced copies for .db / .files
    (repo_dir / f"{db_name}.db").write_bytes(db_tar_gz.read_bytes())
    (repo_dir / f"{db_name}.files").write_bytes(files_tar_gz.read_bytes())
    print(f"[pacman] Generated {db_name}.db and {db_name}.files in {repo_dir} ({len(pkgs)} pkg)")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repo_dir", type=Path)
    parser.add_argument("--name", default="hyperled")
    args = parser.parse_args()
    build_repo_db(args.repo_dir, args.name)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
