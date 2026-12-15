
import 'dart:convert';
import 'finance.dart';

const homeSections=['balance','available','daily','alerts','actions','recent','favorites'];
const sectionNames={'balance':'إجمالي الأرصدة','available':'المتاح للصرف','daily':'الميزانية اليومية','alerts':'التنبيهات','actions':'التسجيل السريع','recent':'آخر الحركات','favorites':'المفضلة'};
List<String> homeOrder(String? raw){
  final result=<String>[];
  for(final key in [...(raw??'').split(','),...homeSections]){
    if(homeSections.contains(key)&&!result.contains(key))result.add(key);
  }
  return result;
}
String searchText(String s){
  const ar='٠١٢٣٤٥٦٧٨٩',fa='۰۱۲۳۴۵۶۷۸۹';
  for(var i=0;i<10;i++){s=s.replaceAll(ar[i],'$i').replaceAll(fa[i],'$i');}
  return s.toLowerCase().replaceAll(RegExp('[أإآ]'),'ا').replaceAll(RegExp('[ًٌٍَُِّْـ]'),'').replaceAll('ى','ي').replaceAll(RegExp(r'\s+'),' ').trim();
}
bool matchesSearch(String text,String query){
  final q=searchText(query);
  return q.isEmpty||q.split(' ').every((word)=>searchText(text).contains(word));
}
class MonthReview{
  final String month,rows;
  final int income,expense,count;
  MonthReview(this.month,this.rows,this.income,this.expense,this.count);
  factory MonthReview.capture(Iterable<Entry> entries,String month){
    if(!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(month))throw ArgumentError('Invalid month');
    final all=entries.where((e)=>e.day.startsWith(month)).toList()..sort((a,b)=>(a.id??0).compareTo(b.id??0));
    return MonthReview(month,jsonEncode(all.map((e)=>e.toMap()).toList()),totalFor(all,EntryKind.income,month),
      totalFor(all,EntryKind.expense,month),all.where((e)=>!e.deleted).length);
  }
  bool same(MonthReview other)=>month==other.month&&rows==other.rows;
  String encode()=>jsonEncode({'month':month,'rows':rows,'income':income,'expense':expense,'count':count});
  factory MonthReview.decode(String raw){
    final x=jsonDecode(raw) as Map;
    final rows=(jsonDecode(x['rows'] as String) as List).map((r)=>Entry.fromMap(Map<String,Object?>.from(r as Map)));
    final review=MonthReview.capture(rows,x['month'] as String);
    if(review.rows!=x['rows']||review.income!=x['income']||review.expense!=x['expense']||review.count!=x['count'])throw const FormatException('Invalid review');
    return review;
  }
}
