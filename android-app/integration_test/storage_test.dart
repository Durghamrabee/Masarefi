import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:masarefi/store.dart';
import 'package:masarefi/finance.dart';
import 'package:masarefi/platform.dart';

void main(){
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('migrate plaintext ledger into encrypted SQLCipher and restore backup',(tester)async{
    // This test intentionally runs only on the dedicated clean CI emulator.
    final root=await getDatabasesPath();
    final old=p.join(root,'masarefi.db');
    final encrypted=p.join(root,'masarefi-encrypted.db');
    final staging=p.join(root,'masarefi-encrypted.migrating');
    expect(await File(old).exists(),false);
    expect(await File(encrypted).exists(),false);
    expect(await File(staging).exists(),false);
    final legacy=await Store.openAt(old,null);
    final wallet=(await legacy.wallets()).keys.first;
    await legacy.save(Entry(kind:EntryKind.income,amount:50000,wallet:wallet,description:'بيانات اختبار',day:baghdadToday()));
    await legacy.save(Entry(kind:EntryKind.expense,amount:5000,wallet:wallet,description:'صرف تجريبي',day:baghdadToday()));
    final snapshot=await legacy.exportBackup();
    await legacy.db.close();
    final result=await Store.open();
    try{
      expect(await File(old).exists(),false);
      expect(await result.exportBackup(),snapshot);
      expect(balances(await result.entries(),[wallet])[wallet],45000);
      final header=await File(encrypted).openRead(0,16).expand((x)=>x).toList();
      expect(String.fromCharCodes(header),isNot(startsWith('SQLite format 3')));
      final cipherVersion=await result.db.rawQuery('PRAGMA cipher_version');
      expect(cipherVersion,isNotEmpty);
      final sealed=await NativeTools.encryptBackup(snapshot,'test-only-password-2026');
      expect(sealed,startsWith('MASAREFI-ENC-1:'));
      expect(await NativeTools.decryptBackup(sealed,'test-only-password-2026'),snapshot);
      await expectLater(NativeTools.decryptBackup(sealed,'incorrect-test-password'),throwsA(anything));
      await result.restoreBackup(snapshot);
      expect(await result.exportBackup(),snapshot);
    }finally{await result.db.close();}
    final reopened=await Store.open();
    try{expect(await reopened.exportBackup(),snapshot);}finally{await reopened.db.close();}
  });
}
