
import 'package:flutter/material.dart';
import 'foreign.dart';
import 'finance.dart';

class ForeignEditor extends StatefulWidget{
  final ForeignWallet? wallet;
  final String operation;
  final Set<String> existing;
  const ForeignEditor({super.key,this.wallet,required this.operation,this.existing=const {}});
  @override
  State<ForeignEditor> createState()=>_ForeignEditorState();
}
class _ForeignEditorState extends State<ForeignEditor>{
  late String code=widget.wallet?.code??currencyNames.keys.firstWhere((x)=>!widget.existing.contains(x));
  late final amount=TextEditingController(text:widget.operation=='rate'?(widget.wallet?.rate.toString()??''):'');
  final note=TextEditingController();
  String? error;
  @override
  void dispose(){amount.dispose();note.dispose();super.dispose();}
  void submit(){
    try{
      final w=widget.wallet??ForeignWallet(code,0,[]);
      if(widget.operation=='rate'||widget.operation=='new'){
        final n=parseAmount(amount.text);
        if(n==null||n>1000000)throw ArgumentError();
        Navigator.pop(context,w.withRate(n));
      }else{
        final n=parseMinor(amount.text);
        if(n==null||note.text.trim().isEmpty)throw ArgumentError();
        Navigator.pop(context,w.move(widget.operation=='out'?-n:n,baghdadToday(),note.text.trim()));
      }
    }catch(_){setState(()=>error='تحقق من المبلغ أو سعر الصرف والرصيد');}
  }
  @override
  Widget build(BuildContext context)=>AlertDialog(title:Text(switch(widget.operation){'new'=>'محفظة بعملة أجنبية','rate'=>'تعديل سعر الصرف','out'=>'صرف بعملة أجنبية',_=>'إيداع بعملة أجنبية'}),
    content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      if(widget.operation=='new')DropdownButtonFormField<String>(value:code,items:currencyNames.entries.where((e)=>!widget.existing.contains(e.key)).map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value))).toList(),onChanged:(v){if(v!=null)setState(()=>code=v);}),
      if(widget.wallet!=null)Text(currencyNames[code]!),
      TextField(controller:amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:widget.operation=='new'||widget.operation=='rate'?'سعر الوحدة بالدينار العراقي':'المبلغ بالعملة الأجنبية')),
      if(widget.operation=='in'||widget.operation=='out')TextField(controller:note,decoration:const InputDecoration(labelText:'وصف الحركة')),
      if(error!=null)Text(error!),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),
      FilledButton(onPressed:submit,child:const Text('حفظ'))]);
}
