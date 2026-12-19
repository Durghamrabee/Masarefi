import 'package:flutter_test/flutter_test.dart';
import 'package:masarefi/domain/finance.dart';
import 'package:masarefi/domain/extras.dart';

void main(){
  test('opening and adjustment change cash but not period income',(){
    final rows=[
      Entry(kind:EntryKind.income,amount:100,wallet:1,description:'Opening',day:'2026-12-15',purpose:'opening'),
      Entry(kind:EntryKind.expense,amount:5,wallet:1,description:'Adjustment',day:'2026-12-15',purpose:'adjustment'),
      Entry(kind:EntryKind.transfer,amount:30,wallet:1,destination:2,description:'Transfer',day:'2026-12-15',fee:2)
    ];
    expect(balances(rows,[1,2]),{1:63,2:30});
    expect(totalFor(rows,EntryKind.income,'2026-12'),0);
    expect(totalFor(rows,EntryKind.expense,'2026-12'),2);
    expect(spendingByCategory(rows,'2026-12'),{'عمولات التحويل':2});
  });
  test('saving moves and serialization preserve history',(){
    final g=SavingGoal('1','Trip',1000,'2026-12-19',[]).move(300,'2026-12-15').move(-50,'2026-12-15');
    final state=ExtraState(goals:[g],budgets:{'Food':300});
    expect(state.reserved,250);
    expect(g.dailyNeeded('2026-12-15'),150);
    expect(ExtraState.decode(state.encode()).goals.single.saved,250);
    expect(()=>g.move(-251,'2026-12-15'),throwsArgumentError);
  });
  test('recurring templates and assets round trip without dropping goals',(){
    final g=SavingGoal('1','Trip',1000,null,[]);
    final template=Recurring('r','Fuel',5000,1,EntryKind.expense,'Fuel');
    final state=ExtraState(goals:[g]).withAsset('Car',50000).withTemplate(template).withBudget('Fuel',20000);
    final copy=ExtraState.decode(state.encode());
    expect(copy.assets,{'Car':50000});
    expect(copy.templates.single.entry('2026-12-15').amount,5000);
    expect(copy.goals.single.name,'Trip');
    expect(copy.withoutTemplate('r').templates,isEmpty);
  });
  test('installment distribution conserves integer IQD',(){
    expect(installmentSchedule(100,3,2),[34,34,34]);
    expect(installmentSchedule(100,3,1),[34,34,33]);
  });
  test('detect recurring expenses across distinct days only',(){
    final rows=[for(final day in ['2026-12-01','2026-12-02','2026-12-03'])
      Entry(kind:EntryKind.expense,amount:1000,wallet:1,description:'Fuel',day:day)];
    expect(repeatedExpenses(rows,'2026-12-01','2026-12-15').single.$2,3000);
    expect(repeatedExpenses([rows.first,rows.first,rows.first],'2026-12-01','2026-12-15'),isEmpty);
  });
  test('purchase simulation cannot make negative daily allowance',(){
    final s=PurchaseScenario(200,300);
    expect(s.remaining,-100);expect(s.daily,0);
  });
}
