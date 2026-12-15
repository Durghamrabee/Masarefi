import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'finance.dart';
import 'store.dart';
import 'planning.dart';
import 'planning_page.dart';
import 'platform.dart';
import 'calendar_page.dart';
import 'extras.dart';
import 'extras_page.dart';
import 'foreign.dart';
import 'foreign_page.dart';
import 'safety.dart';
import 'review.dart';
import 'category_style.dart';
import 'dart:convert';

final appearance=ValueNotifier<(ThemeMode,Color)>((ThemeMode.system,const Color(0xff08473b)));

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Masarefi());
}
class Masarefi extends StatelessWidget {
  const Masarefi({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<(ThemeMode,Color)>(valueListenable:appearance,
    builder:(context,style,child)=>MaterialApp(
    title: 'مصاريفي', debugShowCheckedModeBanner: false,
    locale: const Locale('ar'), supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    themeMode:style.$1,
    theme: ThemeData(colorSchemeSeed: style.$2, useMaterial3: true),
    darkTheme: ThemeData(colorSchemeSeed: style.$2,
      brightness: Brightness.dark, useMaterial3: true),
    home: const Home(),
  ));
}

String kindLabel(EntryKind k) => switch(k) {
  EntryKind.income => 'إيداع', EntryKind.expense => 'صرف', EntryKind.transfer => 'تحويل'
};

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}
class _HomeState extends State<Home> with WidgetsBindingObserver {
  Store? store;
  Map<int,String> wallets = {};
  Set<int> archivedWallets={};
  Map<int,String> get activeWallets=>Map.fromEntries(wallets.entries.where((w)=>!archivedWallets.contains(w.key)));
  List<Entry> entries = [];
  List<Commitment> commitments=[];
  List<Payment> payments=[];
  Map<String,String> settings={};
  int page = 0;
  int planningSection=0;
  bool screenshotsAllowed=true;
  bool locked=true,lockEnabled=false,authenticating=false;
  DateTime? backgroundAt;
  String? lockError;
  bool loading = true, busy = false;
  bool handlingQuick=false;
  String autoStatus='';
  String? error;
  String month = baghdadToday().substring(0,7);
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    initialize();
  }
  @override
  void dispose(){WidgetsBinding.instance.removeObserver(this);super.dispose();}
  Future<void> initialize() async{
    try{
      lockEnabled=await NativeTools.lockEnabled();
      screenshotsAllowed=await NativeTools.screenshotsAllowed();
      if(!mounted)return;
      setState(()=>locked=lockEnabled);
      if(lockEnabled)await unlock();
      else await start();
    }catch(_){
      if(mounted)setState(()=>lockError='تعذّر التحقق من إعدادات قفل التطبيق');
    }
  }
  Future<void> unlock()async{
    if(authenticating)return;
    setState(()=>authenticating=true);
    try{
      final ok=await NativeTools.authenticate();
      if(!mounted)return;
      setState((){locked=!ok;lockError=ok?null:'لم يتم التحقق من قفل الهاتف';});
      if(ok && store==null)await start();
      else if(ok)await quickAction();
    }catch(_){if(mounted)setState(()=>lockError='تعذر التحقق');}
    finally{if(mounted)setState(()=>authenticating=false);}
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state){
    if(state==AppLifecycleState.resumed){WidgetsBinding.instance.addPostFrameCallback((_)=>quickAction());}
    if(state==AppLifecycleState.paused)backgroundAt=DateTime.now();
    if(state==AppLifecycleState.resumed && lockEnabled && !authenticating &&
       backgroundAt!=null && DateTime.now().difference(backgroundAt!).inSeconds>=30 && mounted){
      Navigator.of(context).popUntil((route)=>route.isFirst);
      setState(()=>locked=true);
    }
  }
  Future<void> changeLock(bool enabled)async{
    if(authenticating||busy)return;
    setState(()=>authenticating=true);
    try{
      if(!await NativeTools.secure() || !await NativeTools.authenticate()){
        if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('فعّل قفل الهاتف وأكّد هويتك أولاً')));
        return;
      }
      if(await NativeTools.setLock(enabled) && mounted)setState(()=>lockEnabled=enabled);
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر تغيير القفل')));}
    finally{if(mounted)setState(()=>authenticating=false);}
  }
  Future<void> changeScreenshots(bool enabled)async{
    if(busy)return;
    setState(()=>busy=true);
    try{
      if(!await NativeTools.setScreenshotsAllowed(enabled))throw StateError('Privacy setting failed');
      if(mounted)setState(()=>screenshotsAllowed=enabled);
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر تغيير إعداد لقطات الشاشة')));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> changeNotifications(bool enabled)async{
    if(busy)return;
    setState(()=>busy=true);
    try{
      final ok=await NativeTools.setNotifications(enabled);
      if(ok){await store!.setSetting('notifications',enabled?'on':'off');await refresh();}
      else if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('اسمح بالإشعارات من إعدادات الهاتف')));
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر ضبط التذكير')));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> changeAllocation()async{
    final values=await showDialog<List<int>>(context:context,builder:(_)=>AllocationDialog(values:allocationFrom(settings['allocation'])));
    if(values!=null&&mounted)await mutate(()=>store!.setSetting('allocation',values.join(',')));
  }
  Future<String?> backupPassword(bool confirm)async{
    return showDialog<String>(context:context,builder:(_)=>BackupPasswordDialog(confirm:confirm));
  }
  ForeignBook get foreign=>ForeignBook.decode(settings['fxBook']);
  Future<void> exchange(ForeignWallet w)async{
    if(busy||activeWallets.isEmpty)return;
    final x=await showDialog<ExchangeInput>(context:context,builder:(_)=>ExchangeDialog(foreign:w,wallets:activeWallets));
    if(x!=null&&mounted)await mutate(()=>store!.exchangeCurrency(x));
  }
  Iterable<Map> get exchanges=>settings.entries.where((e)=>e.key.startsWith('fxLink:')).map((e)=>jsonDecode(e.value) as Map);
  bool isExchangeEntry(int? id)=>id!=null&&exchanges.any((x)=>x['entry']==id||x['feeEntry']==id);
  Future<void> reverseExchange(int id)async{
    if(await confirm('إلغاء صرف العملة','سيعكس طرفي العملية والعمولة المسجلة. استخدمه فقط لتصحيح عملية أُدخلت بالخطأ.')&&mounted){
      await mutate(()=>store!.reverseExchange(id));
    }
  }
  Future<void> editForeign(String operation,[ForeignWallet? w])async{
    if(busy)return;
    final book=foreign;
    final value=await showDialog<ForeignWallet>(context:context,builder:(_)=>ForeignEditor(
      wallet:w,operation:operation,existing:book.wallets.map((x)=>x.code).toSet()));
    if(value!=null&&mounted)await mutate(()=>store!.saveForeign(book.withWallet(value),settings['fxBook']));
  }
  Future<void> importV5()async{
    if(busy)return;
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('ترحيل من البوت القديم'),
      content:const Text('يعمل في سجل فارغ فقط. ينقل الأرصدة والمستحقات المفتوحة وحجز الادخار. يبقى تاريخ العمليات السابق في ملف التصدير؛ احتفظ به ولا تسجل نفس الدفعة مرتين.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('اختيار ملف الترحيل'))]));
    if(ok!=true||!mounted)return;
    setState(()=>busy=true);
    try{
      final raw=await NativeTools.importBackup();
      if(raw==null)return;
      final data=migrateV5Snapshot(raw);
      await store!.restoreBackup(data,requireEmpty:true);
      await refresh();
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم ترحيل الأرصدة بعد مطابقتها')));
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر الترحيل؛ تحقق من الملف وأن السجل فارغ. لم يُستبدل السجل عند فشل التحقق.')));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> configureAutoBackup(bool enable)async{
    if(busy)return;
    final password=enable?await backupPassword(true):null;
    if((enable&&password==null)||!mounted)return;
    setState(()=>busy=true);
    try{
      final status=enable?await NativeTools.configureAutoBackup(await store!.exportBackup(),password!):await NativeTools.disableAutoBackup();
      if(mounted)setState(()=>autoStatus=status);
    }catch(_){if(mounted)setState(()=>autoStatus='تعذر إعداد النسخ التلقائي');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> backup(bool restore,{bool encrypted=false})async{
    if(busy)return;
    if(restore){
      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:const Text('استبدال جميع البيانات؟'),
        content:const Text('صدّر نسخة من بياناتك الحالية أولاً. الاستيراد يستبدل كل السجلات والمحافظ والالتزامات.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('استبدال'))]));
      if(ok!=true||!mounted)return;
    }
    setState(()=>busy=true);
    try{
      if(restore){
        final data=await NativeTools.importBackup();
        if(data==null)return;
        var plain=data;
        if(data.startsWith('MASAREFI-ENC-1:')){
          final password=await backupPassword(false);
          if(password==null)return;
          plain=await NativeTools.decryptBackup(data,password);
        }
        await store!.restoreBackup(plain);
        await refresh();
      }else{
        var data=await store!.exportBackup();
        if(encrypted){
          final password=await backupPassword(true);
          if(password==null)return;
          data=await NativeTools.encryptBackup(data,password);
        }
        if(!await NativeTools.exportBackup(data))return;
      }
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(restore?'تم استرجاع السجل':'تم تصدير النسخة')));
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر إكمال النسخ؛ تحقق من صيغة الملف.')));}
    finally{if(mounted)setState(()=>busy=false);}
  }

  Future<void> start() async {
    try {
      store ??= await Store.open();
      await refresh();
      await quickAction();
    } catch (_) {
      if (mounted) setState(() { loading = false; error = 'تعذر فتح السجل المحلي. لا تحذف التطبيق؛ احتفظ ببياناتك وراجع النسخة الاحتياطية.'; });
    }
  }
  Future<void> quickAction()async{
    if(!mounted||locked||loading||busy||handlingQuick||wallets.isEmpty)return;
    handlingQuick=true;
    try{
      final action=await NativeTools.consumeQuickAction();
      if(!mounted||locked)return;
      if(action=='income'||action=='expense'){
        setState(()=>page=0);
        await edit(null,action=='income'?EntryKind.income:EntryKind.expense);
      }
    }catch(_){}finally{handlingQuick=false;}
  }
  Future<void> refresh() async {
    final w = await store!.wallets();
    final archived=await store!.archivedWallets();
    final e = await store!.entries();
    final c=await store!.commitments();
    final p=await store!.payments();
    final s=await store!.settings();
    if (mounted) {
      setState(() { wallets = w; archivedWallets=archived; if(filterWallet!=null&&!w.containsKey(filterWallet))filterWallet=null; entries = e; commitments=c; payments=p; settings=s; loading = false; error = null; });
      final theme=ThemeMode.values.where((x)=>x.name==s['theme']).firstOrNull??ThemeMode.system;
      final seed=int.tryParse(s['seed']??'')??0xff08473b;
      appearance.value=(theme,Color(seed));
      try{await NativeTools.updateWidget(s['widgetBalance']=='on'?money(balances(e,w.keys).values.fold<int>(0,(a,b)=>a+b)):null);}catch(_){}
      try{
        final today=baghdadToday();
        final items=dues(c,p,offsetDay(today,92),includeUndated:false).where((d)=>d.period.compareTo(today)>=0).map((d)=>
          {'id':'${d.commitment.id}:${d.period}','date':d.period,'name':d.commitment.name,'kind':commitmentLabel(d.commitment.kind)}).toList();
        await NativeTools.updateDueAlerts(jsonEncode(items));
      }catch(_){}
      try{
        final status=await NativeTools.autoBackup(await store!.exportBackup());
        if(mounted)setState(()=>autoStatus=status);
      }catch(_){if(mounted)setState(()=>autoStatus='تعذر النسخ التلقائي؛ صدّر نسخة يدوياً');}
    }
  }
  Future<void> mutate(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try { await action(); await refresh(); }
    catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّر إكمال العملية. تأكد من رصيد المصدر وصحة البيانات وراجع السجل.')));
    } finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> edit([Entry? old, EntryKind initial = EntryKind.expense,String purpose='normal']) async {
    if (busy || activeWallets.isEmpty) return;
    if(old!=null && (archivedWallets.contains(old.wallet)||archivedWallets.contains(old.destination))){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('أعد تفعيل المحفظة أولاً لتعديل الحركة')));return;
    }
    final e = await showDialog<Entry>(context: context,
      builder: (_) => EntryDialog(wallets: sortedActiveWallets, old: old, initial: initial,purpose:purpose,categories:categoryStyles.keys.toList()));
    if (e != null && mounted) await saveChecked(e);
  }
  Future<void> saveChecked(Entry e)async{
    var duplicate=false;
    if(busy)return;
    setState(()=>busy=true);
    try{await store!.save(e);await refresh();}
    on DuplicateEntry{duplicate=true;}
    catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر حفظ الحركة؛ راجع الرصيد والبيانات')));}
    finally{if(mounted)setState(()=>busy=false);}
    if(duplicate&&mounted){
      final ok=await confirm('حركة مشابهة موجودة','المبلغ والتاريخ والمحفظة والوصف متطابقة. هل هذه حركة مستقلة فعلاً؟');
      if(ok&&mounted)await mutate(()=>store!.save(e,allowDuplicate:true));
    }
  }
  Future<bool> confirm(String title,String body)async=>await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
    title:Text(title),content:Text(body),actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
      FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('تأكيد'))]))??false;
  Future<void> renameWallet(int id,String name)async{
    if(busy||locked)return;
    final v=await showDialog<String>(context:context,builder:(_)=>WalletNameDialog(
      name:name,existingNames:wallets.entries.where((w)=>w.key!=id).map((w)=>w.value).toSet()));
    if(v!=null&&v!=name&&mounted&&!locked)await mutate(()=>store!.renameWallet(id,v));
  }
  Future<void> toggleWallet(int id)async{
    final archive=!archivedWallets.contains(id);
    if(archive&&!await confirm('أرشفة المحفظة','يشترط أن يكون الرصيد صفراً. تبقى جميع الحركات السابقة محفوظة.'))return;
    if(mounted)await mutate(()=>store!.archiveWallet(id,archive));
  }
  Future<void> showAudit()async{
    final rows=await store!.audit();
    if(!mounted)return;
    await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('سجل التدقيق — آخر 200 حدث'),
      content:SizedBox(width:420,height:480,child:ListView(children:[
        for(final row in rows)ExpansionTile(
          title:Text('${auditEntity(row["entity"])} · ${auditAction(row["action"])}'),
          subtitle:Text('${row["at"]} بالتوقيت العالمي · رقم ${row["row_key"]}'),
          children:[if(row['before_data']!=null)SelectableText(auditDetails(row['before_data'] as String)),
            if(row['after_data']!=null)SelectableText(auditDetails(row['after_data'] as String))]),
        if(rows.isEmpty)const Text('لا توجد تعديلات مسجلة منذ التحديث.'),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إغلاق'))]));
  }
  Future<void> checkLedger()async{
    try{
      final issues=await store!.checkLedger();
      if(!mounted)return;
      await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('فحص سلامة السجل'),
        content:SingleChildScrollView(child:Text(issues.isEmpty?'لم تظهر مشاكل في الفحوص المنفذة.':issues.join('\n\n'))),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إغلاق'))]));
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر فحص قاعدة البيانات')));}
  }
  Map<String,CategoryStyle> get categoryStyles=>decodeCategoryStyles(settings['categoryStyles']);
  Future<void> editCategory([String? current])async{
    final styles=categoryStyles;
    final result=await showDialog<CategoryStyle>(context:context,builder:(_)=>CategoryStyleDialog(old:current==null?null:styles[current]));
    if(result==null||!mounted)return;
    styles[result.name]=result;
    await mutate(()=>store!.setSetting('categoryStyles',encodeCategoryStyles(styles)));
  }
  Future<void> removeCategory(String name)async{
    if(!await confirm('حذف تخصيص التصنيف','تُحذف الأيقونة واللون فقط؛ تبقى جميع الحركات والتصنيفات المحاسبية السابقة.'))return;
    final styles=categoryStyles..remove(name);
    if(mounted)await mutate(()=>store!.setSetting('categoryStyles',encodeCategoryStyles(styles)));
  }
  Set<int> favorites(String key)=>((settings[key]??'').split(',').map(int.tryParse).whereType<int>()).toSet();
  Future<void> toggleFavorite(String key,int id)async{
    final values=favorites(key);
    if(!values.add(id))values.remove(id);
    await mutate(()=>store!.setSetting(key,values.join(',')));
  }
  Map<int,String> get sortedActiveWallets=>Map.fromEntries(activeWallets.entries.toList()..sort((a,b){
    final pins=favorites('favoriteWallets');
    final rank=(pins.contains(b.key)?1:0)-(pins.contains(a.key)?1:0);
    return rank==0?a.key.compareTo(b.key):rank;
  }));
  Future<void> dashboardSettings()async{
    final order=homeOrder(settings['homeOrder']);
    final result=await showDialog<List<String>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(context,update)=>AlertDialog(
      title:const Text('ترتيب الصفحة الرئيسية'),content:SizedBox(width:380,height:420,child:ListView(children:[
        for(var i=0;i<order.length;i++)ListTile(title:Text(sectionNames[order[i]]!),trailing:Wrap(children:[
          IconButton(tooltip:'للأعلى',onPressed:i==0?null:()=>update((){final k=order.removeAt(i);order.insert(i-1,k);}),icon:const Icon(Icons.arrow_upward)),
          IconButton(tooltip:'للأسفل',onPressed:i==order.length-1?null:()=>update((){final k=order.removeAt(i);order.insert(i+1,k);}),icon:const Icon(Icons.arrow_downward)),
        ])),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,order),child:const Text('حفظ'))])));
    if(result!=null&&mounted)await mutate(()=>store!.setSetting('homeOrder',result.join(',')));
  }
  Future<void> searchAll()async{
    var q='';
    await showDialog<void>(context:context,builder:(ctx)=>StatefulBuilder(builder:(context,update){
      final results=<Widget>[];
      void item(String title,String detail,int target,{int section=0}){
        if(!matchesSearch('$title $detail',q))return;
        results.add(ListTile(title:Text(title),subtitle:Text(detail),onTap:(){Navigator.pop(ctx);setState((){page=target;if(target==4)planningSection=section;});}));
      }
      if(q.trim().isNotEmpty){
        for(final e in entries.where((e)=>!e.deleted)){
          if(matchesSearch('${e.description} ${e.category} ${e.day} ${e.amount} ${wallets[e.wallet]}',q)){
            results.add(ListTile(title:Text(e.description),subtitle:Text('${e.day} · ${money(e.amount)} · ${wallets[e.wallet]??"—"}'),
              onTap:(){Navigator.pop(ctx);setState((){query=e.description;filterWallet=null;page=1;});}));
          }
          if(results.length>=80)break;
        }
        for(final w in wallets.entries)item(w.value,'محفظة',2);
        for(final c in commitments)item(c.name,'${commitmentLabel(c.kind)} · ${money(c.amount)}',4,section:commitmentSection(c.kind));
        for(final g in extras.goals)item(g.name,'هدف ادخار · ${money(g.target)}',4,section:4);
        for(final t in extras.templates)item(t.name,'عملية متكررة · ${money(t.amount)}',1);
        for(final b in extras.budgets.entries)item(b.key,'ميزانية · ${money(b.value)}',3);
        for(final w in foreign.wallets)item(currencyNames[w.code]!,'عملة أجنبية · ${minorText(w.balance)}',2);
      }
      return AlertDialog(title:const Text('البحث الشامل'),content:SizedBox(width:420,height:460,child:Column(children:[
        TextField(autofocus:true,decoration:const InputDecoration(labelText:'ابحث في السجل والمحافظ والالتزامات'),onChanged:(v)=>update(()=>q=v)),
        Expanded(child:ListView(children:q.trim().isEmpty?[const Text('اكتب كلمة أو مبلغاً للبحث')]:results.isEmpty?[const Text('لا توجد نتائج')]:results.take(100).toList())),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إغلاق'))]);
    }));
  }
  Future<void> reviewSelectedMonth()async{
    if(!await confirm('اعتماد مراجعة الشهر','يُحفظ ملخص الشهر والحركات الحالية للمقارنة. لا يمنع تعديل الأخطاء؛ سيظهر تنبيه عند أي تغيير لاحق.'))return;
    if(mounted)await mutate(()=>store!.reviewMonth(month));
  }
  Widget monthReviewCard(){
    final raw=settings['monthReview:$month'];
    final current=MonthReview.capture(entries,month);
    final saved=raw==null?null:MonthReview.decode(raw);
    final changed=saved!=null&&!saved.same(current);
    return Card(child:ListTile(title:const Text('مراجعة الشهر المالي'),
      subtitle:Text(saved==null?'لم تعتمد المراجعة بعد · ${current.count} حركة':changed?'تغير السجل منذ المراجعة؛ أعد مطابقته':'مطابق لآخر مراجعة معتمدة'),
      trailing:TextButton(onPressed:busy||month.compareTo(baghdadToday().substring(0,7))>=0?null:reviewSelectedMonth,child:Text(saved==null?'اعتماد':'إعادة مراجعة'))));
  }
  void guide() {
    showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('دليل مصاريفي'),content:const SingleChildScrollView(child:Text(
      '١. أضف محافظك وأرصدتها الافتتاحية مرة واحدة.\n\n٢. سجّل الإيداع والصرف؛ التحويل الداخلي لا يعد دخلاً أو صرفاً باستثناء العمولة.\n\n٣. سجّل الديون والاشتراكات ثم الدفعات من شاشة التخطيط لتجنب التكرار.\n\n٤. الادخار حجز محاسبي من الرصيد وليس تحويلاً بنكياً.\n\n٥. طابق الأرصدة شهرياً واعتمد المراجعة.\n\n٦. احتفظ بنسخة احتياطية مشفرة خارج الهاتف ولا تفقد كلمة مرورها.\n\n٧. إيقاف الاشتراك هنا لا يلغيه لدى مزود الخدمة.\n\n٨. أسعار الصرف يدوية؛ قيمة العملات الأجنبية لا تدخل المتاح بالدينار. صافي الثروة تقديري لا يحتسب الاشتراكات المستقبلية كديون.\n\n٩. استخدم وصف «نوع / مشروع» أو «تكلفة اسم المشروع» لتجميع صافي المشاريع.\n\n١٠. السماح بلقطات الشاشة قد يظهر السجل في الصور وتطبيقات التسجيل ومعاينة التطبيقات الأخيرة. يمكنك إيقافه من الخصوصية. لا تشارك بياناتك أو النسخ غير المشفرة.')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إغلاق'))]));
  }
  ExtraState get extras=>ExtraState.decode(settings['extras']);
  String query='';
  int? filterWallet;
  Future<void> editGoal([SavingGoal? old])async{
    if(busy)return;
    final g=await showDialog<SavingGoal>(context:context,builder:(_)=>GoalEditor(old:old));
    if(g!=null&&mounted)await mutate(()=>store!.saveExtras(extras.withGoal(g),settings['extras']));
  }
  Future<void> moveSaving(SavingGoal g,bool withdraw)async{
    if(busy)return;
    final v=await showDialog<String>(context:context,builder:(_)=>SettingsInput(
      title:withdraw?'سحب من الادخار':'حجز مبلغ للادخار',value:'',hint:'المبلغ بالدينار'));
    final n=v==null?null:parseAmount(v);
    if(n==null||!mounted)return;
    if(withdraw&&n>g.saved){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('المبلغ أكبر من المدخر')));return;}
    await mutate(()async{
      final state=extras;
      final current=state.goals.singleWhere((x)=>x.id==g.id);
      final manual=int.tryParse(settings['reserve']??'0')??0;
      final total=balances(entries,wallets.keys).values.fold<int>(0,(s,v)=>s+v);
      if(!withdraw && n+state.reserved+manual>total)throw StateError('Insufficient cash for reserve');
      await store!.saveExtras(state.withGoal(current.move(withdraw?-n:n,baghdadToday())),settings['extras']);
    });
  }
  Future<void> editAsset()async{
    if(busy)return;
    final result=await showDialog<(String,int)>(context:context,builder:(_)=>const BudgetEditor(asset:true));
    if(result!=null&&mounted)await mutate(()=>store!.saveExtras(extras.withAsset(result.$1,result.$2),settings['extras']));
  }
  Future<void> templateFrom(Entry e)async{
    final t=Recurring(DateTime.now().microsecondsSinceEpoch.toString(),e.description,e.amount,e.wallet,e.kind,e.category);
    await mutate(()=>store!.saveExtras(extras.withTemplate(t),settings['extras']));
  }
  Future<void> postTemplate(Recurring t)async{
    if(busy || !activeWallets.containsKey(t.wallet))return;
    final entry=await showDialog<Entry>(context:context,builder:(_)=>EntryDialog(wallets:sortedActiveWallets,old:t.entry(baghdadToday()),initial:t.kind,categories:categoryStyles.keys.toList()));
    if(entry!=null&&mounted)await saveChecked(entry);
  }
  Future<void> receipt(Entry e)async{
    if(busy||e.id==null)return;
    final key='receipt:${e.id}';
    final current=settings[key];
    if(current!=null){
      final action=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const Text('المرفق'),
        content:SingleChildScrollView(child:Image.memory(base64Decode(current),errorBuilder:(context,error,stackTrace)=>const Text('الصورة غير قابلة للعرض'))),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,'remove'),child:const Text('حذف المرفق')),
          TextButton(onPressed:()=>Navigator.pop(ctx,'replace'),child:const Text('استبدال')),
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إغلاق'))]));
      if(action=='remove'){await mutate(()=>store!.removeSetting(key));return;}
      if(action!='replace'||!mounted)return;
    }
    setState(()=>busy=true);
    try{
      final image=await NativeTools.pickReceipt();
      if(image!=null){await store!.setSetting(key,image);await refresh();}
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر فتح الصورة؛ الحد ٢ ميغابايت')));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> exportReport(String format)async{
    if(busy)return;
    setState(()=>busy=true);
    try{
      final rows=<List<Object?>>[
        ['التاريخ','الوصف','التصنيف','المحفظة','إلى محفظة','نوع الحركة','المبلغ بالدينار','العمولة بالدينار'],
        for(final e in entries.where((e)=>!e.deleted&&e.day.startsWith(month)))
          [e.day,e.description,categoryOf(e),wallets[e.wallet]??'',wallets[e.destination]??'',
            e.purpose=='normal'?kindLabel(e.kind):e.purpose=='opening'?'رصيد افتتاحي':'تسوية',e.amount,e.fee],
        ['إجمالي الدخل','','','','','',totalFor(entries,EntryKind.income,month),0],
        ['إجمالي الصرف','','','','','',totalFor(entries,EntryKind.expense,month),0],
      ];
      final ok=await NativeTools.exportReport(format,month,rows);
      if(ok&&mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم تصدير التقرير')));
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر تصدير التقرير')));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> editBudget()async{
    if(busy)return;
    final result=await showDialog<(String,int)>(context:context,builder:(_)=>const BudgetEditor());
    if(result!=null&&mounted)await mutate(()=>store!.saveExtras(extras.withBudget(result.$1,result.$2),settings['extras']));
  }
  Widget savingCard(SavingGoal g)=>Card(child:ExpansionTile(key:ValueKey('goal:${g.id}'),leading:Icon(Icons.savings_outlined,color:Theme.of(context).colorScheme.primary),title:Text(g.name),
    subtitle:Text('${money(g.saved)} / ${money(g.target)}'),
    children:[
      LinearProgressIndicator(value:(g.saved/g.target).clamp(0.0,1.0).toDouble()),
      if(g.due!=null)ListTile(title:Text('الموعد: ${g.due}'),subtitle:Text('المطلوب يومياً: ${money(g.dailyNeeded(baghdadToday()))}')),
      Wrap(spacing:8,children:[
        TextButton(onPressed:busy?null:()=>editGoal(g),child:const Text('تعديل')),
        TextButton(onPressed:busy||g.saved!=0?null:()=>mutate(()=>store!.saveExtras(extras.withGoal(g.archive(true)),settings['extras'])),child:const Text('أرشفة')),
        TextButton(style:TextButton.styleFrom(foregroundColor:Theme.of(context).colorScheme.error),
          onPressed:busy?null:()=>deleteGoal(g),child:const Text('حذف نهائي')),
        FilledButton(onPressed:busy?null:()=>moveSaving(g,false),child:const Text('ادخار')),
        OutlinedButton(onPressed:busy||g.saved==0?null:()=>moveSaving(g,true),child:const Text('سحب')),
      ]),
      for(final mv in g.moves.reversed)ListTile(title:Text('${mv.amount>0?'حجز':'سحب'} ${money(mv.amount.abs())}'),subtitle:Text(mv.day)),
    ]));
  Future<void> addWallet() async {
    if(busy||locked)return;
    final name=await showDialog<String>(context:context,builder:(_)=>WalletNameDialog(existingNames:wallets.values.toSet()));
    if(name!=null&&mounted&&!locked)await mutate(()=>store!.addWallet(name));
  }
  Future<void> toggle(Entry e) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(e.deleted ? 'استرجاع الحركة؟' : 'حذف الحركة؟'),
      content: const Text('راح يتحدث رصيد المحفظة تلقائياً.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('تأكيد'))],
    ));
    if (ok == true && mounted) await mutate(() => store!.setDeleted(e.id!, !e.deleted));
  }
  Widget entryTile(Entry e) => ListTile(
    leading: Icon(e.kind == EntryKind.transfer ? Icons.swap_horiz :
      e.kind == EntryKind.income ? Icons.south_west : Icons.north_east),
    title: Text(e.description),
    subtitle: Text('${e.day} · ${wallets[e.wallet] ?? "—"}${e.destination == null ? "" : " ← ${wallets[e.destination] ?? "—"}"}${e.fee>0?" · عمولة ${money(e.fee)}":""}${e.category.isEmpty?"":" · ${e.category}"}'),
    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
      Text('${e.kind == EntryKind.expense ? "−" : e.kind == EntryKind.income ? "+" : ""}${money(e.amount)}'),
      if(isExchangeEntry(e.id)) const Tooltip(message:'حركة مرتبطة بصرف عملة',child:Icon(Icons.currency_exchange))
      else if(historicPayment(e.id)!=null) const Tooltip(message:'دفعة سابقة محفوظة بعد حذف الالتزام',child:Icon(Icons.history))
      else if(payments.any((p)=>p.entry==e.id)) const Tooltip(message:'دفعة مرتبطة بالتزام',child:Icon(Icons.link))
      else PopupMenuButton<String>(enabled: !busy, onSelected: (v) {
        if(v=='favorite'){toggleFavorite('favoriteEntries',e.id!);} else if (v == 'edit') { edit(e); } else if(v=='template'){templateFrom(e);} else if(v=='receipt'){receipt(e);} else { toggle(e); }
      }, itemBuilder: (_) => [
        if (!e.deleted) PopupMenuItem(value:'favorite', child: Text(favorites('favoriteEntries').contains(e.id)?'إزالة من المفضلة':'تثبيت في المفضلة')),
        if (!e.deleted) const PopupMenuItem(value:'edit', child: Text('تعديل')),
        if(!e.deleted&&e.purpose=='normal'&&e.kind!=EntryKind.transfer)const PopupMenuItem(value:'template',child:Text('حفظ كعملية متكررة')),
        if(!e.deleted)const PopupMenuItem(value:'receipt',child:Text('صورة الوصل')),
        PopupMenuItem(value:'toggle', child: Text(e.deleted ? 'استرجاع' : 'حذف')),
      ]),
    ]),
  );
  Future<void> addCommitment([Commitment? old,CommitmentKind initial=CommitmentKind.payable]) async {
    final c=await showDialog<Commitment>(context:context,builder:(_)=>CommitmentDialog(old:old,initial:initial,hasPayments:old!=null&&payments.any((p)=>p.commitment==old.id)));
    if(c!=null && mounted) await mutate(()=>old==null?store!.addCommitment(c):store!.editCommitment(old.id!,c));
  }
  bool stoppedCommitment(Commitment c)=>settings['stoppedCommitment:${c.id}']=='on';
  Future<void> changeCommitmentState(Commitment c,String state)async{
    if(state=='stopped'&&!await confirm('إيقاف الاشتراك','يتوقف احتسابه في الخطة والتنبيهات داخل التطبيق، ولا يلغي التجديد عند مزود الخدمة.'))return;
    if(state=='archived'&&!await confirm('نقل الالتزام إلى الأرشيف','يختفي من القائمة الرئيسية ويتوقف احتسابه في الخطة والتنبيهات. تبقى الدفعات السابقة محفوظة.'))return;
    if(state=='active'&&c.archived&&!await confirm('إعادة تفعيل الالتزام','قد تظهر استحقاقات سابقة غير مسددة. راجع موعد الاستحقاق.'))return;
    if(mounted)await mutate(()=>store!.setCommitmentState(c.id!,state));
  }
  Future<void> deleteCommitment(Commitment c)async{
    final name=commitmentLabel(c.kind);
    if(!await confirm('حذف نهائي: ${c.name}','سيُحذف $name من القائمة والأرشيف ولن يمكن استعادته من داخل التطبيق. تُحفظ الدفعات السابقة وأثرها في الرصيد وسجل التدقيق. هذا لا يلغي اشتراكاً لدى مزود الخدمة أو يسقط ديناً حقيقياً.'))return;
    if(mounted)await mutate(()=>store!.deleteCommitment(c.id!));
  }
  Future<void> deleteGoal(SavingGoal g)async{
    if(g.saved!=0){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('اسحب المبلغ المحجوز من الهدف أولاً قبل حذفه')));
      return;
    }
    if(!await confirm('حذف هدف الادخار نهائياً','سيُحذف هدف «${g.name}» من القائمة والأرشيف. يبقى أثره في سجل التدقيق ولن يتغير رصيد المحافظ.'))return;
    if(mounted)await mutate(()=>store!.deleteSavingGoal(g.id,settings['extras']));
  }
  Map? historicPayment(int? id){
    if(id==null)return null;
    final raw=settings['historicPayment:$id'];
    return raw==null?null:jsonDecode(raw) as Map;
  }
  Future<void> payCommitment(Commitment c,String period) async{
    if(activeWallets.isEmpty)return;
    final p=await showDialog<PaymentInput>(context:context,builder:(_)=>PaymentDialog(
      wallets:activeWallets,max:remaining(c,payments,period),outgoing:c.outgoing));
    if(p!=null && mounted)await mutate(()=>store!.pay(c.id!,period,p.amount,p.wallet,baghdadToday()));
  }
  Future<void> changeReserve(String key,String label)async{
    final v=await showDialog<String>(context:context,builder:(_)=>SettingsInput(
      title:label,value:settings[key]??'0',hint:'المبلغ بالدينار؛ صفر للإلغاء'));
    if(v==null || !mounted)return;
    final n=v=='0'?0:parseAmount(v);
    if(n==null){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('مبلغ غير صالح')));return;}
    await mutate(()=>store!.setSetting(key,n.toString()));
  }
  Future<void> reverse(Payment p)async{
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('إلغاء تسجيل الدفعة؟'),content:const Text('يرجع المبلغ إلى حالة غير مسددة ويُعكس أثره في المحفظة.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('تأكيد'))]));
    if(ok==true && mounted)await mutate(()=>store!.reversePayment(p.entry));
  }
  int commitmentSection(CommitmentKind kind)=>switch(kind){
    CommitmentKind.subscription=>1,CommitmentKind.payable||CommitmentKind.receivable=>2,CommitmentKind.fee=>3,
  };
  Widget sectionHeader(String title,IconData icon,VoidCallback add)=>ListTile(
    contentPadding:EdgeInsets.zero,leading:Icon(icon,color:Theme.of(context).colorScheme.primary),
    title:Text(title,style:Theme.of(context).textTheme.titleLarge),
    trailing:IconButton.filledTonal(tooltip:'إضافة',onPressed:busy?null:add,icon:const Icon(Icons.add)));
  List<Widget> commitmentGroup(CommitmentKind kind){
    final group=commitments.where((c)=>c.kind==kind).toList();
    final visible=group.where((c)=>!c.archived||stoppedCommitment(c)).toList();
    final archive=group.where((c)=>c.archived&&!stoppedCommitment(c)).toList();
    return [
      if(visible.isEmpty)const Padding(padding:EdgeInsets.symmetric(vertical:8),child:Text('لا توجد سجلات')),
      for(final c in visible)commitmentCard(c),
      if(archive.isNotEmpty)ExpansionTile(leading:const Icon(Icons.archive_outlined),title:const Text('الأرشيف'),children:[for(final c in archive)commitmentCard(c)]),
    ];
  }
  Widget commitmentCard(Commitment c){
    final period=nextPeriod(c,payments);
    final left=period==null?0:remaining(c,payments,period);
    final history=payments.where((p)=>p.commitment==c.id && !p.deleted);
    return Card(child:ExpansionTile(key:ValueKey('commitment:${c.id}'),leading:Icon(commitmentIcon(c.kind),color:Theme.of(context).colorScheme.primary),title:Text(c.name),subtitle:Text(
      '${commitmentLabel(c.kind)} · ${stoppedCommitment(c)?"متوقف":c.archived?"مؤرشف":period==null?"مسدد":money(left)}'),
      children:[
        ListTile(title:Text('القيمة الأصلية: ${money(c.amount)}'),subtitle:Text(period==null?'مكتمل':period.isEmpty?'بدون موعد':'الاستحقاق: $period')),
        if(c.kind==CommitmentKind.subscription) ListTile(title:Text('التكرار: ${c.repeat==Repeat.monthly?"شهري":"سنوي"}')),
        if(!c.archived && period!=null) FilledButton(onPressed:busy?null:()=>payCommitment(c,period),child:Text(c.outgoing?'تسديد':'قبض')),
        for(final p in history) ListTile(title:Text('دفعة ${money(p.amount)}'),subtitle:Text(p.period.isEmpty?'بدون موعد':p.period),
          trailing:TextButton(onPressed:busy?null:()=>reverse(p),child:const Text('إلغاء الدفعة'))),
        if(!c.archived)TextButton(onPressed:busy?null:()=>addCommitment(c),child:const Text('تعديل الالتزام')),
        if(c.kind==CommitmentKind.subscription&&!c.archived)
          OutlinedButton(onPressed:busy?null:()=>changeCommitmentState(c,'stopped'),child:const Text('إيقاف الاشتراك')),
        if(c.archived)TextButton(onPressed:busy?null:()=>changeCommitmentState(c,'active'),
          child:Text(stoppedCommitment(c)?'إعادة تفعيل الاشتراك':'استعادة الالتزام')),
        if(!c.archived||stoppedCommitment(c))TextButton(onPressed:busy?null:()=>changeCommitmentState(c,'archived'),
          child:const Text('نقل إلى الأرشيف')),
        TextButton(style:TextButton.styleFrom(foregroundColor:Theme.of(context).colorScheme.error),
          onPressed:busy?null:()=>deleteCommitment(c),child:const Text('حذف نهائي')),
      ]));
  }
  Widget summary(String label, int value, IconData icon) => Card(child: ListTile(
    leading: Icon(icon), title: Text(label), subtitle: Text(money(value),
      style: Theme.of(context).textTheme.titleLarge)));
  @override
  Widget build(BuildContext context) {
    if(locked)return Scaffold(body:Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(
      mainAxisSize:MainAxisSize.min,children:[
        const Icon(Icons.lock_outline,size:48),const Text('مصاريفي · السجل مقفل'),
        if(lockError!=null)Text(lockError!),
        FilledButton(onPressed:authenticating?null:(lockEnabled?unlock:initialize),child:const Text('فتح')),
      ]))));
    final bal = balances(entries, wallets.keys);
    final today=baghdadToday();
    final balance=bal.values.fold<int>(0,(a,b)=>a+b);
    final manualReserve=int.tryParse(settings['reserve']??'0')??0;
    final reserve=manualReserve+extras.reserved;
    final goal=int.tryParse(settings['goal']??'0')??0;
    final plan=makePlan(balance,reserve,commitments,payments,today,includeUndated:settings['undated']!='off');
    final upcoming=dues(commitments,payments,dateKey(DateTime.parse(today+'T00:00:00Z').add(const Duration(days:29))));
    final alertUntil=dateKey(DateTime.parse(today+'T00:00:00Z').add(const Duration(days:3)));
    final alerts=upcoming.where((d)=>d.period.isNotEmpty&&d.period.compareTo(alertUntil)<=0).toList();
    final excluded={...payments.map((p)=>p.entry),...settings.keys.where((k)=>k.startsWith('historicPayment:')).map((k)=>int.parse(k.substring('historicPayment:'.length)))};
    final week=expenseBetween(entries,offsetDay(today,-6),today,exclude:excluded);
    final prev=expenseBetween(entries,offsetDay(today,-13),offsetDay(today,-7),exclude:excluded);
    final spendingAlert=prev>0 && week*100>=prev*125 &&
      entries.where((e)=>!e.deleted && e.kind==EntryKind.expense && !excluded.contains(e.id)&&e.day.compareTo(offsetDay(today,-13))>=0&&e.day.compareTo(today)<=0)
        .map((e)=>e.day).toSet().length>=4;
    final allocations=allocationFrom(settings['allocation']);
    final active = entries.where((e) => !e.deleted).toList();
    final trash = entries.where((e) => e.deleted).toList();
    final monthly = active.where((e) => e.day.startsWith(month)).toList();
    final months = {baghdadToday().substring(0,7), month, ...active.map((e) => e.day.substring(0,7))}.toList()
      ..sort((a,b) => b.compareTo(a));
    final categories=spendingByCategory(entries,month);
    final jobs=<String,List<int>>{};
    for(final e in monthly){
      if(e.kind==EntryKind.transfer||e.purpose!='normal')continue;
      final linked=payments.where((p)=>p.entry==e.id).firstOrNull;
      final fee=linked==null?null:commitments.where((c)=>c.id==linked.commitment&&c.kind==CommitmentKind.fee).firstOrNull;
      final historic=historicPayment(e.id);
      if((linked!=null&&fee==null)||(historic!=null&&historic['kind']!='fee'))continue;
      final description=e.description.trim();
      final key=fee?.name??(historic?['name'] as String?)??(description.startsWith('تكلفة ')?description.substring(6).trim():description.contains(' / ')?description:null);
      if(key==null||key.isEmpty)continue;
      final pair=jobs.putIfAbsent(key,()=>[0,0]);
      pair[e.kind==EntryKind.income?0:1]+=e.amount;
    }
    final sorted = categories.entries.toList()..sort((a,b) => b.value.compareTo(a.value));
    return Scaffold(
      appBar: AppBar(title: const Text('مصاريفي'), actions: [
        if(lockEnabled)IconButton(onPressed:()=>setState(()=>locked=true),icon:const Icon(Icons.lock_outline),tooltip:'قفل'),
        IconButton(onPressed:busy?null:searchAll,icon:const Icon(Icons.search),tooltip:'بحث شامل'),
        IconButton(onPressed:()=>setState(()=>page=5),icon:const Icon(Icons.settings),tooltip:'الإعدادات'),
        if (busy) const Padding(padding: EdgeInsets.all(16), child: SizedBox(width: 20,height:20,child:CircularProgressIndicator(strokeWidth:2))),
      ]),
      body: loading ? const Center(child:CircularProgressIndicator()) : error != null
        ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(error!), TextButton(onPressed: start, child: const Text('إعادة المحاولة'))]))
        : SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
          if(page==5)...[
            Text('الأمان والنسخ الاحتياطي',style:Theme.of(context).textTheme.titleLarge),
            SwitchListTile(title:const Text('قفل بالبصمة أو رمز الهاتف'),subtitle:const Text('يُقفل بعد 30 ثانية في الخلفية'),value:lockEnabled,onChanged:busy||authenticating?null:changeLock),
            SwitchListTile(secondary:const Icon(Icons.notifications_outlined),title:const Text('التنبيهات المالية'),value:settings['notifications']=='on',onChanged:busy?null:changeNotifications),
            ListTile(leading:const Icon(Icons.enhanced_encryption),title:const Text('تصدير نسخة مشفرة بكلمة مرور'),
              onTap:busy?null:()=>backup(false,encrypted:true)),
            ListTile(leading:const Icon(Icons.cloud_upload_outlined),title:const Text('إعداد النسخ المشفر التلقائي'),
              subtitle:Text(autoStatus.isEmpty?'اختر ملفاً في Google Drive إن كان يدعم الكتابة المستمرة، أو مكاناً محلياً.':autoStatus),
              onTap:busy?null:()=>configureAutoBackup(true)),
            TextButton(onPressed:busy?null:()=>configureAutoBackup(false),child:const Text('إيقاف النسخ التلقائي')),
            ListTile(leading:const Icon(Icons.save_alt),title:const Text('تصدير نسخة غير مشفرة'),onTap:busy?null:()=>backup(false)),
            ListTile(leading:const Icon(Icons.restore),title:const Text('استعادة نسخة عادية أو مشفرة'),onTap:busy?null:()=>backup(true)),
            ListTile(leading:const Icon(Icons.move_to_inbox),title:const Text('ترحيل الأرصدة من البوت V5'),onTap:busy?null:importV5),
            ListTile(leading:const Icon(Icons.fact_check_outlined),title:const Text('فحص سلامة السجل'),onTap:busy?null:checkLedger),
            ListTile(leading:const Icon(Icons.history),title:const Text('سجل التدقيق'),onTap:busy?null:showAudit),
            ListTile(leading:const Icon(Icons.help_outline),title:const Text('دليل الاستخدام'),onTap:guide),
            ListTile(leading:const Icon(Icons.dashboard_customize),title:const Text('ترتيب الصفحة الرئيسية'),onTap:busy?null:dashboardSettings),
            const Divider(),Text('المظهر والخصوصية',style:Theme.of(context).textTheme.titleLarge),
            SwitchListTile(secondary:const Icon(Icons.screenshot),title:const Text('السماح بلقطات الشاشة'),value:screenshotsAllowed,onChanged:busy?null:changeScreenshots),
            ListTile(title:const Text('المظهر'),trailing:DropdownButton<ThemeMode>(value:appearance.value.$1,items:const [
              DropdownMenuItem(value:ThemeMode.system,child:Text('النظام')),
              DropdownMenuItem(value:ThemeMode.light,child:Text('فاتح')),
              DropdownMenuItem(value:ThemeMode.dark,child:Text('داكن')),
            ],onChanged:busy?null:(v){if(v!=null)mutate(()=>store!.setSetting('theme',v.name));})),
            Wrap(spacing:8,children:[for(final c in [0xff08473b,0xff284c8e,0xff67438f,0xff8b4a25])
              ChoiceChip(label:CircleAvatar(radius:11,backgroundColor:Color(c)),selected:appearance.value.$2==Color(c),
                onSelected:busy?null:(_)=>mutate(()=>store!.setSetting('seed',c.toString())))]),
            SwitchListTile(title:const Text('عرض الرصيد في أداة الشاشة الرئيسية'),
              value:settings['widgetBalance']=='on',onChanged:busy?null:(v)=>mutate(()=>store!.setSetting('widgetBalance',v?'on':'off'))),
          ],
          if(page==0)...[
            for(final section in homeOrder(settings['homeOrder']))...[
              if(section=='balance')...[
                summary('رصيدي بالدينار العراقي',balance,Icons.account_balance_wallet),
                if(foreign.wallets.isNotEmpty)summary('إجمالي الأرصدة مع تقييم العملات',balance+foreign.value,Icons.currency_exchange),
              ],
              if(section=='available')summary('المتاح للصرف بعد الحجز',plan.available,Icons.account_balance),
              if(section=='daily')summary('ميزانية يومية لـ 30 يوم',plan.daily,Icons.today),
              if(section=='alerts'&&(alerts.isNotEmpty||plan.available<0||spendingAlert))
                Card(child:ListTile(leading:const Icon(Icons.notifications_active),title:Text('${alerts.length} استحقاق قريب أو متأخر'),
                  subtitle:Text(plan.available<0?'عجز في المتاح للصرف':'راجع التقويم المالي'),onTap:()=>setState((){page=4;planningSection=0;}))),
              if(section=='actions')...[
                Row(children:[
                  Expanded(child:FilledButton.icon(onPressed:busy?null:()=>edit(),icon:const Icon(Icons.remove),label:const Text('صرف'))),
                  const SizedBox(width:8),
                  Expanded(child:FilledButton.tonalIcon(onPressed:busy?null:()=>edit(null,EntryKind.income),icon:const Icon(Icons.add),label:const Text('إيداع'))),
                ]),
                OutlinedButton.icon(onPressed:busy||activeWallets.length<2?null:()=>edit(null,EntryKind.transfer),icon:const Icon(Icons.swap_horiz),label:const Text('تحويل بين المحافظ')),
              ],
              if(section=='recent')...[
                const SizedBox(height:12),
                Text('آخر الحركات',style:Theme.of(context).textTheme.titleLarge),
                if(active.isEmpty)const Text('لا توجد حركات مسجلة بعد.'),
                ...active.take(8).map(entryTile),
              ],
              if(section=='favorites')...[
                Text('المفضلة',style:Theme.of(context).textTheme.titleLarge),
                for(final w in sortedActiveWallets.entries.where((w)=>favorites('favoriteWallets').contains(w.key)))
                  ListTile(leading:const Icon(Icons.star),title:Text(w.value),trailing:Text(money(bal[w.key]??0)),onTap:()=>setState(()=>page=2)),
                ...active.where((e)=>favorites('favoriteEntries').contains(e.id)).map(entryTile),
              ],
            ],
          ],
          if (page == 1) ...[
            Text('العمليات المتكررة',style:Theme.of(context).textTheme.titleMedium),
            for(final t in extras.templates)ListTile(title:Text(t.name),subtitle:Text(money(t.amount)),
              onTap:busy?null:()=>postTemplate(t),trailing:IconButton(icon:const Icon(Icons.delete_outline),tooltip:'حذف القالب',
                onPressed:busy?null:()=>mutate(()=>store!.saveExtras(extras.withoutTemplate(t.id),settings['extras'])))),
            Text('العمليات', style:Theme.of(context).textTheme.titleLarge),
            if (active.isEmpty) const Text('ماكو عمليات.'),
            if(query.isNotEmpty)TextButton(onPressed:()=>setState(()=>query=''),child:Text('إلغاء التصفية: $query')),
            TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search),labelText:'بحث بالوصف أو المبلغ أو التاريخ أو التصنيف'),
              onChanged:(v)=>setState(()=>query=v.trim())),
            DropdownButton<int?>(value:filterWallet, isExpanded:true,items:[
              const DropdownMenuItem<int?>(value:null,child:Text('كل المحافظ')),
              ...wallets.entries.map((w)=>DropdownMenuItem<int?>(value:w.key,child:Text(w.value)))],
              onChanged:(v)=>setState(()=>filterWallet=v)),
            ...active.where((e)=>(filterWallet==null||e.wallet==filterWallet||e.destination==filterWallet)&&
              matchesSearch('${e.description} ${e.amount} ${e.day} ${e.category}',query)).map(entryTile),
            const Divider(), Text('المحذوفات', style:Theme.of(context).textTheme.titleLarge),
            if (trash.isEmpty) const Text('فارغة'),
            ...trash.map(entryTile),
          ],
          if (page == 2) ...[
            for(final w in sortedActiveWallets.entries)Card(child:ListTile(
              leading:const Icon(Icons.wallet),title:Text(w.value),subtitle:Text(money(bal[w.key]??0)),
              trailing:PopupMenuButton<String>(onSelected:(v){if(v=='favorite'){toggleFavorite('favoriteWallets',w.key);}else if(v=='rename'){renameWallet(w.key,w.value);}else{toggleWallet(w.key);}},
                itemBuilder:(_)=>[PopupMenuItem(value:'favorite',child:Text(favorites('favoriteWallets').contains(w.key)?'إزالة من المفضلة':'تثبيت في المفضلة')),const PopupMenuItem(value:'rename',child:Text('تعديل الاسم')),const PopupMenuItem(value:'archive',child:Text('أرشفة'))]))),
            if(archivedWallets.isNotEmpty)ExpansionTile(title:const Text('المحافظ المؤرشفة'),children:[
              for(final w in wallets.entries.where((w)=>archivedWallets.contains(w.key)))ListTile(title:Text(w.value),
                subtitle:Text(money(bal[w.key]??0)),trailing:TextButton(onPressed:busy?null:()=>toggleWallet(w.key),child:const Text('استعادة'))),
            ]),
            OutlinedButton(onPressed:busy?null:()=>edit(null,EntryKind.income,'opening'),child:const Text('إدخال رصيد افتتاحي')),
            OutlinedButton(onPressed:busy?null:()=>edit(null,EntryKind.income,'adjustment'),child:const Text('تسوية الرصيد بالفرق (+ أو −)')),
            const Divider(),Text('العملات الأجنبية',style:Theme.of(context).textTheme.titleLarge),
            if(foreign.wallets.length<currencyNames.length)OutlinedButton.icon(onPressed:busy?null:()=>editForeign('new'),icon:const Icon(Icons.add),label:const Text('إضافة عملة')),
            for(final w in foreign.wallets)Card(child:ExpansionTile(
              title:Text(currencyNames[w.code]!),subtitle:Text('${minorText(w.balance)} · تقييم ${money(w.value)}'),
              children:[
                ListTile(title:const Text('سعر الصرف اليدوي'),trailing:Text(money(w.rate)),onTap:busy?null:()=>editForeign('rate',w)),
                Wrap(spacing:8,children:[
                  FilledButton(onPressed:busy?null:()=>editForeign('in',w),child:const Text('إيداع')),
                  OutlinedButton(onPressed:busy?null:()=>editForeign('out',w),child:const Text('صرف')),
                  OutlinedButton(onPressed:busy?null:()=>exchange(w),child:const Text('صرف مقابل الدينار')),
                ]),
                for(final move in w.moves.reversed)ListTile(title:Text(move.note),subtitle:Text('${move.day} · سعر ${money(move.rate)}'),trailing:Text(minorText(move.minor))),
              ])),
            if(exchanges.isNotEmpty)ExpansionTile(title:const Text('سجل صرف العملات'),children:[
              for(final x in exchanges)ListTile(title:Text('${currencyNames[x["code"]]} · ${minorText(x["minor"] as int)}'),
                subtitle:Text('${x["day"]} · ${money(x["dinars"] as int)} · عمولة ${money(x["fee"] as int)}'),
                trailing:x['reversed']==true?const Text('ملغاة'):TextButton(onPressed:busy?null:()=>reverseExchange(x['entry'] as int),child:const Text('إلغاء'))),
            ]),
            OutlinedButton.icon(onPressed:busy ? null : addWallet, icon:const Icon(Icons.add),label:const Text('محفظة جديدة')),
            FilledButton.icon(onPressed:busy || activeWallets.length < 2 ? null : () => edit(null,EntryKind.transfer),
              icon:const Icon(Icons.swap_horiz),label:const Text('تحويل بين المحافظ')),
          ],
          if (page == 3) ...[
            DropdownButton<String>(value:month, isExpanded:true, items:months.map((m) =>
              DropdownMenuItem(value:m,child:Text(m))).toList(), onChanged:(m){if(m!=null)setState(()=>month=m);}),
            summary('الدخل الشهري',totalFor(entries,EntryKind.income,month),Icons.trending_up),
            summary('الصرف الشهري',totalFor(entries,EntryKind.expense,month),Icons.trending_down),
            summary('صافي الشهر',totalFor(entries,EntryKind.income,month)-totalFor(entries,EntryKind.expense,month),Icons.insights),
            monthReviewCard(),
            ExpansionTile(title:const Text('مقارنة السنوات المسجلة'),children:[
              for(final year in ({...active.map((e)=>e.day.substring(0,4))}.toList()..sort((a,b)=>b.compareTo(a))))
                ListTile(title:Text(year),subtitle:Text('دخل ${money(totalFor(entries,EntryKind.income,year))} · صرف ${money(totalFor(entries,EntryKind.expense,year))}'),
                  trailing:Text(money(totalFor(entries,EntryKind.income,year)-totalFor(entries,EntryKind.expense,year)))),
              if(active.any((e)=>e.day.startsWith(today.substring(0,4))))const Text('السنة الحالية حتى اليوم'),
            ]),
            Text('الصرف حسب التصنيف',style:Theme.of(context).textTheme.titleLarge),
            ...sorted.map((e)=>ListTile(leading:categoryBadge(categoryStyles[e.key]),title:Text(e.key),trailing:Text(money(e.value)),
              subtitle:LinearProgressIndicator(value:e.value/totalFor(entries,EntryKind.expense,month)))),
            Wrap(spacing:8,children:[
              OutlinedButton.icon(onPressed:busy?null:()=>exportReport('pdf'),icon:const Icon(Icons.picture_as_pdf),label:const Text('تقرير PDF')),
              OutlinedButton.icon(onPressed:busy?null:()=>exportReport('xlsx'),icon:const Icon(Icons.table_chart),label:const Text('جدول Excel')),
            ]),
            const Divider(),ListTile(title:const Text('التصنيفات المخصصة'),trailing:const Icon(Icons.add),onTap:busy?null:()=>editCategory()),
            for(final c in categoryStyles.values)ListTile(leading:categoryBadge(c),title:Text(c.name),
              onTap:busy?null:()=>editCategory(c.name),trailing:IconButton(tooltip:'حذف التخصيص',onPressed:busy?null:()=>removeCategory(c.name),icon:const Icon(Icons.delete_outline))),
            const Divider(),ListTile(title:const Text('ميزانيات التصنيفات الشهرية'),trailing:const Icon(Icons.add),onTap:busy?null:editBudget),
            for(final budget in extras.budgets.entries)ListTile(title:Text(budget.key),
              subtitle:LinearProgressIndicator(value:((categories[budget.key]??0)/budget.value).clamp(0.0,1.0).toDouble()),
              trailing:Text('متبقي ${money(budget.value-(categories[budget.key]??0))}')),
            const Divider(), Text('مقارنة آخر 7 أيام',style:Theme.of(context).textTheme.titleLarge),
            summary('صرف آخر 7 أيام (بدون الدفعات المرتبطة)',week,Icons.date_range),
            summary('الأيام السبعة السابقة',prev,Icons.history),
            if(prev>0)Text('التغير: ${((week-prev)*100/prev).toStringAsFixed(1)}%'),
            if(spendingAlert)const Text('تنبيه: زيادة الصرف 25% أو أكثر.'),
            const Divider(),Text('صافي المشاريع',style:Theme.of(context).textTheme.titleLarge),
            for(final j in jobs.entries)ListTile(title:Text(j.key),
              subtitle:Text('دخل ${money(j.value[0])} · تكاليف ${money(j.value[1])}'),trailing:Text(money(j.value[0]-j.value[1]))),
            const Divider(),ListTile(title:const Text('توزيع الدخل (اقتراح)'),trailing:const Icon(Icons.edit),onTap:busy?null:changeAllocation),
            for(final item in [
              ('مصاريف',0),('توفير',1),('عمل',2),('طوارئ',3)
            ]) ListTile(title:Text(item.$1),trailing:Text(money(allocateIncome(
              totalFor(entries,EntryKind.income,month),allocations)[item.$2]))),
          ],
          if(page==4)...[
            Wrap(spacing:8,runSpacing:6,children:[
              for(final item in const [(0,'نظرة عامة',Icons.dashboard_outlined),(1,'الاشتراكات',Icons.subscriptions_outlined),(2,'الديون',Icons.handshake_outlined),(3,'المستحقات',Icons.work_outline),(4,'الادخار',Icons.savings_outlined)])
                ChoiceChip(avatar:Icon(item.$3,size:20),label:Text(item.$2),selected:planningSection==item.$1,
                  onSelected:(_)=>setState(()=>planningSection=item.$1)),
            ]),
            if(planningSection==1)...[
              sectionHeader('الاشتراكات',Icons.subscriptions_outlined,()=>addCommitment(null,CommitmentKind.subscription)),
              ...commitmentGroup(CommitmentKind.subscription),
            ],
            if(planningSection==2)...[
              sectionHeader('الديون التي عليّ',Icons.arrow_upward,()=>addCommitment(null,CommitmentKind.payable)),
              ...commitmentGroup(CommitmentKind.payable),
              sectionHeader('الديون التي لي',Icons.arrow_downward,()=>addCommitment(null,CommitmentKind.receivable)),
              ...commitmentGroup(CommitmentKind.receivable),
            ],
            if(planningSection==3)...[
              sectionHeader('مستحقات العمل',Icons.work_outline,()=>addCommitment(null,CommitmentKind.fee)),
              ...commitmentGroup(CommitmentKind.fee),
            ],
            if(planningSection==0)...[
            const Divider(),Text('خطة الثلاثين يوماً',style:Theme.of(context).textTheme.titleLarge),
            summary('الالتزامات المستحقة',plan.outstanding,Icons.event_note),
            summary('حجز الادخار',reserve,Icons.savings),
            summary('المتاح للصرف',plan.available,Icons.account_balance),
            summary('المبلغ اليومي',plan.daily,Icons.today),
            if(plan.available<0)Text('عجز بمبلغ ${money(-plan.available)}'),
            SwitchListTile(title:const Text('احتساب الديون بلا موعد'),value:settings['undated']!='off',
              onChanged:busy?null:(v)=>mutate(()=>store!.setSetting('undated',v?'on':'off'))),
            ],
            if(planningSection==4)...[
            ListTile(title:const Text('الحجز الإضافي'),trailing:Text(money(manualReserve)),onTap:busy?null:()=>changeReserve('reserve','حجز الادخار')),
            ListTile(title:const Text('هدف التوفير'),trailing:Text(money(goal)),onTap:busy?null:()=>changeReserve('goal','هدف التوفير')),
            if(goal>0)...[
              LinearProgressIndicator(value:(manualReserve/goal).clamp(0.0,1.0).toDouble()),
              Text('تم حجز ${(manualReserve/goal*100).toStringAsFixed(1)}% من الهدف (حجز محاسبي لا حركة نقدية).'),
            ],
            sectionHeader('أهداف الادخار',Icons.savings_outlined,()=>editGoal()),
            for(final g in extras.goals.where((g)=>!g.archived))savingCard(g),
            if(extras.goals.any((g)=>g.archived))ExpansionTile(title:const Text('أرشيف أهداف الادخار'),children:[
              for(final g in extras.goals.where((g)=>g.archived))ListTile(title:Text(g.name),trailing:Wrap(children:[
                TextButton(onPressed:busy?null:()=>mutate(()=>store!.saveExtras(extras.withGoal(g.archive(false)),settings['extras'])),child:const Text('استعادة')),
                TextButton(style:TextButton.styleFrom(foregroundColor:Theme.of(context).colorScheme.error),
                  onPressed:busy?null:()=>deleteGoal(g),child:const Text('حذف نهائي')),
              ])),
            ]),
            ],
            if(planningSection==0)...[
            Simulator(available:plan.available,balance:balance),
            const InstallmentCalculator(),
            const Divider(),ListTile(title:const Text('الأصول غير النقدية'),trailing:const Icon(Icons.add),onTap:busy?null:editAsset),
            for(final a in extras.assets.entries)ListTile(title:Text(a.key),trailing:Text(money(a.value))),
            summary('صافي الثروة التقديري',balance+foreign.value+extras.assets.values.fold<int>(0,(s,n)=>s+n)+
              commitments.where((c)=>!c.archived&&(c.kind==CommitmentKind.receivable||c.kind==CommitmentKind.fee))
                .fold<int>(0,(s,c)=>s+remaining(c,payments,periodAt(c,0)))-
              commitments.where((c)=>!c.archived&&c.kind==CommitmentKind.payable)
                .fold<int>(0,(s,c)=>s+remaining(c,payments,periodAt(c,0))),Icons.account_balance),
            ListTile(title:const Text('مؤشر السيولة'),subtitle:Text(plan.available<0?'عجز بعد الالتزامات والحجز':
              plan.daily==0?'المتاح محدود':'المتاح موجب بعد الالتزامات والحجز'),trailing:Text(money(plan.available))),
            Text('مصروفات متكررة في آخر 90 يوماً',style:Theme.of(context).textTheme.titleMedium),
            for(final item in repeatedExpenses(entries,offsetDay(today,-89),today))ListTile(title:Text(item.$1),
              subtitle:Text('${item.$3} أيام منفصلة'),trailing:Text(money(item.$2))),
            const Divider(),Text('التقويم الشهري',style:Theme.of(context).textTheme.titleLarge),
            FinanceCalendar(entries:entries,commitments:commitments,payments:payments),
            const Divider(),Text('التقويم المالي: حتى 30 يوماً',style:Theme.of(context).textTheme.titleLarge),
            for(final d in upcoming)ListTile(
              leading:Icon(d.commitment.outgoing?Icons.event_busy:Icons.event_available),
              title:Text(d.commitment.name),subtitle:Text(d.period.isEmpty?'بدون موعد':
                d.period.compareTo(today)<0?'${d.period} · متأخر':d.period),
              trailing:Text(money(d.amount))),
            const Divider(),Text('التنبيهات داخل التطبيق',style:Theme.of(context).textTheme.titleLarge),
            for(final d in alerts)ListTile(leading:const Icon(Icons.notifications),title:Text(d.commitment.name),
              subtitle:Text(d.period),trailing:Text(money(d.amount))),
            if(alerts.isEmpty)const Text('لا توجد تنبيهات'),
            if(spendingAlert)const Text('صرفك زاد 25% أو أكثر مقارنة بالأسبوع السابق.'),
            ],
          ],
        ])),
      bottomNavigationBar: NavigationBar(selectedIndex:page==5?0:page,onDestinationSelected:(n)=>setState(()=>page=n),destinations:const [
        NavigationDestination(icon:Icon(Icons.home_outlined),label:'الرئيسية'),
        NavigationDestination(icon:Icon(Icons.receipt_long),label:'العمليات'),
        NavigationDestination(icon:Icon(Icons.wallet_outlined),label:'المحافظ'),
        NavigationDestination(icon:Icon(Icons.bar_chart),label:'التقارير'),
        NavigationDestination(icon:Icon(Icons.event_note),label:'التخطيط'),
      ]),
    );
  }
}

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

