"""Host SQLite tests for the exact v2 baseline and Kotlin migration SQL; not SQLCipher tests."""
import hashlib
import json
import re
import sqlite3
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
SCHEMA = HERE / '2.json'
MIGRATION = HERE / 'PlannerMigration.kt'
if not MIGRATION.exists():
    MIGRATION = HERE.parents[1] / 'android/app/src/main/java/com/finpocket/budget/storage/PlannerMigration.kt'


class PlannerSchemaTest(unittest.TestCase):
    def setUp(self):
        raw = SCHEMA.read_bytes()
        self.assertEqual(hashlib.sha256(raw).hexdigest(), 'f865f7da7292e7bcbe95d95540434aed36f92950b686b79dd916a268d944b2b3')
        self.db = sqlite3.connect(':memory:')
        self.addCleanup(self.db.close)
        self.db.execute('PRAGMA foreign_keys=ON')
        schema = json.loads(raw)['database']
        for entity in schema['entities']:
            self.db.execute(entity['createSql'].replace('${TABLE_NAME}', entity['tableName']))
            for index in entity.get('indices', []):
                self.db.execute(index['createSql'].replace('${TABLE_NAME}', entity['tableName']))
        for sql in schema['setupQueries']:
            self.db.execute(sql)
        self.db.execute("INSERT INTO accounts(id,currency,openingMinor) VALUES('cash','AZN',0)")
        self.db.execute("INSERT INTO categories(id,kind,archived) VALUES('food','EXPENSE',0)")
        self.db.execute("INSERT INTO entries(id,kind,accountId,minor,currency,epochDay,categoryId) VALUES('e','EXPENSE','cash',500,'AZN',20000,'food')")
        self.db.execute("INSERT INTO field_definitions VALUES('f','food','Reference','TEXT',1,0)")
        self.db.execute("INSERT INTO field_values VALUES('e','f','Synthetic')")
        self.db.execute("INSERT INTO entry_audit(entryId,action,atMillis,afterJson) VALUES('e','CREATE',1,'{}')")
        self.db.commit()
        self.old = {t: self.db.execute('SELECT * FROM ' + t).fetchall() for t in ('accounts','categories','entries','field_definitions','field_values','entry_audit')}
        statements = re.findall(r'db\.execSQL\("([^"\n]+)"\)', MIGRATION.read_text())
        self.assertEqual(len(statements), 7)
        with self.db:
            for sql in statements:
                self.db.execute(sql)

    def budget(self, scope='', category=None, currency='AZN', day=20000):
        self.db.execute('INSERT INTO budgets VALUES(?,?,?,?,?,?,?)', ('MONTH',day,currency,scope,category,100000,0))

    def goal(self):
        self.db.execute("INSERT INTO saving_goals VALUES('g','Synthetic','AZN',300000,120000,20000,20100,'MONTHLY',1,'NORMAL','ACTIVE')")

    def movement(self, id='m', goal='g', currency='AZN', seq=1):
        self.db.execute('INSERT INTO goal_movements VALUES(?,?,?,?,?,?,?)', (id,goal,currency,seq,20000,'DEPOSIT',30000))

    def test_existing_tables_unchanged(self):
        for table, old in self.old.items():
            self.assertEqual(self.db.execute('SELECT * FROM ' + table).fetchall(), old)
        self.assertEqual(self.db.execute('PRAGMA foreign_key_check').fetchall(), [])

    def test_global_scope_uniqueness_and_distinct_currency(self):
        self.budget()
        with self.assertRaises(sqlite3.IntegrityError):
            self.budget()
        self.budget(currency='USD')
        self.budget(day=20031)
        self.budget(scope='food',category='food')
        self.assertEqual(self.db.execute('SELECT COUNT(*) FROM budgets').fetchone()[0],4)

    def test_budget_category_restricts_delete(self):
        self.db.execute("INSERT INTO categories(id,kind,archived) VALUES('unused','EXPENSE',0)")
        self.budget(scope='unused',category='unused')
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM categories WHERE id='unused'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.budget(scope='missing',category='missing')

    def test_goal_movement_currency_and_reference(self):
        self.goal()
        with self.assertRaises(sqlite3.IntegrityError):
            self.movement(currency='USD')
        with self.assertRaises(sqlite3.IntegrityError):
            self.movement(goal='missing')
        self.movement()
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM saving_goals WHERE id='g'")

    def test_duplicate_sequence_and_atomic_rollback(self):
        self.goal()
        self.movement()
        self.db.commit()
        with self.assertRaises(sqlite3.IntegrityError):
            with self.db:
                self.budget()
                self.movement(id='duplicate')
        self.assertEqual(self.db.execute('SELECT COUNT(*) FROM budgets').fetchone()[0],0)
        self.assertEqual(self.db.execute('SELECT COUNT(*) FROM goal_movements').fetchone()[0],1)


if __name__ == '__main__':
    unittest.main()
