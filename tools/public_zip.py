"""The zips of the build for people (task 49.P5): the game and «Как запустить.txt».

    python tools/public_zip.py windows --game build/windows/vysotka.exe --notes tools/public/windows.txt --out build/x/vysotka-windows.zip
    python tools/public_zip.py mac --game build/mac/vysotka-mac.zip --notes tools/public/mac.txt --out build/x/vysotka-mac.zip
    python tools/public_zip.py check-mac build/x/vysotka-mac.zip

windows: a new zip with the exe and the notes (Windows line ends).
mac: Godot's own zip of the .app, copied as it is (its entries keep the Unix
mode: the executable bit of Contents/MacOS/<name>, lost by any zip made on
Windows from files), and the notes added beside the .app; then check-mac.
check-mac: nobody here can start the app, so the zip is read instead: one .app,
its Info.plist with a bundle id, the executable with its x bit, a universal
binary (arm64 and x86_64), each half signed (an LC_CODE_SIGNATURE with a code
directory; ad-hoc flag), _CodeSignature/CodeResources and the .pck in Resources.
Prints "[ ok ]" lines, or "FAIL: ..." and exits 1.
The notes are UTF-8 with a BOM (Notepad and TextEdit both read it as UTF-8).
"""
from __future__ import annotations

import argparse
import shutil
import struct
import sys
import time
import zipfile
from pathlib import Path

NOTES_NAME = "Как запустить.txt"
FAT_MAGIC = 0xCAFEBABE
MH_MAGIC_64 = 0xFEEDFACF
CPU_X86_64 = 0x01000007
CPU_ARM64 = 0x0100000C
LC_CODE_SIGNATURE = 0x1D
CSMAGIC_EMBEDDED_SIGNATURE = 0xFADE0CC0
CSMAGIC_CODEDIRECTORY = 0xFADE0C02
CS_ADHOC = 0x2
EXEC_BITS = 0o111


class Failure(Exception):
    pass


def notes_bytes(path: Path, crlf: bool) -> bytes:
    text = path.read_text(encoding="utf-8-sig").replace("\r\n", "\n")
    if crlf:
        text = text.replace("\n", "\r\n")
    return b"\xef\xbb\xbf" + text.encode("utf-8")


def notes_info(name: str, unix: bool) -> zipfile.ZipInfo:
    info = zipfile.ZipInfo(name, time.localtime()[:6])
    info.compress_type = zipfile.ZIP_DEFLATED
    if unix:
        info.create_system = 3
        info.external_attr = (0o100644 << 16)
    return info


def make_windows(game: Path, notes: Path, out: Path) -> None:
    out.parent.mkdir(parents=True, exist_ok=True)
    out.unlink(missing_ok=True)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as archive:
        archive.write(game, game.name)
        archive.writestr(notes_info(NOTES_NAME, False), notes_bytes(notes, True))
    with zipfile.ZipFile(out) as archive:
        names = archive.namelist()
        if sorted(names) != sorted([game.name, NOTES_NAME]):
            raise Failure(f"{out} holds {names}")
        if archive.getinfo(game.name).file_size != game.stat().st_size:
            raise Failure(f"{game.name} in {out} is not the size of {game}")
    print(f"[ ok ] {out}: {game.name} and {NOTES_NAME} ({out.stat().st_size / 2**20:.1f} MB)")


def make_mac(game: Path, notes: Path, out: Path) -> None:
    out.parent.mkdir(parents=True, exist_ok=True)
    out.unlink(missing_ok=True)
    shutil.copyfile(game, out)
    # Append: the entries Godot wrote stay byte for byte, with their modes.
    with zipfile.ZipFile(out, "a") as archive:
        if NOTES_NAME in archive.namelist():
            raise Failure(f"{game} already holds {NOTES_NAME}")
        archive.writestr(notes_info(NOTES_NAME, True), notes_bytes(notes, False))
    check_mac(out)


def plist_value(plist: str, key: str) -> str:
    marker = f"<key>{key}</key>"
    at = plist.find(marker)
    if at < 0:
        return ""
    start = plist.find("<string>", at)
    end = plist.find("</string>", start)
    return plist[start + len("<string>"):end].strip() if start >= 0 and end >= 0 else ""


def code_directory_flags(binary: bytes, offset: int) -> int:
    """The flags of the code directory of the 64-bit Mach-O at `offset`; -1: not signed."""
    magic, _cpu, _sub, _type, count, _size, _flags, _res = struct.unpack_from("<IiiIIIII", binary, offset)
    if magic != MH_MAGIC_64:
        raise Failure(f"no 64-bit Mach-O at {offset:#x} (magic {magic:#x})")
    at = offset + 32
    for _ in range(count):
        command, size = struct.unpack_from("<II", binary, at)
        if command == LC_CODE_SIGNATURE:
            data_offset, data_size = struct.unpack_from("<II", binary, at + 8)
            blob = offset + data_offset
            super_magic, _length, blobs = struct.unpack_from(">III", binary, blob)
            if super_magic != CSMAGIC_EMBEDDED_SIGNATURE or data_size == 0:
                return -1
            for index in range(blobs):
                _slot, blob_offset = struct.unpack_from(">II", binary, blob + 12 + 8 * index)
                directory = blob + blob_offset
                if struct.unpack_from(">I", binary, directory)[0] == CSMAGIC_CODEDIRECTORY:
                    return struct.unpack_from(">I", binary, directory + 12)[0]
            return -1
        at += size
    return -1


