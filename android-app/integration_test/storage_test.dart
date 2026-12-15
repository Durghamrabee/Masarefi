import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:masarefi/store.dart';
import 'package:masarefi/finance.dart';
import 'package:masarefi/platform.dart';
import 'package:masarefi/safety.dart';
import 'package:masarefi/foreign.dart';
import 'package:masarefi/planning.dart';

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
    try{
      expect(await reopened.exportBackup(),snapshot);
      final same=Entry(kind:EntryKind.expense,amount:5000,wallet:wallet,description:'صرف تجريبي',day:baghdadToday());
      await expectLater(reopened.save(same),throwsA(isA<DuplicateEntry>()));
      expect(balances(await reopened.entries(),[wallet])[wallet],45000);
      await reopened.addWallet('محفظة اختبار');
      final second=(await reopened.wallets()).keys.singleWhere((id)=>id!=wallet);
      await reopened.archiveWallet(second,true);
      expect(await reopened.archivedWallets(),contains(second));
      await expectLater(reopened.save(Entry(kind:EntryKind.transfer,amount:100,wallet:wallet,destination:second,
        description:'تحويل',day:baghdadToday())),throwsStateError);
      await reopened.archiveWallet(second,false);
      await reopened.renameWallet(second,'محفظة معدلة');
      expect((await reopened.wallets())[second],'محفظة معدلة');
      await reopened.addCommitment(Commitment(kind:CommitmentKind.payable,name:'دين اختبار',amount:1000));
      final debt=(await reopened.commitments()).single;
      await reopened.pay(debt.id!,'',400,wallet,baghdadToday());
      await expectLater(reopened.editCommitment(debt.id!,Commitment(kind:CommitmentKind.payable,name:'دين',amount:300)),throwsStateError);
      await reopened.editCommitment(debt.id!,Commitment(kind:CommitmentKind.payable,name:'دين معدل',amount:1500,due:'2027-01-01'));
      expect(remaining((await reopened.commitments()).single,await reopened.payments(),'2027-01-01'),1100);
      await reopened.saveForeign(ForeignBook([ForeignWallet('USD',1500,[])]),null);
      final before=balances(await reopened.entries(),[wallet])[wallet]!;
      await reopened.exchangeCurrency(ExchangeInput('USD',wallet,1000,1500,100,true));
      expect(balances(await reopened.entries(),[wallet])[wallet],before-15100);
      final book=ForeignBook.decode((await reopened.settings())['fxBook']);
      expect(book.wallets.single.balance,1000);
      final link=(await reopened.settings()).keys.singleWhere((k)=>k.startsWith('fxLink:'));
      final id=int.parse(link.substring(7));
      await expectLater(reopened.setDeleted(id,true),throwsStateError);
      final tradedSnapshot=await reopened.exportBackup();
      await reopened.restoreBackup(tradedSnapshot);
      expect(await reopened.exportBackup(),tradedSnapshot);
      await reopened.reverseExchange(id);
      expect(balances(await reopened.entries(),[wallet])[wallet],before);
      expect(ForeignBook.decode((await reopened.settings())['fxBook']).wallets.single.balance,0);
      expect((await reopened.audit()).length,greaterThan(2));
      expect(await reopened.checkLedger(),isEmpty);
    }finally{await reopened.db.close();}
  });
}
