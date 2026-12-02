"""支援 Windows 長路徑（>260 字元）與 ZIP64 的壓縮與解壓縮工具。"""

from __future__ import annotations

import argparse
import os
import shutil
import sys
import zipfile


def to_long_path(path: str) -> str:
    """在 Windows 上為絕對路徑加上長路徑前綴以避開 MAX_PATH 限制。"""
    abs_path = os.path.abspath(path)
    if os.name != "nt":
        return abs_path
    if abs_path.startswith("\\\\?\\"):
        return abs_path
    if abs_path.startswith("\\\\"):
        return "\\\\?\\UNC\\" + abs_path[2:]
    return "\\\\?\\" + abs_path


def pack_archive(base_dir: str, zip_path: str, targets: list[str], compress_level: int = 1) -> int:
    """將 base_dir 底下的指定檔案與目錄壓縮為 ZIP64 封存檔。"""
    abs_base = os.path.abspath(base_dir)
    lbase = to_long_path(abs_base)
    lzip = to_long_path(zip_path)
    parent = os.path.dirname(lzip)
    if parent:
        os.makedirs(parent, exist_ok=True)

    count = 0
    with zipfile.ZipFile(
        lzip,
        mode="w",
        compression=zipfile.ZIP_DEFLATED,
        compresslevel=compress_level,
        allowZip64=True,
        strict_timestamps=False,
    ) as zf:
        for name in targets:
            rel_name = name.strip("\\/")
            if not rel_name:
                continue
            target_abs = os.path.abspath(os.path.join(abs_base, rel_name))
            if target_abs != abs_base and not target_abs.startswith(abs_base + os.sep):
                raise ValueError(f"目標路徑超出基底目錄：{name}")
            ltarget = to_long_path(target_abs)
            if not os.path.exists(ltarget):
                continue
            if os.path.isfile(ltarget) and not os.path.islink(ltarget):
                zf.write(ltarget, arcname=rel_name.replace("\\", "/"))
                count += 1
            elif os.path.isdir(ltarget):
                for root, _, filenames in os.walk(ltarget):
                    for filename in filenames:
                        fp = os.path.join(root, filename)
                        if os.path.islink(fp) or not os.path.isfile(fp):
                            continue
                        arcname = os.path.relpath(fp, lbase).replace("\\", "/")
                        zf.write(fp, arcname=arcname)
                        count += 1
    return count


def unpack_archive(zip_path: str, dest_dir: str) -> int:
    """將 ZIP 封存檔解壓縮至 dest_dir，支援 Windows 長路徑與 Zip Slip 防護。"""
    abs_dest = os.path.abspath(dest_dir)
    ldest = to_long_path(abs_dest)
    os.makedirs(ldest, exist_ok=True)

    count = 0
    with zipfile.ZipFile(to_long_path(zip_path), mode="r") as zf:
        for info in zf.infolist():
            if info.is_dir():
                continue
            rel = info.filename.replace("/", os.sep).lstrip("\\/")
            if not rel:
                continue
            out_abs = os.path.abspath(os.path.join(abs_dest, rel))
            if out_abs != abs_dest and not out_abs.startswith(abs_dest + os.sep):
                raise ValueError(f"偵測到不安全的壓縮檔路徑：{info.filename}")
            lout = to_long_path(out_abs)
            os.makedirs(os.path.dirname(lout), exist_ok=True)
            with zf.open(info, "r") as src, open(lout, "wb") as dst:
                shutil.copyfileobj(src, dst)
            count += 1
    return count


def remove_tree(target_dir: str) -> None:
    """安全刪除可能包含 Windows 長路徑的目錄樹。"""
    ltarget = to_long_path(target_dir)
    if os.path.exists(ltarget):
        shutil.rmtree(ltarget)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="支援長路徑與 ZIP64 的對話紀錄封存工具")
    sub = parser.add_subparsers(dest="command", required=True)

    p_pack = sub.add_parser("pack", help="壓縮指定子項目為 ZIP")
    p_pack.add_argument("base_dir")
    p_pack.add_argument("zip_path")
    p_pack.add_argument("targets", nargs="+")

    p_unpack = sub.add_parser("unpack", help="解壓縮 ZIP 至目標目錄")
    p_unpack.add_argument("zip_path")
    p_unpack.add_argument("dest_dir")

    p_rm = sub.add_parser("rmtree", help="刪除包含長路徑的目錄")
    p_rm.add_argument("target_dir")

    args = parser.parse_args(argv)
    if args.command == "pack":
        pack_archive(args.base_dir, args.zip_path, args.targets)
    elif args.command == "unpack":
        unpack_archive(args.zip_path, args.dest_dir)
    elif args.command == "rmtree":
        remove_tree(args.target_dir)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
