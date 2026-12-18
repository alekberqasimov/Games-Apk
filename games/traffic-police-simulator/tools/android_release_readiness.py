#!/usr/bin/env python3
"""Inspect a signed CI APK. This is evidence, never a Play upload or approval."""
import argparse
import json
import re
import struct
import zipfile
from pathlib import Path

PAGE = 16384
PUBLIC_TEST_CERT = "447813540af0c5f5841f51d819ca0dba679d2f6fd4e1548f33e2d77efe72eef5"
PLAY_TARGET = 36  # Official Play policy checked 2026-12-18; recheck at release.
NATIVE = re.compile(r"lib/([^/]+)/[^/]+\.so$")


def parse_badging(badging):
    fields = re.search(
        r"^package: name='([^']+)' versionCode='([0-9]+)' versionName='([^']+)'",
        badging, re.MULTILINE,
    )
    target = re.search(r"^targetSdkVersion:'([0-9]+)'", badging, re.MULTILINE)
    minimum = re.search(r"^sdkVersion:'([0-9]+)'", badging, re.MULTILINE)
    if not (fields and target and minimum):
        raise ValueError("aapt badging missing package, version or SDK metadata")
    return {
        "package": fields[1],
        "version_code": int(fields[2]),
        "version_name": fields[3],
        "min_sdk": int(minimum[1]),
        "target_sdk": int(target[1]),
        "permissions": sorted(set(re.findall(
            r"^uses-permission(?:-sdk-\d+)?: name='([^']+)'", badging, re.MULTILINE
        ))),
    }


def elf_16k(zip_reader, item):
    big64 = struct.Struct("<II6Q")
    small32 = struct.Struct("<8I")
    with zip_reader.open(item) as so:
        header = so.read(64)
        if len(header) < 64 or header[:4] != b"\x7fELF" or header[5] != 1:
            raise ValueError(f"{item.filename}: expected a little-endian ELF library")
        if header[4] == 2:
            table, width, entries = struct.unpack_from("<Q", header, 32)[0], *struct.unpack_from("<HH", header, 54)
            shape = big64
            offset_ix, vaddr_ix, alignment_ix = 2, 3, 7
        elif header[4] == 1:
            table, width, entries = struct.unpack_from("<I", header, 28)[0], *struct.unpack_from("<HH", header, 42)
            shape = small32
            offset_ix, vaddr_ix, alignment_ix = 1, 2, 7
        else:
            raise ValueError(f"{item.filename}: unexpected ELF class")
        if not shape.size <= width <= 256 or not 1 <= entries <= 4096 or table + width * entries > item.file_size:
            raise ValueError(f"{item.filename}: invalid ELF program-header table")
        if table > 1024 * 1024:
            raise ValueError(f"{item.filename}: unexpected ELF program-header offset")
        so.seek(table)
        loads = []
        for _ in range(entries):
            values = shape.unpack_from(so.read(width))
            if values[0] == 1:  # PT_LOAD
                loads.append({
                    "alignment": values[alignment_ix],
                    "offset_congruent_16k": (values[offset_ix] - values[vaddr_ix]) % PAGE == 0,
                })
        if not loads:
            raise ValueError(f"{item.filename}: no loadable ELF segments")
        return all(s["alignment"] >= PAGE and s["offset_congruent_16k"] for s in loads), loads


def inspect_native(apk):
    libraries = {}
    with zipfile.ZipFile(apk) as arc, apk.open("rb") as raw:
        for item in arc.infolist():
            matched = NATIVE.fullmatch(item.filename)
            if matched is None:
                continue
            abi = matched[1]
            if item.filename in libraries:
                raise ValueError(f"duplicate library: {item.filename}")
            result = {"abi": abi, "stored": item.compress_type == zipfile.ZIP_STORED}
            if result["stored"]:
                raw.seek(item.header_offset)
                header = raw.read(30)
                if header[:4] != b"PK\x03\x04" or len(header) != 30:
                    raise ValueError(f"{item.filename}: invalid ZIP local header")
                name_size, extra_size = struct.unpack_from("<HH", header, 26)
                data_offset = item.header_offset + 30 + name_size + extra_size
                result["zip_offset_16k"] = data_offset % PAGE == 0
            if abi in {"arm64-v8a", "x86_64"}:
                result["load_segments_16k"], result["elf_loads"] = elf_16k(arc, item)
            libraries[item.filename] = result
    if not any(lib["abi"] == "arm64-v8a" for lib in libraries.values()):
        raise ValueError("expected a 64-bit arm64 build")
    return libraries


def report(manifest, apk, certificate):
    opens = []
    if manifest["package"].endswith(".test") or certificate == PUBLIC_TEST_CERT:
        opens.append("PUBLIC_TEST_PACKAGE_OR_SIGNER_NOT_FOR_PLAY")
    if manifest["target_sdk"] < PLAY_TARGET:
        opens.append(f"TARGET_SDK_BELOW_{PLAY_TARGET}")
    native = inspect_native(apk)
    for path, lib in native.items():
        if (lib.get("load_segments_16k") is False or
                (lib["abi"] in {"arm64-v8a", "x86_64"} and lib.get("zip_offset_16k") is False)):
            opens.append("NATIVE_16KB_FIX_REQUIRED:" + path)
    opens.extend([
        "STORE_AAB_AND_SPLIT_APK_NOT_VERIFIED",
        "PROTECTED_UPLOAD_KEY_AND_PLAY_APP_SIGNING_NOT_VERIFIED",
        "PHYSICAL_ANDROID_UPGRADE_AND_THERMAL_GATE_PENDING",
        "STORE_LISTING_CONTENT_RATING_AND_PRIVACY_REVIEW_PENDING",
    ])
    return {
        "assessment": "NOT_PLAY_READY",
        "scope": "APK evidence, not a console or policy determination",
        "manifest": manifest,
        "signer_sha256_from_ci": certificate,
        "libraries": native,
        "open": opens,
    }


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--apk", type=Path, required=True)
    p.add_argument("--manifest", type=Path, required=True, help="aapt dump badging text for the same APK")
    p.add_argument("--certificate", type=Path, required=True, help="CI-verified certificate.sha256")
    p.add_argument("--output", type=Path, required=True)
    a = p.parse_args()
    certificate = a.certificate.read_text(encoding="ascii").strip().lower()
    if re.fullmatch("[a-f0-9]{64}", certificate) is None:
        p.error("invalid certificate digest evidence")
    try:
        result = report(parse_badging(a.manifest.read_text()), a.apk, certificate)
    except (ValueError, struct.error, zipfile.BadZipFile) as exc:
        p.error(str(exc))
    a.output.write_text(json.dumps(result, indent=2) + "\n")
    print("ANDROID_READINESS_RECORDED", result["assessment"], f"open={len(result['open'])}")


if __name__ == "__main__":
    main()
