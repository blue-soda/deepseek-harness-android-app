#!/usr/bin/env python3
"""Verify the files shipped in an APK independently of the staging directory."""
import hashlib
import io
import json
from pathlib import Path
import sys
from zipfile import ZipFile

REPO = Path(__file__).resolve().parents[1]


def check(condition, reason):
    if not condition:
        sys.exit(f"!! APK verification failed: {reason}")


def verify(apk, emulator):
    with ZipFile(apk) as outer:
        manifest = outer.read("assets/kernel-manifest.tsv").decode().splitlines()
        fields = dict(line.split("=", 1) for line in outer.read("assets/payload_manifest.txt")
                      .decode().splitlines() if "=" in line and not line.startswith("subtree "))
        version = outer.read("assets/dshroot_kernel_version.txt").decode().strip()
        raw = outer.read("assets/payload.zip")
    check(hashlib.sha256(raw).hexdigest() == fields["payload_zip_sha256"], "payload SHA-256")
    with ZipFile(io.BytesIO(raw)) as payload:
        files = [entry for entry in payload.infolist() if not entry.is_dir()]
        paths = {entry.filename for entry in files}
        check(len(paths) == len(files) == int(fields["entries"]), "duplicate or missing entries")
        size = sum(f.file_size for f in files)
        check(size == int(fields["bytes"]), "unpacked size")
        print(f"   payload 清单 entries={len(files)} bytes={size}")

        pending = {p for p in paths if p.startswith("dshroot/")}
        count = len(pending)
        for line in manifest:
            if line.startswith("#"):
                continue
            name, length, digest = line.split("\t")
            check(name in pending, name)
            data = payload.read(name)
            check(len(data) == int(length) and hashlib.sha256(data).hexdigest() == digest, name)
            pending.remove(name)
        check(count and not pending, f"untracked kernel files: {sorted(pending)[:3]}")

        base = "dshroot/lib/node_modules/@deepseek-ai/"
        pin = json.loads((REPO / "android-app/kernel/package.json").read_text())["dependencies"]["@deepseek-ai/dsh"]
        check(pin == version, "kernel marker")
        for package in ("dsh", "dsh-app-boot"):
            check(json.loads(payload.read(base + package + "/package.json"))["version"] == pin, package)

        patches = json.loads((REPO / "dsh-patches/upstream.json").read_text())
        check(patches["version"] == version, "patch version")
        for name, hashes in patches["files"].items():
            check(hashlib.sha256(payload.read("dshroot/lib/" + name)).hexdigest() == hashes["android"], name)
        overlay = REPO / "dsh-patches/overlay/lib"
        for src in overlay.rglob("*"):
            if src.is_file():
                name = "dshroot/lib/" + src.relative_to(overlay).as_posix()
                check(payload.read(name) == src.read_bytes(), name)
        for src in (REPO / "plugins").glob("dsh-tool-*/lib/*.js"):
            name = base + src.relative_to(REPO / "plugins").as_posix()
            check(payload.read(name) == src.read_bytes(), name)
        check(payload.read("dshhome/cordis.patch.yml") == (REPO / "config/cordis.patch.yml").read_bytes(), "cordis.patch.yml")
        for folder in ("bin", "lib"):
            prefix = f"runtime/{folder}/"
            for line in payload.read(prefix + "LINKS.txt").decode().splitlines():
                alias, target = line.split("\t")
                check(prefix + target in paths, f"broken alias {alias} -> {target}")
        for lib in ("libz.so", "libcrypto.so", "libssl.so"):
            name = "runtime/lib/" + lib
            if emulator:
                check(payload.read(name)[18:20] == b"\x3e\0", name)
            else:
                check(name not in paths or payload.read(name)[18:20] == b"\xb7\0", name)
        for tool in ("bash", "git", "node", "rg", "curl"):
            wrapper = "bin/emu/" + tool
            check((wrapper in paths) == emulator, wrapper)
            if emulator:
                directory = "bin" if tool in ("bash", "git") else "runtime/bin"
                command = 'exec "${0%/*}/../../' + directory + '/' + tool + '" "$@"'
                check(command in payload.read(wrapper).decode(), wrapper)
        check(payload.read("runtime/bin/node")[18:20] == b"\xb7\0", "ARM64 Node")
        print(f"   DSH {version} · {count} kernel hashes · overlay, plugins, aliases and ABI OK")


if __name__ == "__main__":
    verify(sys.argv[1], "--emulator" in sys.argv[2:])
