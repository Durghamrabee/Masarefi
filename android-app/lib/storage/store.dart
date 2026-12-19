import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';

import 'package:masarefi/domain/extras.dart';
import 'package:masarefi/domain/finance.dart';
import 'package:masarefi/domain/foreign.dart';
import 'package:masarefi/domain/planning.dart';
import 'package:masarefi/domain/review.dart';
import 'package:masarefi/domain/safety.dart';
import 'package:masarefi/platform/native_tools.dart';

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
      version: 4,
      onUpgrade: (db, old, _) async { if(old<2) await createPlanning(db); if(old<3)await createExtras(db); if(old<4)await createSafety(db); },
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
        await createSafety(db);
      });
    return Store(db);
  }
  static Future<void> createSafety(DatabaseExecutor db)async{
    await db.execute('ALTER TABLE wallets ADD COLUMN archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1))');
    await db.execute("""CREATE TABLE audit(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      at TEXT NOT NULL, entity TEXT NOT NULL, row_key TEXT NOT NULL,
      action TEXT NOT NULL, before_data TEXT, after_data TEXT
    )""");
    await auditTriggers(db,true);
  }
  static const auditColumns={
    'wallets':['id','name','archived'],
    'entries':['id','kind','amount','wallet','destination','description','day','deleted','category','purpose','fee'],
    'commitments':['id','kind','name','amount','due','repeat','archived'],
    'payments':['entry','commitment','period'],
    'settings':['key'],
  };
  static Future<void> auditTriggers(DatabaseExecutor db,bool enable)async{
    for(final table in auditColumns.keys){
      final key=table=='settings'?'key':table=='payments'?'entry':'id';
      for(final event in ['INSERT','UPDATE','DELETE']){
        final trigger='audit_${table}_${event.toLowerCase()}';
        if(!enable){await db.execute('DROP TRIGGER IF EXISTS $trigger');continue;}
        String data(String prefix)=>'json_object('+auditColumns[table]!.map((col)=>"'$col',$prefix.$col").join(',')+')';
        final before=event=='INSERT'?'NULL':data('OLD');
        final after=event=='DELETE'?'NULL':data('NEW');
        final row=event=='DELETE'?'OLD':'NEW';
        // Settings may hold images or large records; only their key is logged.
        await db.execute("""CREATE TRIGGER $trigger AFTER $event ON $table
          BEGIN INSERT INTO audit(at,entity,row_key,action,before_data,after_data)
          VALUES(strftime('%Y-%m-%d %H:%M:%f','now'), '$table', CAST($row.$key AS TEXT),'$event',$before,$after); END""");
      }
    }
  }
  Future<List<Map<String,Object?>>> audit([int limit=200])=>db.query('audit',orderBy:'id DESC',limit:limit);
  Future<Set<int>> archivedWallets()async=>(await db.query('wallets',where:'archived=1')).map((r)=>r['id'] as int).toSet();
  Future<void> renameWallet(int id,String name)async{
    if(name.trim().isEmpty||name.trim().length>60)throw ArgumentError('Invalid wallet');
    if(await db.update('wallets',{'name':name.trim()},where:'id=?',whereArgs:[id])!=1)throw StateError('Missing wallet');
  }
  Future<void> archiveWallet(int id,bool archive)async{
    await db.transaction((tx)async{
      if(archive){
        final es=(await tx.query('entries')).map(Entry.fromMap);
        if(balances(es,[id])[id]!=0)throw StateError('Wallet has balance');
        if((await tx.query('wallets',where:'archived=0')).length<=1)throw StateError('Last wallet');
      }
      if(await tx.update('wallets',{'archived':archive?1:0},where:'id=?',whereArgs:[id])!=1)throw StateError('Missing wallet');
    });
  }
  Future<void> requireActiveWallet(DatabaseExecutor tx,int id)async{
    if((await tx.query('wallets',where:'id=? AND archived=0',whereArgs:[id])).isEmpty)throw StateError('Wallet archived or missing');
  }
  Future<void> editCommitment(int id,Commitment c)async{
    await db.transaction((tx)async{
      final rows=await tx.query('commitments',where:'id=? AND archived=0',whereArgs:[id]);
      if(rows.length!=1)throw StateError('Missing commitment');
      final old=Commitment.fromMap(rows.single);
      final ps=await payments(tx);
      if(!canChangeCommitment(old,c,ps))throw StateError('Existing payments would be invalid');
      final values=c.toMap()..remove('archived');
      await tx.update('commitments',values,where:'id=?',whereArgs:[id]);
      if(old.repeat==Repeat.none&&c.repeat==Repeat.none&&old.due!=c.due){
        await tx.update('payments',{'period':c.due??''},where:'commitment=?',whereArgs:[id]);
      }
    });
  }
  Future<List<String>> checkLedger()async{
    return db.transaction((tx)async{
      final errors=<String>[];
      final integrity=await tx.rawQuery('PRAGMA integrity_check');
      if(integrity.length!=1||integrity.first.values.first!='ok')errors.add('فشل فحص بنية قاعدة البيانات');
      if((await tx.rawQuery('PRAGMA foreign_key_check')).isNotEmpty)errors.add('روابط سجلات غير سليمة');
      final es=(await tx.query('entries')).map(Entry.fromMap).toList();
      final ws={for(final w in await tx.query('wallets'))w['id'] as int:w['name'] as String};
      final cs=await commitments(tx),ps=await payments(tx);
      for(final c in cs){
        final periods=ps.where((p)=>p.commitment==c.id&&!p.deleted).map((p)=>p.period).toSet();
        for(final period in periods){
          if(remaining(c,ps,period)<0)errors.add('دفعات زائدة: ${c.name}');
        }
      }
      final walletRows=await tx.query('wallets');
      final cash=balances(es,ws.keys);
      if(!walletRows.any((w)=>w['archived']==0))errors.add('لا توجد محفظة نشطة');
      for(final w in walletRows.where((w)=>w['archived']==1&&cash[w['id']]!=0)){
        errors.add('محفظة مؤرشفة برصيد غير صفري: ${w["name"]}');
      }
      return [...errors,...ledgerWarnings(es,ws)];
    });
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
  Future<void> reviewMonth(String month)async{
    if(month.compareTo(baghdadToday().substring(0,7))>=0)throw StateError('Only past months');
    await db.transaction((tx)async{
      final rows=(await tx.query('entries',where:'day LIKE ?',whereArgs:['$month-%'])).map(Entry.fromMap);
      final review=MonthReview.capture(rows,month);
      await tx.insert('settings',{'key':'monthReview:$month','value':review.encode()},conflictAlgorithm:ConflictAlgorithm.replace);
    });
  }
  Future<void> addCommitment(Commitment c) async {await db.insert('commitments',c.toMap());}
  Future<void> setCommitmentState(int id,String state) async {
    if(!['active','stopped','archived'].contains(state))throw ArgumentError('Invalid state');
    await db.transaction((tx)async{
      final rows=await tx.query('commitments',where:'id=?',whereArgs:[id]);
      if(rows.length!=1)throw StateError('Missing commitment');
      final c=Commitment.fromMap(rows.single);
      if(state=='stopped'&&c.kind!=CommitmentKind.subscription)throw StateError('Only subscriptions can be stopped');
      await tx.update('commitments',{'archived':state=='active'?0:1},where:'id=?',whereArgs:[id]);
      final key='stoppedCommitment:$id';
      if(state=='stopped'){
        await tx.insert('settings',{'key':key,'value':'on'},conflictAlgorithm:ConflictAlgorithm.replace);
      }else{
        await tx.delete('settings',where:'key=?',whereArgs:[key]);
      }
    });
  }
  Future<void> archiveCommitment(int id,bool archived)=>setCommitmentState(id,archived?'archived':'active');
  Future<void> deleteCommitment(int id)async{
    await db.transaction((tx)async{
      final rows=await tx.query('commitments',where:'id=?',whereArgs:[id]);
      if(rows.length!=1)throw StateError('Missing commitment');
      final c=Commitment.fromMap(rows.single);
      final ps=(await payments(tx)).where((p)=>p.commitment==id);
      for(final p in ps){
        // Preserve the original cash entry (including its deletion status).
        // Retain provenance separately so historical reporting does not change.
        await tx.insert('settings',{'key':'historicPayment:${p.entry}','value':jsonEncode({
          'entry':p.entry,'kind':c.kind.name,'name':c.name,'period':p.period,
          'amount':p.amount,'deleted':p.deleted
        })});
      }
      await tx.delete('payments',where:'commitment=?',whereArgs:[id]);
      await tx.delete('settings',where:'key=?',whereArgs:['stoppedCommitment:$id']);
      if(await tx.delete('commitments',where:'id=?',whereArgs:[id])!=1)throw StateError('Missing commitment');
    });
  }
  Future<bool> historicPayment(DatabaseExecutor tx,int id)async=>
    (await tx.query('settings',where:'key=?',whereArgs:['historicPayment:$id'])).isNotEmpty;
  Future<void> deleteSavingGoal(String id,String? expected)async{
    await db.transaction((tx)async{
      final rows=await tx.query('settings',where:"key='extras'");
      final raw=rows.isEmpty?null:rows.single['value'] as String;
      if(raw!=expected)throw StateError('Settings changed');
      final state=ExtraState.decode(raw);
      final goal=state.goals.singleWhere((g)=>g.id==id);
      if(goal.saved!=0)throw StateError('Release saving reserve first');
      final next=state.withoutGoal(id);
      await tx.insert('settings',{'key':'extras','value':next.encode()},conflictAlgorithm:ConflictAlgorithm.replace);
      await tx.insert('audit',{'at':DateTime.now().toUtc().toIso8601String(),'entity':'goals','row_key':id,
        'action':'DELETE','before_data':jsonEncode(goal.toJson()),'after_data':null});
    });
  }
  Future<void> pay(int id,String expectedPeriod,int amount,int wallet,String day) async {
    await db.transaction((tx) async {
      await requireActiveWallet(tx,wallet);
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
      final linked=(await tx.query('entries',where:'id=?',whereArgs:[entry])).single;
      await requireActiveWallet(tx,linked['wallet'] as int);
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
  Future<void> save(Entry e,{bool allowDuplicate=false}) async {
    await db.transaction((tx) async {
      if(e.id!=null && await historicPayment(tx,e.id!))throw StateError('Historical payment is preserved');
      if(e.id!=null && await exchangeLinked(tx,e.id!))throw StateError('Exchange must be reversed together');
      if(e.id!=null && (await tx.query('payments',where:'entry=?',whereArgs:[e.id])).isNotEmpty){
        throw StateError('Linked payment must be reversed from commitments');
      }
      await requireActiveWallet(tx,e.wallet);
      if(e.destination!=null)await requireActiveWallet(tx,e.destination!);
      if(!allowDuplicate && e.id==null){
        final same=(await tx.query('entries',where:'deleted=0 AND day=? AND wallet=? AND amount=?',whereArgs:[e.day,e.wallet,e.amount])).map(Entry.fromMap);
        if(same.any((x)=>similarEntry(e,x)))throw DuplicateEntry();
      }
      if(e.day.compareTo(baghdadToday())>0)throw StateError('Future transaction');
      if(e.kind==EntryKind.transfer){
        final rows=(await tx.query('entries',where:'deleted=0')).map(Entry.fromMap).where((x)=>x.id!=e.id && x.day.compareTo(e.day)<=0);
        final balance=balances(rows,[e.wallet])[e.wallet]??0;
        final current=(await tx.query('entries',where:'deleted=0')).map(Entry.fromMap).where((x)=>x.id!=e.id);
        final now=balances(current,[e.wallet])[e.wallet]??0;
        if(balance<e.amount+e.fee||now<e.amount+e.fee)throw StateError('Insufficient source balance');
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
  static const backupTables=['wallets','entries','commitments','payments','settings','audit'];
  Future<String> exportBackup() async => db.transaction((tx) async {
    final data=<String,Object?>{'format':'masarefi-backup','version':4};
    for(final name in backupTables){data[name]=await tx.query(name);}
    return jsonEncode(data);
  });
  Future<void> restoreBackup(String raw,{bool requireEmpty=false}) async {
    final value=jsonDecode(raw);
    if(value is! Map<String,dynamic> || value['format']!='masarefi-backup' || ![2,3,4].contains(value['version'])) {
      throw const FormatException('Unsupported backup');
    }
    final data=<String,List<Map<String,Object?>>>{};
    for(final name in backupTables){
      final rows=name=='audit'&&value['version']!=4?[]:value[name];
      if(rows is! List || rows.length>200000)throw const FormatException('Invalid rows');
      data[name]=rows.map((r)=>Map<String,Object?>.from(r as Map)).toList();
    }
    if(data['wallets']!.isEmpty)throw const FormatException('Missing wallets');
    for(final w in data['wallets']!){
      final id=w['id'],name=w['name'],archived=w['archived']??0;
      if(id is! int||id<=0||name is! String||name.trim().isEmpty||name.trim().length>60||![0,1].contains(archived))throw const FormatException('Invalid wallet');
    }
    if(!data['wallets']!.any((w)=>(w['archived']??0)==0))throw const FormatException('No active wallet');
    for(final e in data['entries']!){
      final entry=Entry.fromMap(e);
      if(entry.id!<=0||![0,1].contains(e['deleted']??0)||entry.day.compareTo(baghdadToday())>0)throw const FormatException('Invalid entry');
    }
    for(final row in data['commitments']!){
      final c=Commitment.fromMap(row);
      if(c.id!<=0||![0,1].contains(row['archived']??0))throw const FormatException('Invalid commitment');
    }
    await db.transaction((tx) async {
      if(requireEmpty){
        if((await tx.query('entries',limit:1)).isNotEmpty||(await tx.query('commitments',limit:1)).isNotEmpty||(await tx.query('settings',limit:1)).isNotEmpty)throw StateError('Import only into empty ledger');
      }
      await auditTriggers(tx,false);
      for(final name in backupTables.reversed){await tx.delete(name);}
      for(final name in backupTables){
        for(final row in data[name]!){await tx.insert(name,row);}
      }
      final cs=await commitments(tx),ps=await payments(tx);
      final es={for(final row in await tx.query('entries'))row['id'] as int:Entry.fromMap(row)};
      final byId={for(final c in cs)c.id:c};
      final allWallets=await tx.query('wallets');
      final cash=balances(es.values,allWallets.map((w)=>w['id'] as int));
      if(allWallets.any((w)=>w['archived']==1&&cash[w['id']]!=0))throw const FormatException('Archived wallet has balance');
      for(final p in ps){
        final c=byId[p.commitment]!,e=es[p.entry]!;
        if(e.kind!=(c.outgoing?EntryKind.expense:EntryKind.income)||e.purpose!='normal'||e.fee!=0)throw const FormatException('Invalid payment entry');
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
      for(final item in settingsMap.entries.where((x)=>x.key.startsWith('stoppedCommitment:'))){
        final id=int.tryParse(item.key.substring('stoppedCommitment:'.length));
        final c=byId[id];
        if(c==null||!c.archived||c.kind!=CommitmentKind.subscription||item.value!='on')throw const FormatException('Invalid stopped subscription');
      }
      for(final item in settingsMap.entries.where((x)=>x.key.startsWith('historicPayment:'))){
        final h=jsonDecode(item.value) as Map;
        final id=h['entry'] as int;
        final entry=es[id];
        final kind=CommitmentKind.values.byName(h['kind'] as String);
        final outgoing=kind==CommitmentKind.payable||kind==CommitmentKind.subscription;
        if(item.key!='historicPayment:$id'||entry==null||ps.any((p)=>p.entry==id)||
           entry.kind!=(outgoing?EntryKind.expense:EntryKind.income)||entry.purpose!='normal'||
           entry.amount!=h['amount']||entry.deleted!=h['deleted']||h['name'] is! String||
           (h['name'] as String).trim().isEmpty||h['period'] is! String||
           ((h['period'] as String).isNotEmpty&&!validDay(h['period'] as String)))throw const FormatException('Invalid historical payment');
      }
      for(final item in settingsMap.entries.where((x)=>x.key.startsWith('monthReview:'))){
        final review=MonthReview.decode(item.value);
        if(item.key!='monthReview:${review.month}')throw const FormatException('Invalid review month');
      }
      final foreign=ForeignBook.decode(settingsMap['fxBook']);
      final fxEntries=<int>{};
      final protectedPayments={...ps.map((p)=>p.entry),...settingsMap.keys.where((k)=>k.startsWith('historicPayment:')).map((k)=>int.parse(k.substring('historicPayment:'.length)))};
      for(final item in settingsMap.entries.where((x)=>x.key.startsWith('fxLink:'))){
        final link=jsonDecode(item.value) as Map;
        final id=link['entry'] as int,delta=link['minor'] as int,rate=link['rate'] as int,fee=link['fee'] as int;
        final principal=es[id];
        final feeRow=es[link['feeEntry']];
        final reversed=link['reversed']==true;
        if(link['reversed'] is! bool||!fxEntries.add(id)||protectedPayments.contains(id))throw const FormatException('Invalid exchange ownership');
        if(feeRow!=null&&(!fxEntries.add(feeRow.id!)||protectedPayments.contains(feeRow.id)||feeRow.day!=principal?.day))throw const FormatException('Invalid exchange fee ownership');
        if(item.key!='fxLink:$id'||principal==null||principal.purpose!='adjustment'||principal.wallet!=link['wallet']||
          principal.kind!=(delta>0?EntryKind.expense:EntryKind.income)||principal.amount!=exchangeValue(delta.abs(),rate)||
          principal.amount!=link['dinars']||principal.deleted!=reversed||principal.day!=link['day']||fee<0||
          (fee==0?link['feeEntry']!=null:feeRow==null||feeRow.kind!=EntryKind.expense||feeRow.purpose!='normal'||feeRow.amount!=fee||feeRow.wallet!=principal.wallet||feeRow.deleted!=reversed))throw const FormatException('Invalid exchange link');
        final w=foreign.wallets.singleWhere((w)=>w.code==link['code']);
        if(!w.moves.any((m)=>m.note=='صرف عملة #$id'&&m.minor==delta&&m.rate==rate&&m.day==principal.day)||
          (reversed&&!w.moves.any((m)=>m.note=='إلغاء صرف عملة #$id'&&m.minor==-delta&&m.rate==rate)))throw const FormatException('Missing exchange movement');
      }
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
      await auditTriggers(tx,true);
    });
  }
  Future<bool> exchangeLinked(DatabaseExecutor tx,int id)async{
    final rows=await tx.query('settings',where:"key LIKE 'fxLink:%'");
    return rows.any((r){final link=jsonDecode(r['value'] as String) as Map;return link['entry']==id||link['feeEntry']==id;});
  }
  Future<void> exchangeCurrency(ExchangeInput x)async{
    await db.transaction((tx)async{
      await requireActiveWallet(tx,x.wallet);
      final es=(await tx.query('entries')).map(Entry.fromMap).toList();
      final balance=balances(es,[x.wallet])[x.wallet]??0;
      if(balance+x.iqdDelta<0)throw StateError('Insufficient IQD balance');
      final rows=await tx.query('settings',where:"key='fxBook'");
      final book=ForeignBook.decode(rows.isEmpty?null:rows.single['value'] as String);
      final w=book.wallets.singleWhere((w)=>w.code==x.code);
      if(w.balance+x.foreignDelta<0)throw StateError('Insufficient foreign currency');
      final day=baghdadToday();
      final principal=await tx.insert('entries',Entry(kind:x.buy?EntryKind.expense:EntryKind.income,
        amount:x.dinars,wallet:x.wallet,description:'صرف عملة: ${currencyNames[x.code]}',day:day,purpose:'adjustment').toMap());
      final feeEntry=x.fee==0?null:await tx.insert('entries',Entry(kind:EntryKind.expense,amount:x.fee,
        wallet:x.wallet,description:'عمولة صرف عملة',category:'عمولات التحويل',day:day).toMap());
      final movement=ForeignMove(day,'صرف عملة #$principal',x.foreignDelta,x.rate);
      final next=book.withWallet(ForeignWallet(w.code,w.rate,[...w.moves,movement]));
      await tx.insert('settings',{'key':'fxBook','value':next.encode()},conflictAlgorithm:ConflictAlgorithm.replace);
      await tx.insert('settings',{'key':'fxLink:$principal','value':jsonEncode({'entry':principal,'feeEntry':feeEntry,'code':x.code,
        'wallet':x.wallet,'minor':x.foreignDelta,'rate':x.rate,'dinars':x.dinars,'fee':x.fee,'day':day,'reversed':false})});
    });
  }
  Future<void> reverseExchange(int id)async{
    await db.transaction((tx)async{
      final rows=await tx.query('settings',where:'key=?',whereArgs:['fxLink:$id']);
      if(rows.length!=1)throw StateError('Exchange unavailable');
      final link=jsonDecode(rows.single['value'] as String) as Map<String,dynamic>;
      if(link['reversed']==true)throw StateError('Already reversed');
      final wallet=link['wallet'] as int;
      await requireActiveWallet(tx,wallet);
      final delta=link['minor'] as int;
      final book=ForeignBook.decode((await tx.query('settings',where:"key='fxBook'")).single['value'] as String);
      final w=book.wallets.singleWhere((w)=>w.code==link['code']);
      if(w.balance-delta<0)throw StateError('Insufficient foreign currency');
      final es=(await tx.query('entries')).map(Entry.fromMap).toList();
      final affected=[id,if(link['feeEntry']!=null)link['feeEntry'] as int];
      if((balances(es.where((e)=>!affected.contains(e.id)),[wallet])[wallet]??0)<0)throw StateError('Insufficient IQD balance');
      for(final entry in affected){
        if(await tx.update('entries',{'deleted':1},where:'id=? AND deleted=0',whereArgs:[entry])!=1)throw StateError('Missing exchange movement');
      }
      final next=book.withWallet(ForeignWallet(w.code,w.rate,[...w.moves,ForeignMove(baghdadToday(),'إلغاء صرف عملة #$id',-delta,link['rate'] as int)]));
      link['reversed']=true;
      await tx.update('settings',{'value':jsonEncode(link)},where:'key=?',whereArgs:['fxLink:$id']);
      await tx.update('settings',{'value':next.encode()},where:"key='fxBook'");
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
    await db.transaction((tx)async{
      if((await tx.query('payments',where:'entry=?',whereArgs:[id])).isNotEmpty)throw StateError('Linked payment must be reversed from commitments');
      final rows=await tx.query('entries',where:'id=?',whereArgs:[id]);
      if(rows.length!=1)throw StateError('Missing entry');
      final e=Entry.fromMap(rows.single);
      if(await historicPayment(tx,id))throw StateError('Historical payment is preserved');
      if(await exchangeLinked(tx,id))throw StateError('Exchange must be reversed together');
      await requireActiveWallet(tx,e.wallet);
      if(e.destination!=null)await requireActiveWallet(tx,e.destination!);
      if(e.deleted==deleted)return;
      if(!deleted&&e.kind==EntryKind.transfer){
        final rows=(await tx.query('entries',where:'deleted=0')).map(Entry.fromMap);
        final atDay=balances(rows.where((x)=>x.day.compareTo(e.day)<=0),[e.wallet])[e.wallet]??0;
        final now=balances(rows,[e.wallet])[e.wallet]??0;
        if(atDay<e.amount+e.fee||now<e.amount+e.fee)throw StateError('Insufficient source balance');
      }
      if(await tx.update('entries',{'deleted':deleted?1:0},where:'id=?',whereArgs:[id])!=1)throw StateError('Missing entry');
    });
  }
}
