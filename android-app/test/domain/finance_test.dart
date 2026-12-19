import 'package:flutter_test/flutter_test.dart';
import 'package:masarefi/domain/finance.dart';

Entry e(EntryKind kind,int amount,{int wallet=1,int? destination,bool deleted=false,String day='2026-12-15'}) =>
  Entry(kind:kind,amount:amount,wallet:wallet,destination:destination,description:'test',day:day,deleted:deleted);
void main(){
  test('Arabic digits and strict whole IQD',(){
    expect(parseAmount('١٢٬٣٤٥'),12345);
    expect(parseAmount('۱۲۳'),123);
    for(final s in ['0','-1','1.5','1,00','abc','1000000000001']){expect(parseAmount(s),isNull);}
  });
  test('transfer conserves total and is excluded from income/expense',(){
    final rows=[e(EntryKind.income,100),e(EntryKind.expense,20),e(EntryKind.transfer,30,destination:2)];
    expect(balances(rows,[1,2]),{1:50,2:30});
    expect(totalFor(rows,EntryKind.income,'2026-12'),100);
    expect(totalFor(rows,EntryKind.expense,'2026-12'),20);
  });
  test('deleted entries excluded; restore changes balances',(){
    expect(balances([e(EntryKind.income,100),e(EntryKind.expense,20,deleted:true)],[1]),{1:100});
    expect(balances([e(EntryKind.income,100),e(EntryKind.expense,20)],[1]),{1:80});
  });
  test('month boundaries and validation',(){
    expect(totalFor([e(EntryKind.income,12,day:'2026-11-30')],EntryKind.income,'2026-12'),0);
    expect(validDay('2026-02-30'),false);
    expect(()=>e(EntryKind.transfer,10,destination:1),throwsArgumentError);
    expect(()=>e(EntryKind.expense,0),throwsArgumentError);
  });
}
