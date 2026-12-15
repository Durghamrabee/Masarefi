import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'finance.dart';

class Store {
  final Database db;
  Store(this.db);
  static Future<Store> open() async {
    final db = await openDatabase(p.join(await getDatabasesPath(), 'masarefi.db'),
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await db.execute('CREATE TABLE wallets(id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE)');
        await db.execute("""
          CREATE TABLE entries(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            kind TEXT NOT NULL CHECK(kind IN ('income','expense','transfer')),
            amount INTEGER NOT NULL CHECK(amount BETWEEN 1 AND 1000000000000),
            wallet INTEGER NOT NULL REFERENCES wallets(id),
            destination INTEGER REFERENCES wallets(id),
            description TEXT NOT NULL, day TEXT NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0 CHECK(deleted IN (0,1)),
            CHECK((kind='transfer' AND destination IS NOT NULL AND wallet<>destination)
              OR (kind<>'transfer' AND destination IS NULL))
          )
        """);
        await db.execute('CREATE INDEX entries_day ON entries(day, id)');
        await db.insert('wallets', {'name': 'كاش'});
      });
    return Store(db);
  }
  Future<Map<int, String>> wallets() async =>
      {for (final r in await db.query('wallets', orderBy: 'id')) r['id'] as int: r['name'] as String};
  Future<List<Entry>> entries() async =>
      (await db.query('entries', orderBy: 'day DESC, id DESC')).map(Entry.fromMap).toList();
  Future<void> addWallet(String name) async {
    if (name.trim().isEmpty || name.trim().length > 60) throw ArgumentError('Invalid wallet');
    await db.insert('wallets', {'name': name.trim()});
  }
  Future<void> save(Entry e) async {
    if (e.id == null) {
      await db.insert('entries', e.toMap());
    } else {
      final values = e.toMap()..remove('id')..remove('deleted');
      final count = await db.update('entries', values,
        where: 'id = ? AND deleted = 0', whereArgs: [e.id]);
      if (count != 1) throw StateError('Entry unavailable');
    }
  }
  Future<void> setDeleted(int id, bool deleted) async {
    await db.update('entries', {'deleted': deleted ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }
}
