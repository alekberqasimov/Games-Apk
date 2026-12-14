"""Host SQLite contract checks for the exact Room v1 schema, not encryption tests."""
import hashlib
import json
import sqlite3
import unittest
from pathlib import Path

SCHEMA = Path(__file__).with_name('1.json')
EXPECTED_SHA256 = '49463f78e3c92528083903d9fedb5aa33658c2f44c93ea4ec9bdce812f637228'


class SchemaV1Test(unittest.TestCase):
    def setUp(self):
        data = SCHEMA.read_bytes()
        self.assertEqual(hashlib.sha256(data).hexdigest(), EXPECTED_SHA256)
        schema = json.loads(data)['database']
        self.db = sqlite3.connect(':memory:')
        self.addCleanup(self.db.close)
        self.db.execute('PRAGMA foreign_keys=ON')
        for entity in schema['entities']:
            self.db.execute(entity['createSql'].replace('${TABLE_NAME}', entity['tableName']))
            for index in entity.get('indices', []):
                self.db.execute(index['createSql'].replace('${TABLE_NAME}', entity['tableName']))
        for sql in schema['setupQueries']:
            self.db.execute(sql)
        self.db.execute("INSERT INTO accounts VALUES('cash','AZN',0)")
        self.db.execute("INSERT INTO categories VALUES('salary','INCOME',NULL,0)")
        self.db.execute("INSERT INTO entries VALUES('e','INCOME','cash',100,'AZN',20000,'salary',NULL)")
        self.db.commit()

    def test_room_identity(self):
        self.assertEqual(self.db.execute('SELECT identity_hash FROM room_master_table WHERE id=42').fetchone()[0], '3feff58077f41e21d1890e6892fe75c1')

    def test_referenced_account_and_category_restricted(self):
        for sql in ("DELETE FROM accounts WHERE id='cash'", "DELETE FROM categories WHERE id='salary'"):
            with self.assertRaises(sqlite3.IntegrityError):
                self.db.execute(sql)
        self.assertEqual(self.db.execute('SELECT COUNT(*) FROM entries').fetchone()[0], 1)

    def test_missing_reference_rejected(self):
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("INSERT INTO entries VALUES('bad','INCOME','missing',100,'AZN',20000,'salary',NULL)")

    def test_duplicate_category_rolls_back_account(self):
        with self.assertRaises(sqlite3.IntegrityError):
            with self.db:
                self.db.execute("INSERT INTO accounts VALUES('rollback','AZN',0)")
                self.db.execute("INSERT INTO categories VALUES('salary','INCOME',NULL,0)")
        self.assertEqual(self.db.execute("SELECT COUNT(*) FROM accounts WHERE id='rollback'").fetchone()[0], 0)
        self.assertEqual(self.db.execute("SELECT minor FROM entries WHERE id='e'").fetchone()[0], 100)

    def test_audit_survives_entry_deletion(self):
        with self.db:
            self.db.execute("INSERT INTO entry_audit(entryId,action,atMillis,beforeJson) VALUES('e','DELETE',1,'{}')")
            self.db.execute("DELETE FROM entries WHERE id='e'")
        self.assertEqual(self.db.execute('SELECT entryId,action FROM entry_audit').fetchone(), ('e','DELETE'))
        self.assertEqual(self.db.execute('PRAGMA foreign_key_check').fetchall(), [])


if __name__ == '__main__':
    unittest.main()
