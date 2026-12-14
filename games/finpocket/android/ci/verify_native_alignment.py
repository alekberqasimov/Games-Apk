#!/usr/bin/env python3
"""Check every packaged 64-bit ELF LOAD segment for 16 KiB compatibility.

ZIP alignment is independently checked by Android zipalign. This script does
not replace a 16 KiB Android runtime test.
"""
import re
import struct
import sys
from zipfile import ZipFile

PAGE = 16384
ABI = {"arm64-v8a": 183, "x86_64": 62}
PATTERN = re.compile(r"^(?:[^/]+/)?lib/(arm64-v8a|x86_64)/[^/]+[.]so$")


def inspect_elf(data, machine):
    if len(data) < 64 or data[:6] != b"\x7fELF\x02\x01":
        raise ValueError("Expected little-endian ELF64")
    if struct.unpack_from("<H", data, 18)[0] != machine:
        raise ValueError("Wrong ELF machine for ABI")
    offset = struct.unpack_from("<Q", data, 32)[0]
    stride, count = struct.unpack_from("<HH", data, 54)
    if stride < 56 or not count or offset + stride * count > len(data):
        raise ValueError("Invalid program header table")
    loads = []
    for i in range(count):
        kind, flags, fileoff, vaddr, paddr, filesz, memsz, align = struct.unpack_from(
            "<IIQQQQQQ", data, offset + i * stride
        )
        if kind != 1:  # PT_LOAD
            continue
        if align < PAGE or align & (align - 1):
            raise ValueError(f"LOAD segment alignment {align} is insufficient")
        if (vaddr - fileoff) % PAGE or fileoff + filesz > len(data) or filesz > memsz:
            raise ValueError("Invalid LOAD segment offset or size")
        loads.append(align)
    if not loads:
        raise ValueError("No LOAD segments")
    return loads


def inspect_package(path):
    found = set()
    count = 0
    with ZipFile(path) as archive:
        for item in archive.infolist():
            match = PATTERN.fullmatch(item.filename)
            if not match:
                continue
            abi = match.group(1)
            if item.file_size > 100 * 1024 * 1024:
                raise ValueError("Unexpectedly large native library")
            try:
                loads = inspect_elf(archive.read(item), ABI[abi])
            except ValueError as exc:
                raise ValueError(f"{item.filename}: {exc}") from exc
            print(f"{item.filename}: PASS; LOAD alignment={loads}")
            count += 1
            if item.filename.endswith("/libsqlcipher.so"):
                found.add(abi)
    if found != set(ABI):
        raise ValueError("Expected SQLCipher in both supported 64-bit ABIs")
    print(f"{path}: PASS ({count} 64-bit native libraries); runtime test still required")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("Usage: verify_native_alignment.py APK AAB")
    for package in sys.argv[1:]:
        inspect_package(package)
