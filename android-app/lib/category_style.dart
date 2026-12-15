
import 'dart:convert';
import 'package:flutter/material.dart';

const categoryIcons=<IconData>[Icons.category,Icons.restaurant,Icons.local_gas_station,Icons.checkroom,Icons.shopping_bag,Icons.home,Icons.medical_services,Icons.school,Icons.work,Icons.sports_esports,Icons.directions_bus,Icons.savings];
const categoryColors=[0xff08473b,0xff284c8e,0xff67438f,0xff8b4a25,0xffa23030,0xff256f85,0xff666666];
class CategoryStyle{
  final String name;
  final int icon,color;
  CategoryStyle(this.name,this.icon,this.color){
    if(name.trim().isEmpty||name.length>80||icon<0||icon>=categoryIcons.length||!categoryColors.contains(color))throw ArgumentError('Invalid category');
  }
  Map<String,Object?> toMap()=>{'name':name,'icon':icon,'color':color};
}
Map<String,CategoryStyle> decodeCategoryStyles(String? raw){
  if(raw==null)return {};
  try{
    final rows=jsonDecode(raw) as List;
    return {for(final m in rows)m['name'] as String:CategoryStyle(m['name'] as String,m['icon'] as int,m['color'] as int)};
  }catch(_){return {};}
}
String encodeCategoryStyles(Map<String,CategoryStyle> styles)=>jsonEncode(styles.values.map((s)=>s.toMap()).toList());
Widget categoryBadge(CategoryStyle? c)=>CircleAvatar(backgroundColor:Color(c?.color??categoryColors.first),
  foregroundColor:Colors.white,child:Icon(categoryIcons[c?.icon??0]));
class CategoryStyleDialog extends StatefulWidget{
  final CategoryStyle? old;
  const CategoryStyleDialog({super.key,this.old});
  @override
  State<CategoryStyleDialog> createState()=>_CategoryStyleDialogState();
}
class _CategoryStyleDialogState extends State<CategoryStyleDialog>{
  late final name=TextEditingController(text:widget.old?.name??'');
  late int icon=widget.old?.icon??0,color=widget.old?.color??categoryColors.first;
  @override
  void dispose(){name.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>AlertDialog(title:const Text('تخصيص التصنيف'),
    content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:name,enabled:widget.old==null,maxLength:80,decoration:const InputDecoration(labelText:'اسم التصنيف')),
      const Text('الأيقونة'),Wrap(spacing:4,children:[for(var i=0;i<categoryIcons.length;i++)
        ChoiceChip(label:Icon(categoryIcons[i]),selected:icon==i,onSelected:(_)=>setState(()=>icon=i))]),
      const Text('اللون'),Wrap(spacing:4,children:[for(final c in categoryColors)
        ChoiceChip(label:CircleAvatar(radius:10,backgroundColor:Color(c)),selected:color==c,onSelected:(_)=>setState(()=>color=c))]),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),
      FilledButton(onPressed:(){if(name.text.trim().isNotEmpty)Navigator.pop(context,CategoryStyle(name.text.trim(),icon,color));},child:const Text('حفظ'))]);
}
