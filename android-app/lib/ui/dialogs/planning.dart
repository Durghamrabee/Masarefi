import 'package:flutter/material.dart';

import 'package:masarefi/domain/finance.dart';
import 'package:masarefi/domain/planning.dart';

IconData commitmentIcon(CommitmentKind kind)=>switch(kind){
  CommitmentKind.subscription=>Icons.subscriptions_outlined,
  CommitmentKind.payable=>Icons.arrow_upward,
  CommitmentKind.receivable=>Icons.arrow_downward,
  CommitmentKind.fee=>Icons.work_outline,
};

class CommitmentDialog extends StatefulWidget {
  final Commitment? old;
  final bool hasPayments;
  final CommitmentKind initial;
  const CommitmentDialog({super.key,this.old,this.hasPayments=false,this.initial=CommitmentKind.payable});
  @override
  State<CommitmentDialog> createState()=>_CommitmentDialogState();
}
class _CommitmentDialogState extends State<CommitmentDialog>{
  late final name=TextEditingController(text:widget.old?.name??'');
  late final amount=TextEditingController(text:widget.old?.amount.toString()??'');
  late CommitmentKind kind=widget.old?.kind??widget.initial;
  late Repeat repeat=widget.old?.repeat==Repeat.yearly?Repeat.yearly:Repeat.monthly;
  late String? due=widget.old?.due;
  String? error;
  bool get fixedSchedule=>widget.hasPayments&&widget.old?.repeat!=Repeat.none;
  @override
  void dispose(){name.dispose();amount.dispose();super.dispose();}
  void submit(){
    final n=parseAmount(amount.text);
    if(n==null || name.text.trim().isEmpty || (kind==CommitmentKind.subscription && due==null)){
      setState(()=>error='أكمل الاسم والمبلغ وموعد الاشتراك');return;
    }
    Navigator.pop(context,Commitment(kind:kind,name:name.text,amount:n,due:due,
      repeat:kind==CommitmentKind.subscription?repeat:Repeat.none));
  }
  @override
  Widget build(BuildContext context)=>AlertDialog(title:Text(widget.old==null?'التزام أو مستحق جديد':'تعديل الالتزام'),
    content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      DropdownButtonFormField<CommitmentKind>(value:kind,items:CommitmentKind.values.map((k)=>
        DropdownMenuItem(value:k,child:Row(mainAxisSize:MainAxisSize.min,children:[Icon(commitmentIcon(k),size:20),const SizedBox(width:8),Text(commitmentLabel(k))]))).toList(),
        onChanged:widget.hasPayments?null:(v){if(v!=null)setState(()=>kind=v);}),
      TextField(controller:name,maxLength:80,decoration:const InputDecoration(labelText:'الاسم / المشروع')),
      TextField(controller:amount,enabled:!fixedSchedule,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'المبلغ بالدينار')),
      if(kind==CommitmentKind.subscription)
        DropdownButtonFormField<Repeat>(value:repeat,items:const [
          DropdownMenuItem(value:Repeat.monthly,child:Text('شهري')),
          DropdownMenuItem(value:Repeat.yearly,child:Text('سنوي')),
        ],onChanged:fixedSchedule?null:(v){if(v!=null)setState(()=>repeat=v);}),
      ListTile(title:Text(due??'موعد الاستحقاق'),trailing:IconButton(icon:const Icon(Icons.clear),onPressed:fixedSchedule?null:()=>setState(()=>due=null)),
        onTap:fixedSchedule?null:()async{
          final d=await showDatePicker(context:context,initialDate:DateTime.parse(due??baghdadToday()),
            firstDate:DateTime(1900),lastDate:DateTime(2200,12,31));
          if(d!=null && mounted)setState(()=>due=dateKey(d));
        }),
      if(fixedSchedule)const Text('لهذا الاشتراك دفعات سابقة. أوقفه وأنشئ اشتراكاً جديداً لتغيير السعر أو الدورة.'),
      if(error!=null)Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),
      FilledButton(onPressed:submit,child:const Text('حفظ'))]);
}

class PaymentInput {
  final int amount,wallet;
  PaymentInput(this.amount,this.wallet);
}
class PaymentDialog extends StatefulWidget {
  final Map<int,String> wallets;
  final int max;
  final bool outgoing;
  const PaymentDialog({super.key,required this.wallets,required this.max,required this.outgoing});
  @override
  State<PaymentDialog> createState()=>_PaymentDialogState();
}
class _PaymentDialogState extends State<PaymentDialog>{
  late final TextEditingController amount=TextEditingController(text:widget.max.toString());
  late int wallet=widget.wallets.keys.first;
  String? error;
  @override
  void dispose(){amount.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>AlertDialog(
    title:Text(widget.outgoing?'تسجيل تسديد':'تسجيل قبض'),
    content:Column(mainAxisSize:MainAxisSize.min,children:[
      Text('المتبقي: ${money(widget.max)}'),
      TextField(controller:amount,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'المبلغ الفعلي')),
      DropdownButtonFormField<int>(value:wallet,items:widget.wallets.entries.map((w)=>
        DropdownMenuItem(value:w.key,child:Text(w.value))).toList(),
        onChanged:(v){if(v!=null)setState(()=>wallet=v);}),
      if(error!=null)Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),
      FilledButton(onPressed:(){
        final n=parseAmount(amount.text);
        if(n==null || n>widget.max){setState(()=>error='المبلغ غير صالح');return;}
        Navigator.pop(context,PaymentInput(n,wallet));
      },child:const Text('تأكيد'))]);
}

class SettingsInput extends StatefulWidget{
  final String title,value,hint;
  const SettingsInput({super.key,required this.title,required this.value,required this.hint});
  @override
  State<SettingsInput> createState()=>_SettingsInputState();
}
class _SettingsInputState extends State<SettingsInput>{
  late final controller=TextEditingController(text:widget.value);
  @override
  void dispose(){controller.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>AlertDialog(title:Text(widget.title),
    content:TextField(controller:controller,decoration:InputDecoration(helperText:widget.hint),keyboardType:TextInputType.number),
    actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),
      FilledButton(onPressed:()=>Navigator.pop(context,controller.text.trim()),child:const Text('حفظ'))]);
}

class AllocationDialog extends StatefulWidget {
  final List<int> values;
  const AllocationDialog({super.key,required this.values});
  @override
  State<AllocationDialog> createState()=>_AllocationDialogState();
}
class _AllocationDialogState extends State<AllocationDialog>{
  late final fields=widget.values.map((n)=>TextEditingController(text:'$n')).toList();
  String? error;
  @override
  void dispose(){for(final f in fields){f.dispose();}super.dispose();}
  @override
  Widget build(BuildContext context)=>AlertDialog(title:const Text('نسب توزيع الدخل'),
    content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      for(var i=0;i<4;i++)TextField(controller:fields[i],keyboardType:TextInputType.number,
        decoration:InputDecoration(labelText:['المصاريف %','التوفير %','العمل %','الطوارئ %'][i])),
      if(error!=null)Text(error!),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),
      FilledButton(onPressed:(){
        final n=fields.map((f)=>int.tryParse(f.text.trim())).toList();
        if(n.any((v)=>v==null)){setState(()=>error='أدخل نسباً صحيحة');return;}
        try{allocateIncome(0,n.cast<int>());Navigator.pop(context,n.cast<int>());}
        catch(_){setState(()=>error='مجموع النسب يجب أن يساوي 100');}
      },child:const Text('حفظ'))]);
}
