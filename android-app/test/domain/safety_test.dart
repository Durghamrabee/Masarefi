import 'package:flutter_test/flutter_test.dart';
import 'package:masarefi/domain/finance.dart';
import 'package:masarefi/domain/planning.dart';
import 'package:masarefi/domain/safety.dart';
import 'package:masarefi/domain/extras.dart';

void main(){
  Entry expense({int? id,bool deleted=false})=>Entry(id:id,kind:EntryKind.expense,amount:100,wallet:1,description:'Food',day:'2026-12-15',deleted:deleted);
  test('duplicate detection ignores deleted and own row',(){
    expect(similarEntry(expense(),expense(id:1)),true);
    expect(similarEntry(expense(id:1),expense(id:1)),false);
    expect(similarEntry(expense(),expense(id:1,deleted:true)),false);
  });
  test('cannot reduce debt below paid amount or rewrite paid subscription',(){
    final old=Commitment(id:1,kind:CommitmentKind.payable,name:'Debt',amount:500);
    final ps=[Payment(commitment:1,entry:1,amount:300,period:'',deleted:false)];
    expect(canChangeCommitment(old,Commitment(kind:CommitmentKind.payable,name:'Debt',amount:299),ps),false);
    expect(canChangeCommitment(old,Commitment(kind:CommitmentKind.payable,name:'Debt',amount:400,due:'2027-01-01'),ps),true);
    final sub=Commitment(id:1,kind:CommitmentKind.subscription,name:'Internet',amount:500,due:'2027-01-01',repeat:Repeat.monthly);
    expect(canChangeCommitment(sub,Commitment(kind:CommitmentKind.subscription,name:'Internet',amount:600,due:'2027-01-01',repeat:Repeat.monthly),ps),false);
  });
  test('saving archive does not silently release reserves',(){
    final g=SavingGoal('1','Trip',1000,null,[]).move(500,'2026-12-15');
    expect(()=>g.archive(true),throwsArgumentError);
    final archived=g.move(-500,'2026-12-15').archive(true);
    expect(archived.saved,0);
    expect(ExtraState.decode(ExtraState(goals:[archived]).encode()).goals.single.archived,true);
  });
}
