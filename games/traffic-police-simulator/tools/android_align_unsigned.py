#!/usr/bin/env python3
"""Align our own unsigned Godot export before the single CI signing step."""
import argparse
from pathlib import Path
import re
import shutil
import struct
from zipfile import ZIP_STORED, ZipFile, ZipInfo

ARM64 = re.compile(r"lib/arm64-v8a/(?:libgodot[^/]*|libc\+\+_shared)\.so\Z")
NATIVE = re.compile(r"lib/[^/]+/[^/]+\.so\Z")
SIGNATURE = re.compile(r"META-INF/(?:[^/]+\.(?:SF|RSA|DSA|EC)|MANIFEST\.MF)\Z", re.I)
PAGE = 16384
LOCAL = struct.Struct("<I22xHH")


def header_offset(raw, entry):
    raw.seek(entry.header_offset)
    data = raw.read(LOCAL.size)
    if len(data) != LOCAL.size:
        raise ValueError("Truncated ZIP local file header")
    magic, name_length, extra_length = LOCAL.unpack(data)
    if magic != 0x04034B50:
        raise ValueError("Invalid ZIP local file header")
    return entry.header_offset + LOCAL.size + name_length + extra_length


def alignment(entry):
    return PAGE if NATIVE.fullmatch(entry.filename) else (4 if entry.compress_type == ZIP_STORED else 1)


def verify_layout(path):
    with ZipFile(path) as apk, path.open("rb") as raw:
        found = []
        for entry in apk.infolist():
            offset = header_offset(raw, entry)
            if offset % alignment(entry):
                raise ValueError(f"Unaligned ZIP data: {entry.filename} offset={offset}")
            if ARM64.fullmatch(entry.filename):
                found.append(entry.filename)
        if len(found) != 2 or len(set(found)) != 2 or not any("libc++_shared" in name for name in found):
            raise ValueError("The Godot and C++ arm64 libraries must both be present")
        return found


def align(source, output):
    if source.resolve() == output.resolve():
        raise ValueError("The unsigned input and output must be distinct")
    if output.exists():
        raise ValueError("Refusing to overwrite an existing alignment output")
    with ZipFile(source) as raw:
        entries = raw.infolist()
        names = [e.filename for e in entries]
        if len(names) != len(set(names)):
            raise ValueError("Ambiguous duplicate APK entries")
        if any(SIGNATURE.fullmatch(n) for n in names):
            raise ValueError("Expected an unsigned APK; do not rewrite signed applications")
        with ZipFile(output, "x", allowZip64=False) as dst:
            for old in entries:
                info = ZipInfo(old.filename, old.date_time)
                info.compress_type = old.compress_type
                info.create_system, info.external_attr = old.create_system, old.external_attr
                info.internal_attr, info.file_size = old.internal_attr, old.file_size
                # The extra-field wrapper adds four bytes. Align even deflated native
                # entries for auditable offsets; Android still extracts those libraries.
                position = dst.fp.tell() + LOCAL.size + len(info.filename.encode("utf-8"))
                needed = (-position) % alignment(info)
                if needed:
                    payload = (-(position + 4)) % alignment(info)
                    info.extra = struct.pack("<HH", 0xC011, payload) + bytes(payload)
                with raw.open(old) as contents, dst.open(info, "w") as aligned:
                    shutil.copyfileobj(contents, aligned, 1 << 20)
    return verify_layout(output)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("source", type=Path)
    p.add_argument("output", type=Path, nargs="?")
    a = p.parse_args()
    native = align(a.source, a.output) if a.output is not None else verify_layout(a.source)
    print("ANDROID_ZIP_ALIGNMENT_OK", " ".join(native))


if __name__ == "__main__":
    main()
