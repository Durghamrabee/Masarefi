
import 'package:flutter_test/flutter_test.dart';
import 'package:masarefi/finance.dart';
import 'package:masarefi/extras.dart';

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
  test('purchase simulation cannot make negative daily allowance',(){
    final s=PurchaseScenario(200,300);
    expect(s.remaining,-100);expect(s.daily,0);
  });
}
