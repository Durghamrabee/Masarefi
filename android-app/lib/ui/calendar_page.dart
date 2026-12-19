import 'package:flutter/material.dart';

import 'package:masarefi/domain/finance.dart';
import 'package:masarefi/domain/planning.dart';

class FinanceCalendar extends StatefulWidget {
  final List<Entry> entries;
  final List<Commitment> commitments;
  final List<Payment> payments;
  const FinanceCalendar({super.key,required this.entries,required this.commitments,required this.payments});
  @override
  State<FinanceCalendar> createState()=>_FinanceCalendarState();
}
class _FinanceCalendarState extends State<FinanceCalendar>{
  late DateTime month=DateTime.parse(baghdadToday().substring(0,7)+'-01');
  String? selected;
  @override
  Widget build(BuildContext context){
    final last=DateTime(month.year,month.month+1,0);
    final prefix=dateKey(month).substring(0,7);
    final entries=widget.entries.where((e)=>!e.deleted&&e.day.startsWith(prefix)).toList();
    final items=dues(widget.commitments,widget.payments,dateKey(last),includeUndated:false)
      .where((d)=>d.period.startsWith(prefix)).toList();
    final cs=Theme.of(context).colorScheme;
    final day=selected??dateKey(month);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
        IconButton(icon:const Icon(Icons.chevron_right),tooltip:'الشهر السابق',onPressed:()=>setState((){
          month=DateTime(month.year,month.month-1);selected=null;})),
        Text(prefix,style:Theme.of(context).textTheme.titleLarge),
        IconButton(icon:const Icon(Icons.chevron_left),tooltip:'الشهر التالي',onPressed:()=>setState((){
          month=DateTime(month.year,month.month+1);selected=null;})),
      ]),
      Row(children:[for(final w in ['س','ح','ن','ث','ر','خ','ج'])Expanded(child:Center(child:Text(w)))]),
      GridView.count(crossAxisCount:7,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),
        children:[
          for(var i=0;i<(month.weekday+1)%7;i++)const SizedBox(),
          for(var i=1;i<=last.day;i++)
            Builder(builder:(context){
              final key=dateKey(DateTime(month.year,month.month,i));
              final es=entries.where((e)=>e.day==key),ds=items.where((d)=>d.period==key);
              return InkWell(onTap:()=>setState(()=>selected=key),child:Container(
                margin:const EdgeInsets.all(2),decoration:BoxDecoration(
                  border:Border.all(color:key==day?cs.primary:cs.outlineVariant),borderRadius:BorderRadius.circular(8)),
                child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
                  Text('$i'),
                  Wrap(spacing:3,children:[
                    if(es.any((e)=>e.kind==EntryKind.income&&e.purpose=='normal'))const Icon(Icons.circle,size:7,color:Colors.green),
                    if(es.any((e)=>spending(e)>0))const Icon(Icons.circle,size:7,color:Colors.red),
                    if(ds.any((d)=>d.commitment.outgoing))const Icon(Icons.circle,size:7,color:Colors.orange),
                    if(ds.any((d)=>!d.commitment.outgoing))const Icon(Icons.circle,size:7,color:Colors.blue),
                  ])
                ])));
            }),
        ]),
      const Text('أخضر: دخل · أحمر: صرف · برتقالي: التزام · أزرق: مستحق'),
      Text(day,style:Theme.of(context).textTheme.titleMedium),
      for(final e in entries.where((e)=>e.day==day))ListTile(title:Text(e.description),trailing:Text(money(e.amount)),
        subtitle:Text(e.purpose=='opening'?'رصيد افتتاحي':e.purpose=='adjustment'?'تسوية':e.kind==EntryKind.income?'إيداع':e.kind==EntryKind.expense?'صرف':e.fee>0?'تحويل · عمولة ${money(e.fee)}':'تحويل')),
      for(final d in items.where((d)=>d.period==day))ListTile(title:Text(d.commitment.name),subtitle:Text(commitmentLabel(d.commitment.kind)),trailing:Text(money(d.amount))),
      if(!entries.any((e)=>e.day==day)&&!items.any((d)=>d.period==day))const Text('لا توجد حركات أو استحقاقات بهذا اليوم.'),
    ]);
  }
}
