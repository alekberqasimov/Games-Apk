"""Host SQLite migration contracts, not Room/SQLCipher/device acceptance."""
import argparse
import json
import re
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCHEMA = ROOT / 'android/app/schemas/com.finpocket.budget.storage.StorageDatabase/4.json'
MIGRATION = ROOT / 'android/app/src/main/java/com/finpocket/budget/storage/ScheduleMigration.kt'


def load_ddl(path):
    if path.suffix == '.sql':
        return path.read_text().splitlines()
    data = json.loads(path.read_text())['database']
    assert data['version'] == 4
    ddl = []
    for entity in data['entities']:
        items = [entity['createSql']] + [i['createSql'] for i in entity.get('indices', [])]
        ddl.extend(s.replace('${TABLE_NAME}', entity['tableName']) for s in items)
    return ddl + data['setupQueries']


def snapshot(db, tables):
    return {t: db.execute(f'SELECT * FROM "{t}" ORDER BY rowid').fetchall() for t in tables}


def rejects(db, sql, args=()):
    try:
        db.execute(sql, args)
    except sqlite3.IntegrityError:
        return
    raise AssertionError(f'Constraint did not reject: {sql}')


def run(schema, migration):
    db = sqlite3.connect(':memory:')
    db.execute('PRAGMA foreign_keys=ON')
    for sql in load_ddl(schema):
        db.execute(sql)
    db.executescript("""
        INSERT INTO accounts VALUES('cash','AZN',100000,'Cash');
        INSERT INTO accounts VALUES('reserve','AZN',0,'Reserve');
        INSERT INTO accounts VALUES('spare','AZN',0,'Spare');
        INSERT INTO categories VALUES('other','EXPENSE',NULL,0,'Other');
        INSERT INTO categories VALUES('unused','EXPENSE',NULL,0,'Unused');
        INSERT INTO entries VALUES('old','EXPENSE','cash',1500,'AZN',20801,'other',NULL);
        INSERT INTO entries VALUES('m1','TRANSFER','cash',30000,'AZN',20801,NULL,'reserve');
        INSERT INTO entry_audit(entryId,action,atMillis,afterJson) VALUES('old','CREATE',1,'{}');
        INSERT INTO field_definitions VALUES('f','other','Note','SELECT',1,0);
        INSERT INTO field_options VALUES('f',0,'Example');
        INSERT INTO field_values VALUES('old','f','Example');
        INSERT INTO budgets VALUES('MONTH',20788,'AZN','other','other',20000,0);
        INSERT INTO saving_goals VALUES('g','Laptop','AZN',300000,0,20801,20891,'MONTHLY',1,'NORMAL','ACTIVE');
        INSERT INTO goal_movements VALUES('m1','g','AZN',1,20801,'DEPOSIT',30000);
        INSERT INTO goal_wallet_links VALUES('g','reserve');
        INSERT INTO goal_transfer_links VALUES('m1','m1');
    """)
    old_tables = [r[0] for r in db.execute("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' AND name!='room_master_table' ORDER BY name")]
    assert len(old_tables) == 12
    before = snapshot(db, old_tables)
    old_ddl = db.execute("SELECT type,name,sql FROM sqlite_master ORDER BY name").fetchall()
    commands = re.findall(r'db\.execSQL\("([^"\n]+)"\)', migration.read_text())
    assert len(commands) == 6
    with db:
        for sql in commands:
            db.execute(sql)
    assert snapshot(db, old_tables) == before
    assert all(row in db.execute("SELECT type,name,sql FROM sqlite_master").fetchall() for row in old_ddl)
    print('PASS 1: all 12 original tables and schema preserved')
    assert snapshot(db, ['scheduled_payments', 'scheduled_resolutions']) == {'scheduled_payments': [], 'scheduled_resolutions': []}
    print('PASS 2: no historical payments or decisions invented')
    schedule = "INSERT INTO scheduled_payments VALUES(?, 'Example','EXPENSE',?,?,1500,'AZN',20801,'10:00','UTC','DAILY',1,NULL,1)"
    db.execute(schedule, ('rent', 'cash', 'other'))
    db.execute(schedule, ('second', 'spare', 'unused'))
    resolve = 'INSERT INTO scheduled_resolutions VALUES(?,?,?,?,1)'
    db.execute(resolve, ('rent', 20801, 'MATCHED', 'old'))
    rejects(db, resolve, ('rent', 20801, 'SKIPPED', None))
    print('PASS 3: one decision per schedule and date')
    rejects(db, resolve, ('second', 20801, 'MATCHED', 'old'))
    print('PASS 4: one journal entry cannot settle multiple occurrences')
    db.execute(resolve, ('rent', 20802, 'SKIPPED', None))
    db.execute(resolve, ('second', 20802, 'SKIPPED', None))
    assert db.execute("SELECT COUNT(*) FROM scheduled_resolutions WHERE entryId IS NULL").fetchone()[0] == 2
    print('PASS 5: separate skipped occurrences can have NULL entry IDs')
    for sql, args in [
        (schedule, ('bad-account', 'missing', 'other')),
        (schedule, ('bad-category', 'cash', 'missing')),
        (resolve, ('missing', 20801, 'SKIPPED', None)),
        (resolve, ('rent', 20803, 'MATCHED', 'missing')),
        ("DELETE FROM accounts WHERE id='spare'", ()),
        ("DELETE FROM categories WHERE id='unused'", ()),
        ("DELETE FROM entries WHERE id='old'", ()),
        ("DELETE FROM scheduled_payments WHERE id='rent'", ())
    ]:
        rejects(db, sql, args)
    assert not db.execute('PRAGMA foreign_key_check').fetchall()
    print('PASS 6: foreign key references and deletion guards')
    db.commit()
    all_tables = old_tables + ['scheduled_payments', 'scheduled_resolutions']
    before_failure = snapshot(db, all_tables)
    try:
        with db:
            db.execute("INSERT INTO entries VALUES('new','EXPENSE','cash',1500,'AZN',20801,'other',NULL)")
            db.execute("INSERT INTO entry_audit(entryId,action,atMillis,afterJson) VALUES('new','CREATE',1,'{}')")
            db.execute(resolve, ('rent', 20801, 'POSTED', 'new'))
    except sqlite3.IntegrityError:
        pass
    else:
        raise AssertionError('Expected conflicting occurrence to fail')
    assert snapshot(db, all_tables) == before_failure
    print('PASS 7: conflict rolls back journal and audit within a host transaction')
    with db:
        for sql in commands:
            db.execute(sql)
    assert snapshot(db, all_tables) == before_failure
    assert not db.execute('PRAGMA foreign_key_check').fetchall()
    assert db.execute('PRAGMA integrity_check').fetchone()[0] == 'ok'
    print('PASS 8: repeated additive DDL preserves data and integrity')
    db.close()
    print(f'8/8 host SQLite contracts PASS ({sqlite3.sqlite_version}); Android/SQLCipher NOT RUN')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--schema', type=Path, default=SCHEMA)
    parser.add_argument('--migration', type=Path, default=MIGRATION)
    args = parser.parse_args()
    run(args.schema, args.migration)
