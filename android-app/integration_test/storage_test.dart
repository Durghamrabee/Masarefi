import 'dart:io';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:masarefi/storage/store.dart';
import 'package:masarefi/domain/finance.dart';
import 'package:masarefi/platform/native_tools.dart';
import 'package:masarefi/domain/safety.dart';
import 'package:masarefi/domain/foreign.dart';
import 'package:masarefi/domain/planning.dart';
import 'package:masarefi/domain/extras.dart';

void main(){
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('migrate plaintext ledger into encrypted SQLCipher and restore backup',(tester)async{
    // This test intentionally runs only on the dedicated clean CI emulator.
    expect(await NativeTools.screenshotsAllowed(),true);
    expect(await NativeTools.setScreenshotsAllowed(false),true);
    expect(await NativeTools.screenshotsAllowed(),false);
    expect(await NativeTools.setScreenshotsAllowed(true),true);
    expect(await NativeTools.screenshotsAllowed(),true);
    // Exercise native Arabic report pagination and render its first/last page.
    List<List<Object?>> reportRows(int n,{bool fees=false})=>[
      ['التاريخ','الوصف','التصنيف','المحفظة','إلى محفظة','نوع الحركة','المبلغ بالدينار','العمولة بالدينار'],
      for(var i=0;i<n;i++) ['2026-11-15',i%3==0?'وصف عربي طويل للتأكد من التفاف النص داخل الخلية بشكل واضح':'صرف تجريبي $i','مواصلات','نقدي',fees&&i==0?'محفظة ثانية':'',fees&&i==0?'تحويل':'صرف',1500,fees&&i==0?250:0],
      ['إجمالي الدخل','','','','','',0,0],
      ['إجمالي الصرف','','','','','',n*1500-(fees&&n>0?1250:0),0],
    ];
    expect(await NativeTools.reportPageCount('2026-11',reportRows(0)),1);
    expect(await NativeTools.reportPageCount('2026-11',reportRows(13)),greaterThanOrEqualTo(1));
    expect(await NativeTools.reportPageCount('2026-11',reportRows(3,fees:true)),1);
    expect(await NativeTools.reportPageCount('2026-11',reportRows(95,fees:true)),greaterThan(1));
    final mixed=reportRows(3,fees:true);
    mixed.insert(4,['2026-11-15','تسوية اختبار','مواصلات','نقدي','','تسوية',99999,0]);
    mixed.insert(4,['2026-11-15','رصيد افتتاحي','عمل','نقدي','','رصيد افتتاحي',90000,0]);
    expect(await NativeTools.reportPageCount('2026-11',mixed),1);
    final badTotal=reportRows(3,fees:true);
    badTotal.last[6]=999999;
    await expectLater(NativeTools.reportPageCount('2026-11',badTotal),throwsA(anything));
    final many=reportRows(95);
    for(var i=1;i<=95;i++){many[i][2]='تصنيف $i';}
    expect(await NativeTools.reportPageCount('2026-11',many),greaterThan(5));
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
      // Removing a debt must not delete, restore or duplicate any cash entry.
      final balanceBeforeDelete=balances(await reopened.entries(),[wallet])[wallet];
      final history=(await reopened.payments()).single;
      await reopened.deleteCommitment(debt.id!);
      expect(await reopened.commitments(),isEmpty);
      expect(await reopened.payments(),isEmpty);
      expect(balances(await reopened.entries(),[wallet])[wallet],balanceBeforeDelete);
      expect((await reopened.settings()).containsKey('historicPayment:${history.entry}'),true);
      await expectLater(reopened.setDeleted(history.entry,true),throwsStateError);
      await reopened.addCommitment(Commitment(kind:CommitmentKind.subscription,name:'اشتراك اختبار',amount:500,due:baghdadToday(),repeat:Repeat.monthly));
      final sub=(await reopened.commitments()).single;
      await reopened.setCommitmentState(sub.id!,'stopped');
      expect((await reopened.commitments()).single.archived,true);
      expect((await reopened.settings())['stoppedCommitment:${sub.id}'],'on');
      await reopened.setCommitmentState(sub.id!,'archived');
      expect((await reopened.settings()).containsKey('stoppedCommitment:${sub.id}'),false);
      await reopened.setCommitmentState(sub.id!,'active');
      expect((await reopened.commitments()).single.archived,false);
      await reopened.pay(sub.id!,baghdadToday(),500,wallet,baghdadToday());
      final paidBalance=balances(await reopened.entries(),[wallet])[wallet];
      await reopened.deleteCommitment(sub.id!);
      expect(await reopened.commitments(),isEmpty);
      expect(balances(await reopened.entries(),[wallet])[wallet],paidBalance);
      final goal=SavingGoal('test-goal','هدف اختبار',1000,null,[]);
      final state=ExtraState(goals:[goal]);
      await reopened.saveExtras(state,null);
      final held=state.withGoal(goal.move(100,baghdadToday()));
      await reopened.saveExtras(held,state.encode());
      await expectLater(reopened.deleteSavingGoal(goal.id,held.encode()),throwsStateError);
      await reopened.saveExtras(state,held.encode());
      await reopened.deleteSavingGoal(goal.id,state.encode());
      expect(ExtraState.decode((await reopened.settings())['extras']).goals,isEmpty);
      final deletedSnapshot=await reopened.exportBackup();
      await reopened.restoreBackup(deletedSnapshot);
      expect(await reopened.exportBackup(),deletedSnapshot);
      expect(await reopened.checkLedger(),isEmpty);
      // Synthetic version-3 import: old backups lack the audit table and wallet archive field.
      final sample=<String,Object?>{
        'format':'masarefi-backup','version':3,
        'wallets':[{'id':1,'name':'محفظة تجريبية'}],
        'entries':[
          Entry(id:1,kind:EntryKind.income,amount:100000,wallet:1,description:'إيداع اختبار',day:baghdadToday()).toMap(),
          Entry(id:2,kind:EntryKind.expense,amount:12000,wallet:1,description:'صرف اختبار',day:baghdadToday()).toMap(),
          Entry(id:3,kind:EntryKind.income,amount:5000,wallet:1,description:'إيداع ملغى',day:baghdadToday(),deleted:true).toMap(),
        ],
        'commitments':[
          {'id':1,...Commitment(kind:CommitmentKind.payable,name:'دين تجريبي',amount:20000).toMap()},
          {'id':2,...Commitment(kind:CommitmentKind.subscription,name:'اشتراك ملغى',amount:4000,due:baghdadToday(),repeat:Repeat.monthly,archived:true).toMap()},
        ],
        'payments':[],
        'settings':[{'key':'extras','value':ExtraState(goals:[SavingGoal('demo','هدف تجريبي',50000,null,[])]).encode()}],
      };
      await reopened.restoreBackup(jsonEncode(sample));
      expect((await reopened.entries()).length,3);
      expect(balances(await reopened.entries(),[1])[1],88000);
      expect((await reopened.commitments()).where((c)=>c.archived).length,1);
      expect(ExtraState.decode((await reopened.settings())['extras']).goals.length,1);
      final imported=await reopened.exportBackup();
      expect(jsonDecode(imported)['version'],4);
      // Reject impossible wallet states and roll back every failed import.
      final allArchived={...sample,'wallets':[{'id':1,'name':'محفظة تجريبية','archived':1}]};
      await expectLater(reopened.restoreBackup(jsonEncode(allArchived)),throwsA(anything));
      expect(await reopened.exportBackup(),imported);
      final invalidArchived={...sample,'wallets':[{'id':1,'name':'محفظة تجريبية','archived':1},{'id':2,'name':'محفظة أخرى'}]};
      await expectLater(reopened.restoreBackup(jsonEncode(invalidArchived)),throwsA(anything));
      expect(await reopened.exportBackup(),imported);
      final nonCashPayment={...sample,
        'entries':[Entry(id:1,kind:EntryKind.expense,amount:1000,wallet:1,description:'تسوية',day:baghdadToday(),purpose:'adjustment').toMap()],
        'payments':[{'entry':1,'commitment':1,'period':''}]};
      await expectLater(reopened.restoreBackup(jsonEncode(nonCashPayment)),throwsA(anything));
      expect(await reopened.exportBackup(),imported);
      await reopened.addWallet('محفظة تحويل');
      final dest=(await reopened.wallets()).keys.singleWhere((id)=>id!=1);
      await reopened.save(Entry(kind:EntryKind.transfer,amount:80000,wallet:1,destination:dest,description:'تحويل تجريبي',day:baghdadToday()));
      final transfer=(await reopened.entries()).singleWhere((e)=>e.kind==EntryKind.transfer);
      await reopened.setDeleted(transfer.id!,true);
      await reopened.save(Entry(kind:EntryKind.expense,amount:10000,wallet:1,description:'صرف بعد الحذف',day:baghdadToday()));
      await expectLater(reopened.setDeleted(transfer.id!,false),throwsStateError);
      expect((await reopened.entries()).singleWhere((e)=>e.id==transfer.id).deleted,true);
      expect(balances(await reopened.entries(),[1,dest])[1],78000);
      await reopened.restoreBackup(imported);
      expect(await reopened.exportBackup(),imported);
      final corrupt={...sample,'entries':[Entry(id:1,kind:EntryKind.income,amount:1000,wallet:999,description:'مرجع غير صالح',day:baghdadToday()).toMap()]};
      await expectLater(reopened.restoreBackup(jsonEncode(corrupt)),throwsA(anything));
      expect(await reopened.exportBackup(),imported);
      await reopened.restoreBackup(deletedSnapshot);
      expect(await reopened.exportBackup(),deletedSnapshot);
    }finally{await reopened.db.close();}
  });
}
