import 'package:flutter_test/flutter_test.dart';
import 'package:masarefi/domain/planning.dart';

void main(){
  final subscription=Commitment(id:1,kind:CommitmentKind.subscription,name:'Internet',amount:100,
    due:'2027-01-31',repeat:Repeat.monthly);
  final debt=Commitment(id:2,kind:CommitmentKind.payable,name:'Debt',amount:200);
  Payment p(int id,int amount,String period,{bool deleted=false})=>Payment(
    commitment:id,entry:1,amount:amount,period:period,deleted:deleted);
  test('monthly anchor remains Jan 31 through short February',(){
    expect(periodAt(subscription,1),'2027-02-28');
    expect(periodAt(subscription,2),'2027-03-31');
  });
  test('partial payments advance only on completion; reversal restores due',(){
    expect(nextPeriod(subscription,[p(1,50,'2027-01-31')]),'2027-01-31');
    expect(nextPeriod(subscription,[p(1,100,'2027-01-31')]),'2027-02-28');
    expect(nextPeriod(subscription,[p(1,100,'2027-01-31',deleted:true)]),'2027-01-31');
  });
  test('reserve, payable debt and arrears; incoming obligations excluded',(){
    final fee=Commitment(id:3,kind:CommitmentKind.fee,name:'Work',amount:999,due:'2027-02-01');
    final plan=makePlan(1000,100,[debt,subscription,fee],[p(1,50,'2027-01-31')],'2027-02-01');
    expect(plan.outstanding,350);
    expect(plan.available,550);
    expect(plan.daily,18);
    expect(makePlan(1000,100,[debt],[],'2027-02-01',includeUndated:false).outstanding,0);
  });
  test('allocation conserves exact integer IQD',(){
    expect(allocateIncome(7,[50,20,20,10]).reduce((a,b)=>a+b),7);
    expect(allocateIncome(100,[50,20,20,10]),[50,20,20,10]);
    expect(()=>allocateIncome(100,[50,50,50,0]),throwsArgumentError);
  });
}
