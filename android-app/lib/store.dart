import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'dart:io';
import 'platform.dart';
import 'dart:convert';
import 'finance.dart';
import 'planning.dart';
import 'extras.dart';
import 'foreign.dart';

class Store {
  final Database db;
  Store(this.db);
  static Future<Store> open() async {
    final directory=await getDatabasesPath();
    final legacy=p.join(directory,'masarefi.db');
    final target=p.join(directory,'masarefi-encrypted.db');
    final staging=p.join(directory,'masarefi-encrypted.migrating');
    final exists=await File(target).exists();
    final key=await NativeTools.databaseKey(create:!exists);
    if(exists){
      final secure=await openAt(target,key);
      if(await File(legacy).exists()){
        // A previous migration may have been interrupted after publishing the encrypted copy.
        // Never silently discard an unmatched plaintext ledger.
        final old=await openAt(legacy,null);
        final same=await old.exportBackup()==await secure.exportBackup();
        await old.db.close();
        if(!same){await secure.db.close();throw StateError('Legacy ledger differs');}
        await deleteDatabase(legacy);
      }
      return secure;
    }
    if(!await File(legacy).exists())return openAt(target,key);
    final old=await openAt(legacy,null);
    late String snapshot;
    try{snapshot=await old.exportBackup();}finally{await old.db.close();}
    await deleteDatabase(staging);
    final converted=await openAt(staging,key);
    try{
      await converted.restoreBackup(snapshot);
      if(await converted.exportBackup()!=snapshot)throw StateError('Migration verification failed');
      final check=await converted.db.rawQuery('PRAGMA integrity_check');
      if(check.length!=1 || check.first.values.first!='ok')throw StateError('Integrity check failed');
    }finally{await converted.db.close();}
    await File(staging).rename(target);
    final verified=await openAt(target,key);
    try{
      if(await verified.exportBackup()!=snapshot)throw StateError('Migration verification failed');
      await deleteDatabase(legacy);
      return verified;
    }catch(_){await verified.db.close();rethrow;}
  }
  static Future<Store> openAt(String path,String? password)async{
    final db = await openDatabase(path,password:password,
      version: 3,
      onUpgrade: (db, old, _) async { if(old<2) await createPlanning(db); if(old<3)await createExtras(db); },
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
        await createExtras(db);
      });
    return Store(db);
  }
  static Future<void> createExtras(DatabaseExecutor db)async{
    await db.execute("ALTER TABLE entries ADD COLUMN category TEXT NOT NULL DEFAULT ''");
    await db.execute("ALTER TABLE entries ADD COLUMN purpose TEXT NOT NULL DEFAULT 'normal' CHECK(purpose IN ('normal','opening','adjustment'))");
    await db.execute("ALTER TABLE entries ADD COLUMN fee INTEGER NOT NULL DEFAULT 0 CHECK(fee BETWEEN 0 AND 1000000000000)");
    await db.execute("CREATE UNIQUE INDEX opening_wallet ON entries(wallet) WHERE purpose='opening' AND deleted=0");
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
  Future<void> removeSetting(String key)async {await db.delete('settings',where:'key=?',whereArgs:[key]);}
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
    await db.transaction((tx) async {
      if(e.id!=null && (await tx.query('payments',where:'entry=?',whereArgs:[e.id])).isNotEmpty){
        throw StateError('Linked payment must be reversed from commitments');
      }
      if(e.day.compareTo(baghdadToday())>0)throw StateError('Future transaction');
      if(e.kind==EntryKind.transfer){
        final rows=(await tx.query('entries',where:'deleted=0')).map(Entry.fromMap).where((x)=>x.id!=e.id && x.day.compareTo(e.day)<=0);
        final balance=balances(rows,[e.wallet])[e.wallet]??0;
        if(balance<e.amount+e.fee)throw StateError('Insufficient source balance');
      }
      if(e.id==null){
        await tx.insert('entries',e.toMap());
      } else {
        final values=e.toMap()..remove('id')..remove('deleted');
        final count=await tx.update('entries',values,where:'id=? AND deleted=0',whereArgs:[e.id]);
        if(count!=1)throw StateError('Entry unavailable');
      }
    });
  }
  static const backupTables=['wallets','entries','commitments','payments','settings'];
  Future<String> exportBackup() async => db.transaction((tx) async {
    final data=<String,Object?>{'format':'masarefi-backup','version':3};
    for(final name in backupTables){data[name]=await tx.query(name);}
    return jsonEncode(data);
  });
  Future<void> restoreBackup(String raw,{bool requireEmpty=false}) async {
    final value=jsonDecode(raw);
    if(value is! Map<String,dynamic> || value['format']!='masarefi-backup' || ![2,3].contains(value['version'])) {
      throw const FormatException('Unsupported backup');
    }
    final data=<String,List<Map<String,Object?>>>{};
    for(final name in backupTables){
      final rows=value[name];
      if(rows is! List || rows.length>200000)throw const FormatException('Invalid rows');
      data[name]=rows.map((r)=>Map<String,Object?>.from(r as Map)).toList();
    }
    if(data['wallets']!.isEmpty)throw const FormatException('Missing wallets');
    for(final e in data['entries']!){Entry.fromMap(e);}
    for(final c in data['commitments']!){Commitment.fromMap(c);}
    await db.transaction((tx) async {
      if(requireEmpty){
        if((await tx.query('entries',limit:1)).isNotEmpty||(await tx.query('commitments',limit:1)).isNotEmpty||(await tx.query('settings',limit:1)).isNotEmpty)throw StateError('Import only into empty ledger');
      }
      for(final name in backupTables.reversed){await tx.delete(name);}
      for(final name in backupTables){
        for(final row in data[name]!){await tx.insert(name,row);}
      }
      final cs=await commitments(tx),ps=await payments(tx);
      final es={for(final row in await tx.query('entries'))row['id'] as int:Entry.fromMap(row)};
      final byId={for(final c in cs)c.id:c};
      for(final p in ps){
        final c=byId[p.commitment]!,e=es[p.entry]!;
        if(e.kind!=(c.outgoing?EntryKind.expense:EntryKind.income))throw const FormatException('Invalid payment direction');
        if(c.repeat==Repeat.none && p.period!=periodAt(c,0))throw const FormatException('Invalid payment period');
        if(c.repeat!=Repeat.none){
          if(!validDay(p.period))throw const FormatException('Invalid payment date');
          final d=DateTime.parse(p.period),a=DateTime.parse(c.due!);
          final months=(d.year-a.year)*12+d.month-a.month;
          final step=c.repeat==Repeat.yearly?12:1;
          if(months<0 || months%step!=0 || periodAt(c,months~/step)!=p.period)throw const FormatException('Invalid recurrence');
        }
        if(remaining(c,ps,p.period)<0)throw const FormatException('Overpayment');
      }
      final settingsRows=await tx.query('settings');
      final settingsMap={for(final row in settingsRows)row['key'] as String:row['value'] as String};
      ForeignBook.decode(settingsMap['fxBook']);
      final extra=ExtraState.decode(settingsMap['extras']);
      final ids=(await tx.query('wallets')).map((r)=>r['id']).toSet();
      if(extra.templates.any((t)=>!ids.contains(t.wallet)))throw const FormatException('Missing template wallet');
      for(final item in settingsMap.entries.where((x)=>x.key.startsWith('receipt:'))){
        final id=int.tryParse(item.key.substring(8));
        if(!es.containsKey(id)||base64Decode(item.value).length>2000000)throw const FormatException('Invalid receipt');
      }
      for(final s in settingsRows){
        if(['reserve','goal'].contains(s['key'])){
          final v=int.tryParse(s['value'] as String);
          if(v==null||v<0||v>1000000000000)throw const FormatException('Invalid reserve');
        }
      }
    });
  }
  Future<void> saveForeign(ForeignBook book,String? expected)async{
    await db.transaction((tx)async{
      final old=await tx.query('settings',where:'key=?',whereArgs:['fxBook']);
      if((old.isEmpty?null:old.single['value'])!=expected)throw StateError('Currency ledger changed');
      await tx.insert('settings',{'key':'fxBook','value':book.encode()},conflictAlgorithm:ConflictAlgorithm.replace);
    });
  }
  Future<void> saveExtras(ExtraState state,String? expected)async{
    await db.transaction((tx)async{
      final old=await tx.query('settings',where:'key=?',whereArgs:['extras']);
      if((old.isEmpty?null:old.single['value'])!=expected)throw StateError('Settings changed');
      await tx.insert('settings',{'key':'extras','value':state.encode()},conflictAlgorithm:ConflictAlgorithm.replace);
    });
  }
  Future<void> setDeleted(int id, bool deleted) async {
    if((await db.query('payments',where:'entry=?',whereArgs:[id])).isNotEmpty){
      throw StateError('Linked payment must be reversed from commitments');
    }
    await db.update('entries', {'deleted': deleted ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }
}
