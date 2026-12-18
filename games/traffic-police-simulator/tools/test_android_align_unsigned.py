"""Use invented ZIP entries only. No APK is built in this test."""
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile

from android_align_unsigned import align, header_offset, verify_layout

GODOT = "lib/arm64-v8a/libgodot_android.so"
LIBC = "lib/arm64-v8a/libc++_shared.so"


class TestAlign(unittest.TestCase):
    def test_same_contents_compression_and_absolute_offsets(self):
        with TemporaryDirectory() as tmp:
            src, dst = Path(tmp) / "raw.zip", Path(tmp) / "aligned.zip"
            with ZipFile(src, "w") as arc:
                arc.writestr("AndroidManifest.xml", b"fake text", ZIP_DEFLATED)
                arc.writestr(GODOT, b"one" * 5000, ZIP_DEFLATED)
                arc.writestr("assets/ə.bin", b"hold", ZIP_STORED)
                arc.writestr(LIBC, b"two" * 7000, ZIP_STORED)
            self.assertEqual([GODOT, LIBC], align(src, dst))
            self.assertEqual([GODOT, LIBC], verify_layout(dst))
            with ZipFile(src) as a, ZipFile(dst) as z, dst.open("rb") as raw:
                self.assertEqual(a.namelist(), z.namelist())
                for entry in a.infolist():
                    self.assertEqual(a.read(entry), z.read(entry.filename))
                    self.assertEqual(entry.compress_type, z.getinfo(entry.filename).compress_type)
                for name in (GODOT, LIBC):
                    self.assertEqual(0, header_offset(raw, z.getinfo(name)) % 16384)

    def test_does_not_rewrite_signed_or_overwrite(self):
        with TemporaryDirectory() as tmp:
            src, dst = Path(tmp) / "raw.zip", Path(tmp) / "aligned.zip"
            with ZipFile(src, "w") as arc:
                arc.writestr("META-INF/OLD.RSA", b"invented")
            with self.assertRaisesRegex(ValueError, "Expected an unsigned APK"):
                align(src, dst)
            with self.assertRaisesRegex(ValueError, "distinct"):
                align(src, src)


if __name__ == "__main__":
    unittest.main()
