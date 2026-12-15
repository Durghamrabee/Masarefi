import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'finance.dart';
import 'planning.dart';

class Store {
  final Database db;
  Store(this.db);
  static Future<Store> open() async {
    final db = await openDatabase(p.join(await getDatabasesPath(), 'masarefi.db'),
      version: 2,
      onUpgrade: (db, old, _) async { if(old<2) await createPlanning(db); },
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
        await createPlanning(db);
      });
    return Store(db);
  }
  static Future<void> createPlanning(DatabaseExecutor db) async {
    await db.execute("""CREATE TABLE commitments(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      kind TEXT NOT NULL CHECK(kind IN ('payable','receivable','fee','subscription')),
      name TEXT NOT NULL, amount INTEGER NOT NULL CHECK(amount BETWEEN 1 AND 1000000000000),
      due TEXT, repeat TEXT NOT NULL CHECK(repeat IN ('none','monthly','yearly')),
      archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1)),
      CHECK((kind='subscription' AND due IS NOT NULL AND repeat<>'none')
        OR (kind<>'subscription' AND repeat='none'))
    )""");
    await db.execute("""CREATE TABLE payments(
      entry INTEGER PRIMARY KEY REFERENCES entries(id),
      commitment INTEGER NOT NULL REFERENCES commitments(id), period TEXT NOT NULL
    )""");
    await db.execute('CREATE INDEX payments_commitment ON payments(commitment,period)');
    await db.execute('CREATE TABLE settings(key TEXT PRIMARY KEY,value TEXT NOT NULL)');
  }
  Future<List<Commitment>> commitments([DatabaseExecutor? executor]) async =>
    (await (executor??db).query('commitments',orderBy:'id DESC')).map(Commitment.fromMap).toList();
  Future<List<Payment>> payments([DatabaseExecutor? executor]) async =>
    (await (executor??db).rawQuery('SELECT p.*, e.amount, e.deleted FROM payments p JOIN entries e ON e.id=p.entry'))
      .map(Payment.fromMap).toList();
  Future<Map<String,String>> settings() async =>
    {for(final r in await db.query('settings')) r['key'] as String:r['value'] as String};
  Future<void> setSetting(String key,String value) async {
    await db.insert('settings',{'key':key,'value':value},conflictAlgorithm:ConflictAlgorithm.replace);
  }
  Future<void> addCommitment(Commitment c) async {await db.insert('commitments',c.toMap());}
  Future<void> archiveCommitment(int id,bool archived) async {
    await db.update('commitments',{'archived':archived?1:0},where:'id=?',whereArgs:[id]);
  }
  Future<void> pay(int id,String expectedPeriod,int amount,int wallet,String day) async {
    await db.transaction((tx) async {
      final rows=await tx.query('commitments',where:'id=? AND archived=0',whereArgs:[id]);
      if(rows.length!=1) throw StateError('Unavailable commitment');
      final c=Commitment.fromMap(rows.single);
      final ps=await payments(tx);
      final period=nextPeriod(c,ps);
      if(period==null || period!=expectedPeriod || amount<=0 || amount>remaining(c,ps,period)
          || day.compareTo(baghdadToday())>0) throw StateError('Invalid payment');
      final e=Entry(kind:c.outgoing?EntryKind.expense:EntryKind.income,amount:amount,wallet:wallet,
        description:'${commitmentLabel(c.kind)}: ${c.name}',day:day);
      final entry=await tx.insert('entries',e.toMap());
      await tx.insert('payments',{'entry':entry,'commitment':id,'period':period});
    });
  }
  Future<void> reversePayment(int entry) async {
    await db.transaction((tx) async {
      final rows=await tx.query('payments',where:'entry=?',whereArgs:[entry]);
      if(rows.length!=1) throw StateError('Not a payment');
      final count=await tx.update('entries',{'deleted':1},where:'id=? AND deleted=0',whereArgs:[entry]);
      if(count!=1) throw StateError('Already reversed');
    });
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
      if((await db.query('payments',where:'entry=?',whereArgs:[e.id])).isNotEmpty){
        throw StateError('Linked payment must be reversed from commitments');
      }
      final values = e.toMap()..remove('id')..remove('deleted');
      final count = await db.update('entries', values,
        where: 'id = ? AND deleted = 0', whereArgs: [e.id]);
      if (count != 1) throw StateError('Entry unavailable');
    }
  }
  Future<void> setDeleted(int id, bool deleted) async {
    if((await db.query('payments',where:'entry=?',whereArgs:[id])).isNotEmpty){
      throw StateError('Linked payment must be reversed from commitments');
    }
    await db.update('entries', {'deleted': deleted ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }
}