def check_binary(binary: bytes) -> list[str]:
    magic, count = struct.unpack_from(">II", binary, 0)
    if magic != FAT_MAGIC:
        raise Failure(f"the executable is no universal binary (magic {magic:#x})")
    found: dict[int, int] = {}
    for index in range(count):
        cpu, _sub, offset, _size, _align = struct.unpack_from(">iiIII", binary, 8 + 20 * index)
        found[cpu & 0xFFFFFFFF] = offset
    lines = []
    for cpu, name in ((CPU_ARM64, "arm64"), (CPU_X86_64, "x86_64")):
        if cpu not in found:
            raise Failure(f"the universal binary has no {name} half (has {sorted(hex(c) for c in found)})")
        flags = code_directory_flags(binary, found[cpu])
        if flags < 0:
            raise Failure(f"the {name} half is not signed")
        if not flags & CS_ADHOC:
            raise Failure(f"the {name} half is signed, but not ad-hoc (flags {flags:#x})")
        lines.append(f"{name} signed ad-hoc")
    return lines


def check_mac(path: Path) -> None:
    with zipfile.ZipFile(path) as archive:
        infos = archive.infolist()
        tops = sorted({info.filename.split("/", 1)[0] for info in infos})
        apps = [top for top in tops if top.endswith(".app")]
        if len(apps) != 1:
            raise Failure(f"{path} holds {len(apps)} .app at its top ({tops})")
        app = apps[0]
        if NOTES_NAME not in tops:
            raise Failure(f"{path} has no {NOTES_NAME} beside {app}")
        by_name = {info.filename: info for info in infos}
        plist_info = by_name.get(f"{app}/Contents/Info.plist")
        if plist_info is None:
            raise Failure(f"{app} has no Contents/Info.plist")
        plist = archive.read(plist_info).decode("utf-8", "replace")
        bundle_id = plist_value(plist, "CFBundleIdentifier")
        executable = plist_value(plist, "CFBundleExecutable")
        if not bundle_id or not executable:
            raise Failure(f"Info.plist lacks CFBundleIdentifier or CFBundleExecutable ({bundle_id!r}, {executable!r})")
        binary_info = by_name.get(f"{app}/Contents/MacOS/{executable}")
        if binary_info is None:
            raise Failure(f"{app} has no Contents/MacOS/{executable}")
        mode = binary_info.external_attr >> 16
        if binary_info.create_system != 3 or not mode & EXEC_BITS:
            raise Failure(f"Contents/MacOS/{executable} has no executable bit (mode {mode:o})")
        if f"{app}/Contents/_CodeSignature/CodeResources" not in by_name:
            raise Failure(f"{app} has no Contents/_CodeSignature/CodeResources")
        packs = [info for name, info in by_name.items()
                 if name.startswith(f"{app}/Contents/Resources/") and name.endswith(".pck")]
        if len(packs) != 1 or packs[0].file_size == 0:
            raise Failure(f"{app} has {len(packs)} .pck in Contents/Resources (an empty one counts as none)")
        halves = check_binary(archive.read(binary_info))
    print(f"[ ok ] {path.name}: {app} ({bundle_id}), Contents/MacOS/{executable} mode {mode:o}, "
          f"{', '.join(halves)}, _CodeSignature, {packs[0].filename.rsplit('/', 1)[1]} "
          f"{packs[0].file_size / 2**20:.1f} MB, {NOTES_NAME}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n", 1)[0])
    parser.add_argument("kind", choices=["windows", "mac", "check-mac"])
    parser.add_argument("zip", nargs="?", help="check-mac: the zip to read")
    parser.add_argument("--game", type=Path)
    parser.add_argument("--notes", type=Path)
    parser.add_argument("--out", type=Path)
    args = parser.parse_args()
    try:
        if args.kind == "check-mac":
            if not args.zip:
                raise Failure("check-mac needs the zip")
            check_mac(Path(args.zip))
            return 0
        if not (args.game and args.notes and args.out):
            raise Failure(f"{args.kind} needs --game, --notes and --out")
        for given in (args.game, args.notes):
            if not given.is_file():
                raise Failure(f"no file {given}")
        (make_windows if args.kind == "windows" else make_mac)(args.game, args.notes, args.out)
        return 0
    except (Failure, zipfile.BadZipFile, struct.error) as error:
        print(f"FAIL: {error}")
        return 1


if __name__ == "__main__":
    sys.exit(main())
