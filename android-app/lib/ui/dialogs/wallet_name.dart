import 'package:flutter/material.dart';

class WalletNameDialog extends StatefulWidget{
  final String? name;
  final Set<String> existingNames;
  const WalletNameDialog({super.key,this.name,this.existingNames=const {}});
  @override
  State<WalletNameDialog> createState()=>_WalletNameDialogState();
}
class _WalletNameDialogState extends State<WalletNameDialog>{
  final formKey=GlobalKey<FormState>();
  late final controller=TextEditingController(text:widget.name??'');
  bool closing=false;
  @override
  void dispose(){
    // The route retains the field throughout its reverse animation.
    // Dispose the controller only when this State is actually unmounted.
    controller.dispose();
    super.dispose();
  }
  String? validate(String? raw){
    final name=(raw??'').trim();
    if(name.isEmpty)return 'اكتب اسم المحفظة';
    if(name.length>60)return 'الاسم طويل جداً';
    if(widget.existingNames.contains(name))return 'توجد محفظة بهذا الاسم';
    return null;
  }
  void finish([String? value]){
    if(closing||!mounted)return;
    closing=true;
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(value);
  }
  void submit(){
    if(closing||!(formKey.currentState?.validate()??false))return;
    finish(controller.text.trim());
  }
  @override
  Widget build(BuildContext context)=>AlertDialog(
    title:Text(widget.name==null?'محفظة جديدة':'تعديل اسم المحفظة'),
    content:SingleChildScrollView(child:Form(key:formKey,child:TextFormField(
      key:const ValueKey('wallet-name-field'),controller:controller,
      autofocus:true,maxLength:60,textInputAction:TextInputAction.done,
      decoration:const InputDecoration(labelText:'اسم المحفظة'),
      validator:validate,onFieldSubmitted:(_)=>submit(),
    ))),
    actions:[
      TextButton(onPressed:()=>finish(),child:const Text('إلغاء')),
      FilledButton(onPressed:submit,child:const Text('حفظ')),
    ],
  );
}
