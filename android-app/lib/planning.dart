
import 'finance.dart';

enum CommitmentKind { payable, receivable, fee, subscription }
enum Repeat { none, monthly, yearly }

String commitmentLabel(CommitmentKind k) => switch(k) {
  CommitmentKind.payable => 'دين عليّ',
  CommitmentKind.receivable => 'دين إليّ',
  CommitmentKind.fee => 'مستحقات العمل',
  CommitmentKind.subscription => 'اشتراك',
};

class Commitment {
  final int? id;
  final CommitmentKind kind;
  final String name;
  final int amount;
  final String? due;
  final Repeat repeat;
  final bool archived;
  Commitment({this.id,required this.kind,required this.name,required this.amount,
    this.due,this.repeat=Repeat.none,this.archived=false}) {
    if(name.trim().isEmpty || amount<1 || amount>1000000000000 ||
       (due!=null && (!validDay(due!) || due!.compareTo('1900-01-01')<0 || due!.compareTo('2200-12-31')>0)) ||
       (kind==CommitmentKind.subscription ? due==null || repeat==Repeat.none : repeat!=Repeat.none)) {
      throw ArgumentError('Invalid commitment');
    }
  }
  bool get outgoing => kind==CommitmentKind.payable || kind==CommitmentKind.subscription;
  factory Commitment.fromMap(Map<String,Object?> m)=>Commitment(id:m['id'] as int,
    kind:CommitmentKind.values.byName(m['kind'] as String),name:m['name'] as String,
    amount:m['amount'] as int,due:m['due'] as String?,repeat:Repeat.values.byName(m['repeat'] as String),
    archived:m['archived']==1);
  Map<String,Object?> toMap()=>{'kind':kind.name,'name':name.trim(),'amount':amount,'due':due,
    'repeat':repeat.name,'archived':archived?1:0};
}

class Payment {
  final int commitment, entry, amount;
  final String period;
  final bool deleted;
  Payment({required this.commitment,required this.entry,required this.amount,required this.period,required this.deleted});
  factory Payment.fromMap(Map<String,Object?> m)=>Payment(commitment:m['commitment'] as int,
    entry:m['entry'] as int,amount:m['amount'] as int,period:m['period'] as String,deleted:m['deleted']==1);
}

String periodAt(Commitment c,int index) {
  if(c.repeat==Repeat.none) return c.due??'';
  final anchor=DateTime.parse(c.due!);
  final offset=index*(c.repeat==Repeat.yearly?12:1);
  final first=DateTime.utc(anchor.year,anchor.month+offset,1);
  final last=DateTime.utc(first.year,first.month+1,0).day;
  return dateKey(DateTime.utc(first.year,first.month,anchor.day>last?last:anchor.day));
}

int remaining(Commitment c,Iterable<Payment> payments,String period) {
  final paid=payments.where((p)=>p.commitment==c.id && !p.deleted && p.period==period)
    .fold<int>(0,(sum,p)=>sum+p.amount);
  return c.amount-paid;
}

String? nextPeriod(Commitment c,Iterable<Payment> payments) {
  if(c.repeat==Repeat.none) {
    final p=periodAt(c,0);
    return remaining(c,payments,p)>0?p:null;
  }
  // There can be no more fully paid periods than payment rows.
  final max=payments.where((p)=>p.commitment==c.id && !p.deleted).length;
  for(var i=0;i<=max;i++){
    final p=periodAt(c,i);
    if(remaining(c,payments,p)>0) return p;
  }
  throw StateError('Inconsistent commitment');
}

class DueItem {
  final Commitment commitment;
  final String period;
  final int amount;
  DueItem(this.commitment,this.period,this.amount);
}

List<DueItem> dues(Iterable<Commitment> commitments,Iterable<Payment> payments,String until,{bool includeUndated=true}) {
  final result=<DueItem>[];
  for(final c in commitments.where((c)=>!c.archived)){
    for(var i=0;i<5000;i++){
      final p=periodAt(c,i);
      if((p.isEmpty && !includeUndated) || p.compareTo(until)>0) break;
      final left=remaining(c,payments,p);
      if(left>0) result.add(DueItem(c,p,left));
      if(c.repeat==Repeat.none) break;
    }
  }
  result.sort((a,b)=>a.period.compareTo(b.period));
  return result;
}

class Plan {
  final int balance,reserved,outstanding;
  Plan(this.balance,this.reserved,this.outstanding);
  int get available=>balance-reserved-outstanding;
  int get daily=>available>0?available~/30:0;
}

Plan makePlan(int balance,int reserved,Iterable<Commitment> c,Iterable<Payment> p,String today,{bool includeUndated=true}){
  final until=dateKey(DateTime.parse(today+'T00:00:00Z').add(const Duration(days:29)));
  final outgoing=dues(c,p,until,includeUndated:includeUndated).where((d)=>d.commitment.outgoing)
    .fold<int>(0,(s,d)=>s+d.amount);
  return Plan(balance,reserved,outgoing);
}

List<int> allocateIncome(int amount,List<int> percentages){
  if(amount<0 || percentages.length!=4 || percentages.any((n)=>n<0||n>100) ||
      percentages.fold<int>(0,(s,n)=>s+n)!=100) throw ArgumentError('Invalid allocation');
  final result=percentages.map((p)=>amount*p~/100).toList();
  var left=amount-result.fold<int>(0,(s,n)=>s+n);
  final order=List<int>.generate(4,(i)=>i)..sort((a,b){
    final byRemainder=(amount*percentages[b]%100).compareTo(amount*percentages[a]%100);
    return byRemainder!=0?byRemainder:a.compareTo(b);
  });
  for(final i in order){if(left==0)break;result[i]++;left--;}
  return result;
}

int expenseBetween(Iterable<Entry> rows,String from,String to,{Set<int> exclude=const {}})=>
  rows.where((e)=>!e.deleted && e.kind==EntryKind.expense && !exclude.contains(e.id)
    && e.day.compareTo(from)>=0 && e.day.compareTo(to)<=0).fold<int>(0,(s,e)=>s+e.amount);

String offsetDay(String day,int n)=>dateKey(DateTime.parse(day+'T00:00:00Z').add(Duration(days:n)));

List<int> allocationFrom(String? raw){
  final n=raw?.split(',').map(int.tryParse).toList();
  if(n==null || n.length!=4 || n.any((x)=>x==null))return [50,20,20,10];
  final values=n.cast<int>();
  try{allocateIncome(0,values);return values;}catch(_){return [50,20,20,10];}
}
