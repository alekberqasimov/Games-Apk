"""Synthetic package metadata tests. This does not build or sign an APK."""
from pathlib import Path
import struct
import tempfile
import unittest
import zipfile

from android_align_unsigned import align
from android_release_readiness import PUBLIC_TEST_CERT, parse_badging, report, require_static_16k


def synthetic_elf(alignment):
    image = bytearray(128)
    image[:6] = b"\x7fELF\x02\x01"
    struct.pack_into("<Q", image, 32, 64)
    struct.pack_into("<HH", image, 54, 56, 1)
    struct.pack_into("<II6Q", image, 64, 1, 5, 0, 0, 0, 128, 128, alignment)
    return image


def manifest(package, target):
    return parse_badging(
        f"package: name='{package}' versionCode='63' versionName='1.6.0-rc.5'\n"
        f"sdkVersion:'21'\ntargetSdkVersion:'{target}'\n"
        "uses-permission: name='com.example.FICTIONAL'\n"
    )


class AndroidEvidenceTests(unittest.TestCase):
    def fake_archive(self, folder, align, compress):
        path = Path(folder) / "fixture.zip"
        with zipfile.ZipFile(path, "w", compress) as out:
            out.writestr("lib/arm64-v8a/libfictional.so", synthetic_elf(align))
        return path

    def test_flags_known_test_baseline_and_small_elf(self):
        with tempfile.TemporaryDirectory() as d:
            r = report(manifest("az.demo.trafficpolice.test", 34), self.fake_archive(d, 4096, zipfile.ZIP_STORED), PUBLIC_TEST_CERT)
        self.assertEqual("NOT_PLAY_READY", r["assessment"])
        self.assertIn("PUBLIC_TEST_PACKAGE_OR_SIGNER_NOT_FOR_PLAY", r["open"])
        self.assertIn("TARGET_SDK_BELOW_36", r["open"])
        self.assertIn("NATIVE_16KB_FIX_REQUIRED:lib/arm64-v8a/libfictional.so", r["open"])

    def test_one_technically_new_apk_still_not_bundle_or_store_approval(self):
        with tempfile.TemporaryDirectory() as d:
            r = report(manifest("az.demo.trafficpolice", 36), self.fake_archive(d, 16384, zipfile.ZIP_DEFLATED), "b" * 64)
        self.assertEqual("NOT_PLAY_READY", r["assessment"])
        self.assertNotIn("TARGET_SDK_BELOW_36", r["open"])
        self.assertNotIn("NATIVE_16KB_FIX_REQUIRED:lib/arm64-v8a/libfictional.so", r["open"])
        self.assertIn("STORE_AAB_AND_SPLIT_APK_NOT_VERIFIED", r["open"])
        self.assertEqual(["com.example.FICTIONAL"], r["manifest"]["permissions"])

    def test_checked_alignment_offsets_and_manifest_extraction(self):
        with tempfile.TemporaryDirectory() as d:
            src, out = Path(d) / "mock.zip", Path(d) / "aligned.zip"
            with zipfile.ZipFile(src, "w", zipfile.ZIP_DEFLATED) as archive:
                archive.writestr("lib/arm64-v8a/libgodot_android.so", synthetic_elf(16384))
                archive.writestr("lib/arm64-v8a/libc++_shared.so", synthetic_elf(16384))
            align(src, out)
            fields = manifest("az.demo.trafficpolice.test", 36)
            fields["min_sdk"] = 24
            evidence = report(fields, out, PUBLIC_TEST_CERT)
            require_static_16k(evidence, "A: android:extractNativeLibs=(type 0x12)0xffffffff")
            self.assertEqual("ELF_AND_ACTUAL_ZIP_OFFSETS_PASS", evidence["android_16k_static"])
            self.assertTrue(all(row["zip_offset_16k"] for row in evidence["libraries"].values()))
            with self.assertRaisesRegex(ValueError, "extractNativeLibs=false"):
                require_static_16k(evidence, "A: android:extractNativeLibs=(type 0x12)0x0")

    def test_incomplete_badging_rejected(self):
        with self.assertRaises(ValueError):
            parse_badging("targetSdkVersion:'36'")


if __name__ == "__main__":
    unittest.main()
