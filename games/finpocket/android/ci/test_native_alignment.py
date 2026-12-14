import struct
import unittest
from verify_native_alignment import inspect_elf


def fixture(align=16384, machine=183, fileoff=0, vaddr=0):
    data = bytearray(120)
    data[:6] = b"\x7fELF\x02\x01"
    struct.pack_into("<H", data, 18, machine)
    struct.pack_into("<Q", data, 32, 64)
    struct.pack_into("<HH", data, 54, 56, 1)
    struct.pack_into("<IIQQQQQQ", data, 64, 1, 5, fileoff, vaddr, 0, 0, 0, align)
    return bytes(data)


class NativeAlignmentTest(unittest.TestCase):
    def test_valid(self):
        self.assertEqual([16384], inspect_elf(fixture(), 183))

    def test_four_kib_rejected(self):
        with self.assertRaises(ValueError):
            inspect_elf(fixture(4096), 183)

    def test_wrong_machine_rejected(self):
        with self.assertRaises(ValueError):
            inspect_elf(fixture(machine=62), 183)

    def test_incongruent_offset_rejected(self):
        with self.assertRaises(ValueError):
            inspect_elf(fixture(fileoff=1), 183)

    def test_truncated_header_rejected(self):
        with self.assertRaises(ValueError):
            inspect_elf(fixture()[:90], 183)


if __name__ == "__main__":
    unittest.main()
