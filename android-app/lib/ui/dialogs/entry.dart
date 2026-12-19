import 'package:flutter/material.dart';

import 'package:masarefi/domain/finance.dart';

class EntryDialog extends StatefulWidget {
  final Map<int,String> wallets;
  final Entry? old;
  final EntryKind initial;
  final String purpose;
  final List<String> categories;
  const EntryDialog({super.key,required this.wallets,this.old,required this.initial,this.purpose='normal',this.categories=const []});
  @override
  State<EntryDialog> createState()=>_EntryDialogState();
}
class _EntryDialogState extends State<EntryDialog> {
  late EntryKind kind;
  late int wallet;
  int? destination;
  late String day;
  late TextEditingController amount, description, fee, category;
  late String purpose;
  String? error;
  @override
  void initState() {
    super.initState();
    final e=widget.old;
    purpose=e?.purpose??widget.purpose;
    kind=e?.kind ?? widget.initial; wallet=e?.wallet ?? widget.wallets.keys.first;
    destination=e?.destination; day=e?.day ?? baghdadToday();
    amount=TextEditingController(text:e?.amount.toString() ?? '');
    description=TextEditingController(text:e?.description ?? (purpose=='opening'?'رصيد افتتاحي':purpose=='adjustment'?'تسوية الرصيد':''));
    fee=TextEditingController(text:e?.fee.toString()??'0');category=TextEditingController(text:e?.category??'');
  }
  @override
  void dispose(){amount.dispose();description.dispose();fee.dispose();category.dispose();super.dispose();}
  void submit(){
    final n=parseAmount(amount.text);
    if(n==null){setState(()=>error='اكتب مبلغ صحيح بالدينار');return;}
    if(kind==EntryKind.transfer && (destination==null || destination==wallet)){
      setState(()=>error='اختار محفظة ثانية');return;
    }
    if(day.compareTo(baghdadToday())>0){setState(()=>error='الحركة الفعلية لا تكون بتاريخ مستقبلي');return;}
    final note=description.text.trim();
    if(note.isEmpty && kind!=EntryKind.transfer){setState(()=>error='اكتب السبب');return;}
    final commission=kind!=EntryKind.transfer||fee.text.trim()=='0'||fee.text.trim().isEmpty?0:parseAmount(fee.text);
    if(commission==null){setState(()=>error='عمولة غير صالحة');return;}
    Navigator.pop(context,Entry(id:widget.old?.id,kind:kind,amount:n,wallet:wallet,
      destination:kind==EntryKind.transfer?destination:null,
      description:note.isEmpty?'تحويل':note,day:day,purpose:purpose,fee:commission,category:category.text.trim()));
  }
  @override
  Widget build(BuildContext context)=>AlertDialog(
    title:Text(widget.old==null?'حركة جديدة':'تعديل الحركة'),
    content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      DropdownButtonFormField<EntryKind>(value:kind,decoration:const InputDecoration(labelText:'نوع الحركة'),
        items:EntryKind.values.where((k)=>purpose=='opening'?k==EntryKind.income:purpose=='adjustment'?k!=EntryKind.transfer:k!=EntryKind.transfer || widget.wallets.length>1)
          .map((k)=>DropdownMenuItem(value:k,child:Text(kindLabel(k)))).toList(),
        onChanged:(k){if(k!=null)setState(()=>kind=k);}),
      TextField(controller:amount,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'المبلغ بالدينار')),
      TextField(controller:description,maxLength:100,decoration:const InputDecoration(labelText:'السبب أو الوصف')),
      if(kind==EntryKind.transfer)TextField(controller:fee,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'عمولة التحويل بالدينار')),
      if(kind!=EntryKind.transfer&&purpose=='normal')...[
        TextField(controller:category,decoration:const InputDecoration(labelText:'التصنيف (اختياري)')),
        if(widget.categories.isNotEmpty)Wrap(spacing:5,children:[
          for(final name in widget.categories)ActionChip(label:Text(name),onPressed:()=>setState(()=>category.text=name)),
        ]),
      ],
      DropdownButtonFormField<int>(value:wallet,decoration:const InputDecoration(labelText:'المحفظة'),
        items:widget.wallets.entries.map((w)=>DropdownMenuItem(value:w.key,child:Text(w.value))).toList(),
        onChanged:(w){if(w!=null)setState((){wallet=w;if(destination==w)destination=null;});}),
      if(kind==EntryKind.transfer) DropdownButtonFormField<int>(key:ValueKey(wallet),value:destination,
        decoration:const InputDecoration(labelText:'إلى محفظة'),
        items:widget.wallets.entries.where((w)=>w.key!=wallet).map((w)=>DropdownMenuItem(value:w.key,child:Text(w.value))).toList(),
        onChanged:(w)=>setState(()=>destination=w)),
      ListTile(contentPadding:EdgeInsets.zero,title:Text(day),trailing:const Icon(Icons.calendar_today),
        onTap:()async{
          final today=DateTime.parse(baghdadToday());
          final initial=DateTime.parse(day);
          final d=await showDatePicker(context:context,initialDate:initial.isAfter(today)?today:initial,firstDate:DateTime(1900),lastDate:today);
          if(d!=null && mounted)setState(()=>day=dateKey(d));
        }),
      if(error!=null) Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
    ])),
    actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),
      FilledButton(onPressed:submit,child:const Text('حفظ'))],
  );
}
