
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
  final bool archived;
  SavingGoal(this.id,this.name,this.target,this.due,List<SavingMove> moves,{this.archived=false}):moves=List.unmodifiable(moves){
    if(id.isEmpty||name.trim().isEmpty||target<=0||target>1000000000000||
       (due!=null&&!validDay(due!)))throw ArgumentError('Invalid goal');
    var running=0;
    for(final m in moves){running+=m.amount;if(running<0||running>1000000000000)throw ArgumentError('Invalid saving balance');}
    if(archived&&running!=0)throw ArgumentError('Archived goal has reserve');
  }
  int get saved=>moves.fold<int>(0,(n,m)=>n+m.amount);
  SavingGoal edit(String name,int target,String? due)=>SavingGoal(id,name,target,due,moves,archived:archived);
  SavingGoal move(int amount,String day)=>SavingGoal(id,name,target,due,[...moves,SavingMove(amount,day)],archived:archived);
  SavingGoal archive(bool value)=>SavingGoal(id,name,target,due,moves,archived:value);
  int dailyNeeded(String today){
    if(saved>=target)return 0;
    if(due==null)return 0;
    final days=DateTime.parse(due!+'T00:00:00Z').difference(DateTime.parse(today+'T00:00:00Z')).inDays+1;
    final n=days>0?days:1;
    return (target-saved+n-1)~/n;
  }
  factory SavingGoal.fromJson(Map m)=>SavingGoal(m['id'] as String,m['name'] as String,m['target'] as int,
    m['due'] as String?,(m['moves'] as List).map((x)=>SavingMove.fromJson(x as Map)).toList(),archived:m['archived']==true);
  Map<String,Object?> toJson()=>{'id':id,'name':name,'target':target,'due':due,'moves':moves.map((x)=>x.toJson()).toList(),'archived':archived};
}

class ExtraState {
  final List<SavingGoal> goals;
  final Map<String,int> budgets,assets;
  final List<Recurring> templates;
  ExtraState({List<SavingGoal> goals=const [],Map<String,int> budgets=const {},Map<String,int> assets=const {},List<Recurring> templates=const []}):
    goals=List.unmodifiable(goals),budgets=Map.unmodifiable(budgets),assets=Map.unmodifiable(assets),templates=List.unmodifiable(templates){
    if(goals.map((g)=>g.id).toSet().length!=goals.length ||
      [...budgets.entries,...assets.entries].any((e)=>e.key.trim().isEmpty||e.value<=0||e.value>1000000000000) || templates.map((t)=>t.id).toSet().length!=templates.length)throw ArgumentError('Invalid extras');
  }
  int get reserved=>goals.fold<int>(0,(n,g)=>n+g.saved);
  ExtraState withGoal(SavingGoal g)=>ExtraState(goals:[...goals.where((x)=>x.id!=g.id),g],budgets:budgets,assets:assets,templates:templates);
  ExtraState withoutGoal(String id){
    final g=goals.singleWhere((g)=>g.id==id);
    if(g.saved!=0)throw StateError('Release saving reserve first');
    return ExtraState(goals:goals.where((g)=>g.id!=id).toList(),budgets:budgets,assets:assets,templates:templates);
  }
  ExtraState withBudget(String name,int limit){
    final map=Map<String,int>.of(budgets);
    if(limit==0){map.remove(name);}else{map[name]=limit;}
    return ExtraState(goals:goals,budgets:map,assets:assets,templates:templates);
  }
  ExtraState withAsset(String name,int amount){
    final map=Map<String,int>.of(assets);
    if(amount==0){map.remove(name);}else{map[name]=amount;}
    return ExtraState(goals:goals,budgets:budgets,assets:map,templates:templates);
  }
  ExtraState withTemplate(Recurring t)=>ExtraState(goals:goals,budgets:budgets,assets:assets,
    templates:[...templates.where((x)=>x.id!=t.id),t]);
  ExtraState withoutTemplate(String id)=>ExtraState(goals:goals,budgets:budgets,assets:assets,
    templates:templates.where((t)=>t.id!=id).toList());
  String encode()=>jsonEncode({'goals':goals.map((g)=>g.toJson()).toList(),'budgets':budgets,'assets':assets,'templates':templates.map((t)=>t.toJson()).toList()});
  factory ExtraState.decode(String? raw){
    if(raw==null)return ExtraState();
    final m=jsonDecode(raw) as Map;
    return ExtraState(goals:(m['goals'] as List).map((g)=>SavingGoal.fromJson(g as Map)).toList(),
      budgets:Map<String,int>.from(m['budgets'] as Map),assets:Map<String,int>.from((m['assets']??{}) as Map),
      templates:((m['templates']??[]) as List).map((x)=>Recurring.fromJson(x as Map)).toList());
  }
}
class PurchaseScenario{
  final int available,purchase;
  PurchaseScenario(this.available,this.purchase){if(purchase<0)throw ArgumentError('Invalid purchase');}
  int get remaining=>available-purchase;
  int get daily=>remaining>0?remaining~/30:0;
}
int projectedBalance(int balance,int expectedIncome,int expectedExpenses)=>balance+expectedIncome-expectedExpenses;

class Recurring {
  final String id,name,category;
  final int amount,wallet;
  final EntryKind kind;
  Recurring(this.id,this.name,this.amount,this.wallet,this.kind,this.category){
    if(id.isEmpty || kind==EntryKind.transfer)throw ArgumentError('Invalid template');
    entry(baghdadToday());
  }
  Entry entry(String day)=>Entry(kind:kind,amount:amount,wallet:wallet,description:name,category:category,day:day);
  factory Recurring.fromJson(Map m)=>Recurring(m['id'] as String,m['name'] as String,m['amount'] as int,m['wallet'] as int,
    EntryKind.values.byName(m['kind'] as String),m['category'] as String);
  Map<String,Object?> toJson()=>{'id':id,'name':name,'amount':amount,'wallet':wallet,'kind':kind.name,'category':category};
}

List<(String,int,int)> repeatedExpenses(Iterable<Entry> entries,String since,String today){
  final sums=<String,int>{},days=<String,Set<String>>{};
  for(final e in entries.where((e)=>spending(e)>0&&e.day.compareTo(since)>=0&&e.day.compareTo(today)<=0)){
    final key=categoryOf(e)+' / '+e.description.trim();
    sums.update(key,(n)=>n+spending(e),ifAbsent:()=>spending(e));
    days.putIfAbsent(key,()=>{}).add(e.day);
  }
  final result=[for(final key in sums.keys)if(days[key]!.length>=3)(key,sums[key]!,days[key]!.length)];
  return result..sort((a,b)=>b.$2.compareTo(a.$2));
}
List<int> installmentSchedule(int principal,int months,int fees){
  if(principal<=0||months<=0||months>360||fees<0)throw ArgumentError('Invalid installments');
  final total=principal+fees;
  return List.generate(months,(i)=>total~/months+(i<total%months?1:0));
}
