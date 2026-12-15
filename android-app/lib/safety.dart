
import 'finance.dart';
import 'planning.dart';

bool similarEntry(Entry a,Entry b)=>!b.deleted && (a.id==null||a.id!=b.id) &&
  a.kind==b.kind && a.wallet==b.wallet && a.destination==b.destination &&
  a.amount==b.amount && a.fee==b.fee && a.purpose==b.purpose &&
  a.day==b.day && a.description.trim()==b.description.trim();

class DuplicateEntry implements Exception {}

bool canChangeCommitment(Commitment old,Commitment next,List<Payment> ps){
  final linked=ps.where((p)=>p.commitment==old.id).toList();
  if(old.kind!=next.kind)return linked.isEmpty;
  if(linked.isEmpty)return true;
  if(old.repeat!=next.repeat)return false;
  if(old.repeat!=Repeat.none)return old.amount==next.amount&&old.due==next.due;
  final paid=linked.where((p)=>!p.deleted).fold<int>(0,(sum,p)=>sum+p.amount);
  return next.amount>=paid;
}

List<String> ledgerWarnings(Iterable<Entry> rows,Map<int,String> wallets){
  final result=<String>[];
  final current=balances(rows,wallets.keys);
  for(final w in current.entries.where((w)=>w.value<0)){
    result.add('رصيد سالب في ${wallets[w.key]??"محفظة غير معروفة"}: ${money(w.value)}');
  }
  final active=rows.where((e)=>!e.deleted).toList();
  final seen=<String>{};
  var duplicates=0;
  for(final e in active){
    if(!wallets.containsKey(e.wallet)||(e.destination!=null&&!wallets.containsKey(e.destination)))result.add('حركة مرتبطة بمحفظة مفقودة');
    final key=[e.kind.name,e.wallet,e.destination,e.amount,e.fee,e.purpose,e.day,e.description.trim()].toString();
    if(!seen.add(key))duplicates++;
  }
  if(duplicates>0)result.add('$duplicates حركة متشابهة تحتاج مراجعة (قد تكون صحيحة)');
  return result;
}