String auditEntity(Object? key)=>switch(key){'wallets'=>'المحافظ','entries'=>'الحركات','commitments'=>'الالتزامات','payments'=>'الدفعات','settings'=>'الإعدادات والأهداف','goals'=>'أهداف الادخار',_=>'سجل'};
String auditAction(Object? key)=>switch(key){'INSERT'=>'إضافة','UPDATE'=>'تعديل','DELETE'=>'حذف',_=>'حدث'};
String auditDetails(String raw){
  final map=jsonDecode(raw) as Map;
  const labels={'id':'الرقم','name':'الاسم','kind':'النوع','amount':'المبلغ','wallet':'المحفظة','destination':'الوجهة','description':'الوصف','day':'التاريخ','deleted':'محذوف','category':'التصنيف','purpose':'الغرض','fee':'العمولة','due':'الموعد','repeat':'التكرار','archived':'مؤرشف','entry':'الحركة','commitment':'الالتزام','period':'الفترة','key':'المفتاح','target':'المستهدف','moves':'سجل الحجز والسحب'};
  const values={'income':'إيداع','expense':'صرف','transfer':'تحويل','normal':'عادي','opening':'افتتاحي','adjustment':'تسوية','payable':'دين عليّ','receivable':'دين إليّ','fee':'مستحق','subscription':'اشتراك','none':'بلا تكرار','monthly':'شهري','yearly':'سنوي'};
  return map.entries.map((e)=>'${labels[e.key]??e.key}: ${values[e.value]??e.value??"—"}').join('\n');
}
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
