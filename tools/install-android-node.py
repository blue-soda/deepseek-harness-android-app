#!/usr/bin/env python3
"""Upgrade the staged Termux runtime without changing the cached base archive."""
import hashlib
import io
import os
from pathlib import Path
import subprocess
import sys
import tarfile

PREFIX = "./data/data/com.termux/files/usr/"
BASE = "https://packages.termux.dev/apt/termux-main/pool/main"
PACKAGES = {
    "n/nodejs/nodejs_26.14.0_aarch64.deb": (
        "04d8939b6fc4ff3d7c42d46c9700a214813e51e1385451eb2d52725bf269618c",
        ["bin/node", "share/doc/nodejs/copyright"],
    ),
    "libi/libicu/libicu_79.1_aarch64.deb": (
        "83c980a010e957738e3567127801d66a1b9bd7e404a4fda98788048ee57d606c",
        ["lib/libicudata.so.79.1", "lib/libicui18n.so.79.1", "lib/libicuuc.so.79.1",
         "share/doc/libicu/LICENSE"],
    ),
}


def download(cache, package, digest):
    deb = cache / Path(package).name
    if not deb.is_file() or hashlib.sha256(deb.read_bytes()).hexdigest() != digest:
        tmp = deb.with_suffix(".part")
        subprocess.run(["curl", "-fsSL", "--retry", "3", "-o", str(tmp),
                        f"{BASE}/{package}"], check=True)
        if hashlib.sha256(tmp.read_bytes()).hexdigest() != digest:
            sys.exit(f"SHA-256 mismatch: {package}")
        tmp.replace(deb)
    return deb.read_bytes()


def data_tar(raw):
    # Debian ar archives have 60-byte headers and even-aligned members.
    offset = 8
    while offset + 60 <= len(raw):
        header = raw[offset:offset + 60]
        size = int(header[48:58])
        offset += 60
        if header.startswith(b"data.tar."):
            return tarfile.open(fileobj=io.BytesIO(raw[offset:offset + size]))
        offset += size + size % 2
    raise ValueError("missing data.tar in Termux package")


def main(runtime):
    cache = Path(os.environ.get("DSH_BUILD_CACHE", Path(__file__).resolve().parents[1] / ".cache")) / "termux/debs"
    cache.mkdir(parents=True, exist_ok=True)
    lib = runtime / "lib"
    links = lib / "LINKS.txt"
    # Only the original Node used ICU 78. Keep other tools' versioned aliases.
    aliases = [line for line in links.read_text().splitlines() if not line.startswith("libicu")]
    for old in lib.glob("libicu*.so*"):
        old.unlink()
    for package, (digest, files) in PACKAGES.items():
        with data_tar(download(cache, package, digest)) as archive:
            for name in files:
                target = runtime / name
                target.parent.mkdir(parents=True, exist_ok=True)
                with archive.extractfile(PREFIX + name) as src:
                    target.write_bytes(src.read())
                if name.startswith("lib/"):
                    aliases.append(f"{target.stem}\t{target.name}")
    links.write_text("\n".join(aliases) + "\n")
    (runtime / "bin/node").chmod(0o755)
    print("  Android Node.js 26.14.0 + ICU 79.1 (SHA-256 OK)")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
