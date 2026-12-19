import 'dart:convert';

String auditEntity(Object? key)=>switch(key){'wallets'=>'المحافظ','entries'=>'الحركات','commitments'=>'الالتزامات','payments'=>'الدفعات','settings'=>'الإعدادات والأهداف','goals'=>'أهداف الادخار',_=>'سجل'};
String auditAction(Object? key)=>switch(key){'INSERT'=>'إضافة','UPDATE'=>'تعديل','DELETE'=>'حذف',_=>'حدث'};
String auditDetails(String raw){
  final map=jsonDecode(raw) as Map;
  const labels={'id':'الرقم','name':'الاسم','kind':'النوع','amount':'المبلغ','wallet':'المحفظة','destination':'الوجهة','description':'الوصف','day':'التاريخ','deleted':'محذوف','category':'التصنيف','purpose':'الغرض','fee':'العمولة','due':'الموعد','repeat':'التكرار','archived':'مؤرشف','entry':'الحركة','commitment':'الالتزام','period':'الفترة','key':'المفتاح','target':'المستهدف','moves':'سجل الحجز والسحب'};
  const values={'income':'إيداع','expense':'صرف','transfer':'تحويل','normal':'عادي','opening':'افتتاحي','adjustment':'تسوية','payable':'دين عليّ','receivable':'دين إليّ','fee':'مستحق','subscription':'اشتراك','none':'بلا تكرار','monthly':'شهري','yearly':'سنوي'};
  return map.entries.map((e)=>'${labels[e.key]??e.key}: ${values[e.value]??e.value??"—"}').join('\n');
}
