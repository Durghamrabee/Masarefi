import 'package:flutter/material.dart';

import 'package:masarefi/domain/extras.dart';
import 'package:masarefi/domain/finance.dart';

class GoalEditor extends StatefulWidget{
  final SavingGoal? old;
  const GoalEditor({super.key,this.old});
  @override
  State<GoalEditor> createState()=>_GoalEditorState();
}
class _GoalEditorState extends State<GoalEditor>{
  late final name=TextEditingController(text:widget.old?.name);
  late final target=TextEditingController(text:widget.old?.target.toString());
  late String? due=widget.old?.due;
  String? error;
  @override
  void dispose(){name.dispose();target.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>AlertDialog(title:Text(widget.old==null?'هدف ادخار جديد':'تعديل الهدف'),
    content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:name,maxLength:80,decoration:const InputDecoration(labelText:'اسم الهدف')),
      TextField(controller:target,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'المبلغ المستهدف')),
      ListTile(title:Text(due??'بدون موعد'),trailing:IconButton(icon:const Icon(Icons.clear),onPressed:()=>setState(()=>due=null)),
        onTap:()async{final d=await showDatePicker(context:context,initialDate:DateTime.parse(due??baghdadToday()),
          firstDate:DateTime(1900),lastDate:DateTime(2200,12,31));
          if(d!=null&&mounted)setState(()=>due=dateKey(d));}),
      if(error!=null)Text(error!),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),
      FilledButton(onPressed:(){
        final n=parseAmount(target.text);
        if(n==null||name.text.trim().isEmpty){setState(()=>error='أدخل اسماً ومبلغاً صالحين');return;}
        Navigator.pop(context,widget.old?.edit(name.text.trim(),n,due)??SavingGoal(
          DateTime.now().microsecondsSinceEpoch.toString(),name.text.trim(),n,due,[]));
      },child:const Text('حفظ'))]);
}
class BudgetEditor extends StatefulWidget{
  final bool asset;
  const BudgetEditor({super.key,this.asset=false});
  @override
  State<BudgetEditor> createState()=>_BudgetEditorState();
}
class _BudgetEditorState extends State<BudgetEditor>{
  final name=TextEditingController(),amount=TextEditingController();
  String? error;
  @override
  void dispose(){name.dispose();amount.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>AlertDialog(title:Text(widget.asset?'أصل غير نقدي':'سقف شهري للتصنيف'),
    content:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:name,decoration:InputDecoration(labelText:widget.asset?'اسم الأصل':'التصنيف (نفس اسم تصنيف الحركة)')),
      TextField(controller:amount,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:widget.asset?'القيمة التقديرية؛ صفر للحذف':'السقف؛ صفر للحذف')),
      if(error!=null)Text(error!),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),
      FilledButton(onPressed:(){
        final n=amount.text.trim()=='0'?0:parseAmount(amount.text);
        if(n==null||name.text.trim().isEmpty){setState(()=>error='تحقق من المدخلات');return;}
        Navigator.pop(context,(name.text.trim(),n));
      },child:const Text('حفظ'))]);
}
class Simulator extends StatefulWidget{
  final int available,balance;
  const Simulator({super.key,required this.available,required this.balance});
  @override
  State<Simulator> createState()=>_SimulatorState();
}
class _SimulatorState extends State<Simulator>{
  int purchase=0,income=0,expense=0;
  int? amount(String s)=>s.trim().isEmpty||s.trim()=='0'?0:parseAmount(s);
  @override
  Widget build(BuildContext context){
    final sim=PurchaseScenario(widget.available,purchase);
    return Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('محاكي الشراء',style:Theme.of(context).textTheme.titleLarge),
      Text('المتاح قبل الشراء: ${money(widget.available)}'),
      TextField(keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'سعر الشراء'),
        onChanged:(s)=>setState(()=>purchase=amount(s)??0)),
      ListTile(title:const Text('المتاح بعد الشراء'),trailing:Text(money(sim.remaining))),
      ListTile(title:const Text('المتاح يومياً بعد الشراء'),trailing:Text(money(sim.daily))),
      if(sim.remaining<0)const Text('الشراء يتجاوز المتاح بعد الحجز والالتزامات.'),
      const Divider(),const Text('توقع الرصيد (افتراضات تدخلها بنفسك)'),
      TextField(keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'دخل متوقع'),
        onChanged:(s)=>setState(()=>income=amount(s)??0)),
      TextField(keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'صرف متوقع شامل الالتزامات'),
        onChanged:(s)=>setState(()=>expense=amount(s)??0)),
      Text('الرصيد المتوقع: ${money(projectedBalance(widget.balance,income,expense))}'),
      const Text('المحاكاة لا تسجل أي حركة فعلية.'),
    ])));
  }
}

class InstallmentCalculator extends StatefulWidget{
  const InstallmentCalculator({super.key});
  @override
  State<InstallmentCalculator> createState()=>_InstallmentCalculatorState();
}
class _InstallmentCalculatorState extends State<InstallmentCalculator>{
  int principal=0,fees=0,months=12;
  @override
  Widget build(BuildContext context){
    final schedule=principal>0&&months>0&&months<=360?installmentSchedule(principal,months,fees):<int>[];
    return Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('حاسبة الأقساط',style:Theme.of(context).textTheme.titleLarge),
      TextField(keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'أصل المبلغ'),
        onChanged:(s)=>setState(()=>principal=parseAmount(s)??0)),
      TextField(keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'إجمالي الرسوم / الزيادة'),
        onChanged:(s)=>setState(()=>fees=parseAmount(s)??0)),
      TextFormField(initialValue:'12',keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'عدد الأشهر (1–360)'),
        onChanged:(s)=>setState(()=>months=int.tryParse(s)??0)),
      if(schedule.isNotEmpty)...[
        ListTile(title:const Text('المجموع'),trailing:Text(money(principal+fees))),
        ListTile(title:const Text('القسط الأول'),trailing:Text(money(schedule.first))),
        ListTile(title:const Text('القسط الأخير'),trailing:Text(money(schedule.last))),
      ],
      const Text('أقساط متساوية تقريباً، بدون افتراض فائدة مركبة. لا يسجل ديناً تلقائياً.'),
    ])));
  }
}
