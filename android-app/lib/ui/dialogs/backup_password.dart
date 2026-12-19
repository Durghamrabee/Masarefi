import 'package:flutter/material.dart';

class BackupPasswordDialog extends StatefulWidget{
  final bool confirm;
  const BackupPasswordDialog({super.key,required this.confirm});
  @override
  State<BackupPasswordDialog> createState()=>_BackupPasswordDialogState();
}
class _BackupPasswordDialogState extends State<BackupPasswordDialog>{
  final password=TextEditingController(),again=TextEditingController();
  String? error;
  @override
  void dispose(){password.dispose();again.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>AlertDialog(title:const Text('كلمة مرور النسخة المشفرة'),
    content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Text('احفظ كلمة المرور؛ لا يمكن استعادة النسخة بدونها. استخدم 12 محرفاً على الأقل.'),
      TextField(controller:password,obscureText:true,enableSuggestions:false,autocorrect:false,
        decoration:const InputDecoration(labelText:'كلمة المرور')),
      if(widget.confirm)TextField(controller:again,obscureText:true,enableSuggestions:false,autocorrect:false,
        decoration:const InputDecoration(labelText:'تأكيد كلمة المرور')),
      if(error!=null)Text(error!),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),
      FilledButton(onPressed:(){
        final v=password.text;
        if(v.length<12||v.length>256||(widget.confirm&&v!=again.text)){setState(()=>error='كلمة المرور قصيرة أو غير متطابقة');return;}
        Navigator.pop(context,v);
      },child:const Text('متابعة'))]);
}
