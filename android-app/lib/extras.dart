
import 'dart:convert';
import 'finance.dart';

class SavingMove {
  final int amount;
  final String day;
  SavingMove(this.amount,this.day){
    if(amount==0||amount.abs()>1000000000000||!validDay(day))throw ArgumentError('Invalid saving move');
  }
  factory SavingMove.fromJson(Map m)=>SavingMove(m['amount'] as int,m['day'] as String);
  Map<String,Object?> toJson()=>{'amount':amount,'day':day};
}
class SavingGoal {
  final String id,name;
  final int target;
  final String? due;
  final List<SavingMove> moves;
  SavingGoal(this.id,this.name,this.target,this.due,List<SavingMove> moves):moves=List.unmodifiable(moves){
    if(id.isEmpty||name.trim().isEmpty||target<=0||target>1000000000000||
       (due!=null&&!validDay(due!)))throw ArgumentError('Invalid goal');
    var running=0;
    for(final m in moves){running+=m.amount;if(running<0||running>1000000000000)throw ArgumentError('Invalid saving balance');}
  }
  int get saved=>moves.fold<int>(0,(n,m)=>n+m.amount);
  SavingGoal edit(String name,int target,String? due)=>SavingGoal(id,name,target,due,moves);
  SavingGoal move(int amount,String day)=>SavingGoal(id,name,target,due,[...moves,SavingMove(amount,day)]);
  int dailyNeeded(String today){
    if(saved>=target)return 0;
    if(due==null)return 0;
    final days=DateTime.parse(due!+'T00:00:00Z').difference(DateTime.parse(today+'T00:00:00Z')).inDays+1;
    final n=days>0?days:1;
    return (target-saved+n-1)~/n;
  }
  factory SavingGoal.fromJson(Map m)=>SavingGoal(m['id'] as String,m['name'] as String,m['target'] as int,
    m['due'] as String?,(m['moves'] as List).map((x)=>SavingMove.fromJson(x as Map)).toList());
  Map<String,Object?> toJson()=>{'id':id,'name':name,'target':target,'due':due,'moves':moves.map((x)=>x.toJson()).toList()};
}

class ExtraState {
  final List<SavingGoal> goals;
  final Map<String,int> budgets;
  ExtraState({List<SavingGoal> goals=const [],Map<String,int> budgets=const {}}):
    goals=List.unmodifiable(goals),budgets=Map.unmodifiable(budgets){
    if(goals.map((g)=>g.id).toSet().length!=goals.length ||
      budgets.entries.any((e)=>e.key.trim().isEmpty||e.value<=0||e.value>1000000000000))throw ArgumentError('Invalid extras');
  }
  int get reserved=>goals.fold<int>(0,(n,g)=>n+g.saved);
  ExtraState withGoal(SavingGoal g)=>ExtraState(goals:[...goals.where((x)=>x.id!=g.id),g],budgets:budgets);
  ExtraState withBudget(String name,int limit){
    final map=Map<String,int>.of(budgets);
    if(limit==0){map.remove(name);}else{map[name]=limit;}
    return ExtraState(goals:goals,budgets:map);
  }
  String encode()=>jsonEncode({'goals':goals.map((g)=>g.toJson()).toList(),'budgets':budgets});
  factory ExtraState.decode(String? raw){
    if(raw==null)return ExtraState();
    final m=jsonDecode(raw) as Map;
    return ExtraState(goals:(m['goals'] as List).map((g)=>SavingGoal.fromJson(g as Map)).toList(),
      budgets:Map<String,int>.from(m['budgets'] as Map));
  }
}
class PurchaseScenario{
  final int available,purchase;
  PurchaseScenario(this.available,this.purchase){if(purchase<0)throw ArgumentError('Invalid purchase');}
  int get remaining=>available-purchase;
  int get daily=>remaining>0?remaining~/30:0;
}
int projectedBalance(int balance,int expectedIncome,int expectedExpenses)=>balance+expectedIncome-expectedExpenses;
