#!/usr/bin/env python3
"""Check Android changes, or regenerate unified patches from an edited tree."""
import argparse
import difflib
import hashlib
import json
from pathlib import Path
import shutil
import tempfile

REPO = Path(__file__).resolve().parents[1]
PATCHES = REPO / "dsh-patches"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--tree", type=Path, default=REPO / "android-app/staging/dshroot/lib")
    cli.add_argument("--upstream", type=Path, help="未打补丁的同版本 dshroot/lib")
    mode = cli.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true")
    mode.add_argument("--write", action="store_true")
    args = cli.parse_args()
    if args.write and not args.upstream:
        cli.error("--write 需要 --upstream 指定同版本干净内核树")
    manifest = PATCHES / "upstream.json"
    base = json.loads(manifest.read_text(encoding="utf-8"))
    for tree in [args.tree, args.upstream]:
        if tree is None:
            continue
        pkg = tree / "node_modules/@deepseek-ai/dsh/package.json"
        if not pkg.is_file() or json.loads(pkg.read_bytes())["version"] != base["version"]:
            cli.error(f"内核版本与 upstream.json 不符，检查 {tree}")

    overlay = PATCHES / "overlay/lib"
    changes = PATCHES / "changes"
    additions = [p for p in overlay.rglob("*") if p.is_file()]
    for src in additions:
        dest = args.tree / src.relative_to(overlay)
        if not dest.is_file() or dest.read_bytes() != src.read_bytes():
            cli.error(f"新增文件不同，直接维护 {src} 后重新构建")
    updates = {}
    for name, hashes in base["files"].items():
        patch = changes / (name.removeprefix("node_modules/") + ".patch")
        if not patch.is_file():
            cli.error(f"找不到补丁 {patch}")
        data = (args.tree / name).read_bytes()
        if digest(data) == hashes["android"]:
            continue
        print(name)
        if not args.write:
            updates[patch] = None
            continue
        original = (args.upstream / name).read_bytes()
        if digest(original) != hashes["upstream"] or original == data:
            cli.error(f"{name} 上游哈希不符或改动为空，拒绝覆盖")
        if b"\r" in data or not data.endswith(b"\n"):
            cli.error(f"{name} 需要使用 LF 并保留末尾换行")
        updates[patch] = "".join(difflib.unified_diff(
            original.decode().splitlines(True), data.decode().splitlines(True),
            "a/" + name, "b/" + name,
        ))
        hashes["android"] = digest(data)

    print(f"检查 {len(base['files'])} 个补丁和 {len(additions)} 个新增文件，差异 {len(updates)} 个")
    if not updates:
        return
    if not args.write:
        raise SystemExit(1)
    cache = REPO / ".cache"
    cache.mkdir(exist_ok=True)
    backup = Path(tempfile.mkdtemp(prefix="patch-backup-", dir=cache))
    shutil.copytree(changes, backup / "changes")
    shutil.copy2(manifest, backup)
    print(f"备份目录 {backup}")
    for patch, content in updates.items():
        patch.write_bytes(content.encode())
    manifest.write_bytes((json.dumps(base, indent=2) + "\n").encode())


if __name__ == "__main__":
    main()
