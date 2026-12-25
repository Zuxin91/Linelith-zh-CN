#!/usr/bin/env python3
"""Build a localized Linelith PCK from the user's own original game archive.

The tool never downloads or bundles the game. It reads the original Godot 3
PCK v1 archive, overlays the compiled localization resources from ./patch and
writes a new archive. The input archive is left untouched.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import struct
import sys
from pathlib import Path

MAGIC = b"GDPC"
PCK_FORMAT_VERSION = 1
ALIGNMENT = 16
REPO_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_PATCH_DIR = REPO_ROOT / "patch"
DEFAULT_MANIFEST = REPO_ROOT / "manifest.json"


def align(value: int, alignment: int) -> int:
    return (value + alignment - 1) // alignment * alignment


def parse_pck(data: bytes) -> tuple[tuple[int, int, int, int], list[int], dict[str, bytes]]:
    if len(data) < 88 or data[:4] != MAGIC:
        raise ValueError("不是有效的 Godot PCK 文件（缺少 GDPC 文件头）")
    version, major, minor, patch = struct.unpack_from("<4I", data, 4)
    if version != PCK_FORMAT_VERSION:
        raise ValueError(f"只支持 Godot 3 PCK v1，当前格式版本为 {version}")
    reserved = list(struct.unpack_from("<16I", data, 20))
    count = struct.unpack_from("<I", data, 84)[0]
    pos = 88
    entries: dict[str, bytes] = {}
    for _ in range(count):
        if pos + 4 > len(data):
            raise ValueError("PCK 文件表被截断")
        name_len = struct.unpack_from("<I", data, pos)[0]
        pos += 4
        raw_name = data[pos:pos + name_len]
        pos += name_len
        name = raw_name.rstrip(b"\0").decode("utf-8")
        if not name.startswith("res://"):
            raise ValueError(f"PCK 中包含非 res:// 路径: {name!r}")
        if pos + 32 > len(data):
            raise ValueError("PCK 文件记录被截断")
        offset, size = struct.unpack_from("<QQ", data, pos)
        pos += 16
        md5 = data[pos:pos + 16]
        pos += 16
        if offset + size > len(data):
            raise ValueError(f"PCK 文件数据越界: {name}")
        content = data[offset:offset + size]
        if hashlib.md5(content).digest() != md5:
            raise ValueError(f"PCK 文件校验失败: {name}")
        if name in entries:
            raise ValueError(f"PCK 文件表包含重复路径: {name}")
        entries[name] = content
    return (version, major, minor, patch), reserved, entries


def load_patch_files(patch_dir: Path) -> dict[str, bytes]:
    if not patch_dir.is_dir():
        raise ValueError(f"找不到补丁目录: {patch_dir}")
    result: dict[str, bytes] = {}
    for path in sorted(patch_dir.rglob("*"), key=lambda p: p.relative_to(patch_dir).as_posix()):
        if not path.is_file():
            continue
        rel = path.relative_to(patch_dir).as_posix()
        # Ignore hidden files such as .DS_Store; everything else mirrors res://.
        if any(part.startswith(".") for part in rel.split("/")):
            continue
        result["res://" + rel] = path.read_bytes()
    if not result:
        raise ValueError(f"补丁目录为空: {patch_dir}")
    return result


def pack_pck(header: tuple[int, int, int, int], reserved: list[int], entries: dict[str, bytes]) -> bytes:
    # Match the deterministic, case-insensitive path order used by the verified
    # Windows build; this also makes rebuilt archives byte-for-byte reproducible.
    names = sorted(entries, key=str.casefold)
    version, major, minor, patch = header
    out = bytearray()
    out += MAGIC
    out += struct.pack("<4I", version, major, minor, patch)
    out += struct.pack("<16I", *reserved)
    out += struct.pack("<I", len(names))

    pos = len(out)
    for name in names:
        pos += 4 + len(name.encode("utf-8")) + 16 + 16

    data_start = align(pos, ALIGNMENT)
    offsets: list[int] = []
    current = data_start
    for name in names:
        offsets.append(current)
        current = align(current + len(entries[name]), ALIGNMENT)

    for name, offset in zip(names, offsets):
        raw_name = name.encode("utf-8")
        content = entries[name]
        out += struct.pack("<I", len(raw_name))
        out += raw_name
        out += struct.pack("<QQ", offset, len(content))
        out += hashlib.md5(content).digest()
    if len(out) != pos:
        raise AssertionError("internal file-table size mismatch")

    for name, offset in zip(names, offsets):
        if len(out) > offset:
            raise AssertionError("internal data alignment mismatch")
        out += b"\0" * (offset - len(out))
        out += entries[name]
    return bytes(out)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Overlay the Linelith zh-CN localization resources onto a user-owned original PCK.",
    )
    parser.add_argument("original", type=Path, help="original Linelith.pck (Godot 3.4.4)")
    parser.add_argument("output", type=Path, help="path for the generated localized Linelith.pck")
    parser.add_argument("--patch-dir", type=Path, default=DEFAULT_PATCH_DIR, help="directory of compiled resources")
    parser.add_argument("--manifest", type=Path, default=DEFAULT_MANIFEST, help="manifest.json with expected hashes")
    parser.add_argument("--allow-unverified-input", action="store_true", help="permit a different original PCK build")
    args = parser.parse_args()

    if args.original.resolve() == args.output.resolve():
        parser.error("output must differ from original; the original file is never modified in place")

    data = args.original.read_bytes()
    original_sha = hashlib.sha256(data).hexdigest()
    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    expected_original = manifest["original_pck"]["sha256"]
    expected_output = manifest["patched_pck"]["sha256"]
    engine = manifest["engine"]

    if original_sha != expected_original and not args.allow_unverified_input:
        print(
            "错误: 输入不是已验证的原版 Linelith.pck。\n"
            f"  期望 SHA-256: {expected_original}\n  实际 SHA-256: {original_sha}\n"
            "本补丁仅验证于 Steam 版 Linelith（Godot 3.4.4）。如确认版本兼容，"
            "可加 --allow-unverified-input 强制尝试。",
            file=sys.stderr,
        )
        return 2

    if engine != "3.4.4":
        print(f"提示: manifest 记录的目标引擎版本为 {engine}，本脚本仅支持 Godot 3 PCK v1。")

    header, reserved, entries = parse_pck(data)
    patch_files = load_patch_files(args.patch_dir)
    changed = sorted(k for k in patch_files if k in entries and entries[k] != patch_files[k])
    added = sorted(k for k in patch_files if k not in entries)
    unchanged = sorted(k for k in patch_files if k in entries and entries[k] == patch_files[k])
    for name in sorted(patch_files):
        entries[name] = patch_files[name]

    output = pack_pck(header, reserved, entries)
    output_sha = hashlib.sha256(output).hexdigest()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_bytes(output)

    print(f"原始 PCK: {args.original} ({len(data):,} bytes, SHA-256 {original_sha})")
    print(f"补丁目录: {args.patch_dir}")
    print(f"  修改: {len(changed)} 个 -> {', '.join(changed)}")
    print(f"  新增: {len(added)} 个 -> {', '.join(added)}")
    if unchanged:
        print(f"  已相同（跳过）: {len(unchanged)} 个")
    print(f"输出 PCK: {args.output} ({len(output):,} bytes)")
    print(f"输出 SHA-256: {output_sha}")

    if output_sha == expected_output:
        print("校验通过: 输出与已验证的 v1.0.0 汉化包逐字节一致。")
        return 0
    if original_sha == expected_original and not args.allow_unverified_input:
        print(
            "警告: 输出与 manifest 记录的已验证哈希不一致；可能是补丁文件被修改。\n"
            f"  期望: {expected_output}",
            file=sys.stderr,
        )
        return 3
    print("提示: 使用了非标准原版或自定义补丁，输出哈希与已验证版本不同；未视为错误。")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
