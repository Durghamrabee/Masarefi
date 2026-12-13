// مصاريفي V2 | تحديث لمشروع Floosi-Mobile المرتبط مسبقاً.
// استبدل Code.gs كلّه في المشروع نفسه ثم شغّل setupV2 مرة واحدة.
// لا تضع التوكن هنا. يحتفظ المشروع بإعداداته وجدوله وحسابه المرتبط.
// وضع الرد السريع اختياري. راجع دليل التثبيت قبل تشغيل enableFast.
const TZ='Asia/Baghdad', BOOK='سجل فلوسي', EVENTS='حركات مصاريفي V2';
const HEAD=['تاريخ بغداد','الحركة بالدينار','الوصف','رقم الرسالة','رقم رسالة التراجع','وقت بغداد','التصنيف','رقم آخر تعديل'];
const EXTRA=['تاريخ بغداد','وقت بغداد','الإجراء','الاسم','المبلغ','الاستحقاق أو الشهر','رقم الرسالة'];
const MAIN=[['💰 رصيدي','📅 اليوم'],['📊 الشهر','📈 السنة'],['💳 الديون','🏦 التوفير'],['🧾 آخر العمليات','🎯 الميزانية'],['📉 الرسوم','🔍 بحث'],['⚙️ الإعدادات','📖 مساعدة']];
const OUT=[['🍔 طعام','🚕 نقل','⛽ بنزين'],['☕ كوفي','👕 ملابس','🎓 دراسة'],['📱 رصيد ونت','🛒 تسوق','💊 صحة'],['🏠 سكن','🧾 فواتير','🎮 ترفيه'],['✍️ سبب آخر','إلغاء']];
const IN=[['💼 راتب','🛠 عمل','🎁 هدية'],['💵 أرباح','✍️ سبب آخر','إلغاء']];
const HELP=['دز المبلغ بالدينار مثل ‎-5000 أو ‎+100000. بعدها اختار السبب أو اكتبه. تگدر تدز ‎-5000 غداء مباشرة.',
'«إلغاء» يوقف الطلب المعلّق، و«تراجع» يلغي آخر حركة نقدية إذا ما عندك طلب.',
'«رصيد» لصافي السنة. «اليوم»، «الشهر»، «السنة»، «شهر 2026-12»، «سنة 2027».',
'«آخر العمليات» يبيّن الأرقام للتعديل والحذف. «بحث بنزين» يبحث بمصاريف الشهر.',
'اختار الديون أو التوفير أو الميزانية حتى تظهر أمثلة.'].join('\n');
function props_(){return PropertiesService.getScriptProperties();}
function locked_(fn){
  const lock=LockService.getScriptLock();
  lock.waitLock(25000);
  try{return fn();} finally {lock.releaseLock();}
}
function config_(){
  const c=props_().getProperties();
  if(!c.bot || !c.owner || !c.book || !c.BOT_TOKEN || !c.BOT_TOKEN.startsWith(c.bot+':'))
    throw Error('افتح مشروع فلوسي المرتبط نفسه وتحقق من BOT_TOKEN والحساب المرتبط.');
  return c;
}
function api_(c,method,args,photo){
  const request={method:'post',muteHttpExceptions:true};
  if(photo) request.payload={chat_id:c.owner,caption:args.caption,photo:photo};
  else {request.contentType='application/json'; request.payload=JSON.stringify(args);}
  let result;
  try {
    result=JSON.parse(UrlFetchApp.fetch('https://api.telegram.org/bot'+c.BOT_TOKEN+'/'+method,request).getContentText());
  } catch(e){throw Error('تعذّر الاتصال بتليغرام.');}
  if(!result.ok) throw Error('Telegram '+method+' HTTP '+result.error_code);
  return result.result;
}
function send_(c,text,kb){
  return api_(c,'sendMessage',{chat_id:c.owner,text:text.slice(0,4000),
    reply_markup:{keyboard:kb||MAIN,resize_keyboard:true,is_persistent:true}});
}
function fmt_(date,pattern){return Utilities.formatDate(date,TZ,pattern);}
function stamp_(date){return fmt_(date,'yyyy-MM-dd HH:mm:ss');}
function day_(date){return fmt_(date,'yyyy-MM-dd');}
function header_(sheet,fields){
  sheet.setRightToLeft(true).setFrozenRows(1);
  sheet.getRange(1,1,1,fields.length).setValues([fields]).setBackground('#08473b').setFontColor('#ffffff').setFontWeight('bold');
  sheet.setColumnWidths(1,fields.length,145);
}
function trigger_(fast){
  const old=ScriptApp.getProjectTriggers().filter(t=>['pollFloosi','checkReports'].includes(t.getHandlerFunction()));
  ScriptApp.newTrigger(fast?'checkReports':'pollFloosi').timeBased().everyMinutes(fast?5:1).create();
  old.forEach(t=>ScriptApp.deleteTrigger(t));
}
function setupV2(){
  locked_(()=>{
    const c=config_(), p=props_();
    const me=api_(c,'getMe',{});
    if(String(me.id)!==c.bot) throw Error('البوت مختلف.');
    const hook=api_(c,'getWebhookInfo',{}).url;
    if(hook && (!c.hookKey || !hook.endsWith('?k='+c.hookKey))) throw Error('البوت مربوط بخدمة ثانية.');
    const book=SpreadsheetApp.openById(c.book), sheet=book.getSheetByName(BOOK);
    if(!sheet || sheet.getRange(1,1,1,5).getValues()[0].join('|')!==HEAD.slice(0,5).join('|'))
      throw Error('ما لكيت السجل الأصلي بعناوينه. ما تغيّر شي.');
    const cols=sheet.getLastColumn();
    if(cols>5 && (cols!==8 || sheet.getRange(1,1,1,8).getValues()[0].join('|')!==HEAD.join('|')))
      throw Error('أكو أعمدة مضافة بالسجل. راجعها قبل التحديث.');
    const extra=book.getSheetByName(EVENTS);
    if(extra && extra.getRange(1,1,1,7).getValues()[0].join('|')!==EXTRA.join('|'))
      throw Error('اسم ورقة الحركات مستخدم.');
    const copy='نسخة قبل تحديث V2';
    if(!c.version && !book.getSheetByName(copy)) sheet.copyTo(book).setName(copy);
    book.setSpreadsheetTimeZone(TZ);
    header_(sheet,HEAD);
    if(!extra) header_(book.insertSheet(EVENTS),EXTRA);
    SpreadsheetApp.flush();
    const now=new Date();
    p.setProperties({version:'2',installed:c.installed||stamp_(now),daily:c.daily||'on',mode:hook?'fast':'poll'});
    trigger_(!!hook);
    console.log('تم التحديث بتوقيت بغداد '+stamp_(now));
    send_(c,'✅ مصاريفي V2 جاهز\n🕒 '+stamp_(now)+' بتوقيت بغداد\n'+HELP);
  });
}
function enableFast(){
  locked_(()=>{
    const c=config_();
    if(c.version!=='2') throw Error('شغّل setupV2 أولاً.');
    const url=(c.WEB_APP_URL||ScriptApp.getService().getUrl()||'').trim();
    if(!/^https:\/\/script\.google\.com\/macros\/s\/[\w-]+\/exec$/.test(url)) throw Error('أضف رابط نشر هذا المشروع المنتهي بـ /exec إلى WEB_APP_URL.');
    const old=api_(c,'getWebhookInfo',{}).url;
    if(old && (!c.hookKey || !old.endsWith('?k='+c.hookKey))) throw Error('يوجد Webhook آخر.');
    const key=Utilities.getUuid().replace(/-/g,'')+Utilities.getUuid().replace(/-/g,'');
    api_(c,'setWebhook',{url:url+'?k='+key,allowed_updates:['message'],max_connections:1,drop_pending_updates:false});
    props_().setProperties({hookKey:key,mode:'fast'});
    trigger_(true);
    console.log('جرّب إرسال كلمة رصيد. إذا لم يرد شغّل usePolling.');
  });
}
function usePolling(){
  locked_(()=>{
    const c=config_();
    const hook=api_(c,'getWebhookInfo',{}).url;
    if(hook && (!c.hookKey || !hook.endsWith('?k='+c.hookKey))) throw Error('يوجد Webhook آخر.');
    if(hook) api_(c,'deleteWebhook',{drop_pending_updates:false});
    props_().setProperties({mode:'poll',hookKey:'',offset:'',seen:''});
    trigger_(false);
  });
}
function doPost(e){
  const key=e && e.parameter && e.parameter.k;
  if(!key || key!==props_().getProperty('hookKey')) return ContentService.createTextOutput('Denied');
  locked_(()=>{
    const c=config_();
    if(c.mode==='fast' && key===c.hookKey) deliver_(c,JSON.parse(e.postData.contents));
  });
  return HtmlService.createHtmlOutput('OK');
}
function pollFloosi(){
  locked_(()=>{
    const c=config_();
    if(c.version!=='2' || c.mode!=='poll') return;
    const opts={timeout:0,limit:10,allowed_updates:['message']};
    if(c.offset && Date.now()-Number(c.seen)<6*86400000) opts.offset=Number(c.offset);
    const updates=api_(c,'getUpdates',opts);
    for(const u of updates){
      deliver_(c,u);
      props_().setProperties({offset:String(u.update_id+1),seen:String(Date.now())});
    }
    reminders_(config_(),new Date());
  });
}
function checkReports(){locked_(()=>reminders_(config_(),new Date()));}
function deliver_(c,u){
  const m=u.message;
  if(!m || !m.chat || m.chat.type!=='private' || !m.from || m.from.is_bot ||
    String(m.chat.id)!==c.owner || String(m.from.id)!==c.owner || !m.text || !m.date) return;
  const p=props_(), cur=p.getProperties();
  const recent=JSON.parse(cur.recent||'[]');
  if(recent.includes(m.message_id)){
    if(cur.retry===String(m.message_id)){
      send_(c,cur.reply,keys_(cur.pending)); p.setProperty('retry','');
    }
    return;
  }
  const stamp=stamp_(new Date(m.date*1000));
  const db=open_(c);
  const result=respond_(db,cur,m,stamp);
  SpreadsheetApp.flush();
  const kb=keys_(p.getProperty('pending'));
  p.setProperties({recent:JSON.stringify([m.message_id].concat(recent.slice(0,99))),retry:String(m.message_id),reply:result.text.slice(0,1800)});
  send_(c,result.text,kb);
  p.setProperty('retry','');
  if(result.chart) charts_(c,db.rows,stamp.slice(0,7));
}
function keys_(json){return !json?MAIN:JSON.parse(json).amount>0?IN:OUT;}
function open_(c){
  const book=SpreadsheetApp.openById(c.book), ledger=book.getSheetByName(BOOK), events=book.getSheetByName(EVENTS);
  if(!ledger || !events) throw Error('تحقق من ورقتي مصاريفي.');
  return {ledger,events,rows:read_(ledger,8),log:read_(events,7)};
}
function read_(sheet,n){
  const count=sheet.getLastRow()-1;
  const data=count>0?sheet.getRange(2,1,count,n).getValues():[];
  for(const r of data) if(r[0] instanceof Date) r[0]=day_(r[0]);
  return data;
}
function write_(sheet,line,row,formats){
  if(line>sheet.getMaxRows()) sheet.insertRowsAfter(sheet.getMaxRows(),500);
  sheet.getRange(line,1,1,row.length).setNumberFormats([formats]).setValues([row]);
}
function ledgerWrite_(db,index,row){
  write_(db.ledger,index+2,row,['@','+#,##0;[Red]-#,##0;0','@','0','0','@','@','0']);
  db.rows[index]=row;
}
function event_(db,stamp,mid,action,name,n,ref){
  const row=[stamp.slice(0,10),stamp.slice(11),action,name,n,ref||'',mid];
  write_(db.events,db.log.length+2,row,['@','@','@','@','#,##0','@','0']);
  db.log.push(row);
}
function normalize_(text) {
  return text.replace(/[٠-٩]/g,x=>String(x.charCodeAt(0)-1632))
    .replace(/[۰-۹]/g,x=>String(x.charCodeAt(0)-1776))
    .replace(/[−﹣－➖]/g,'-').replace(/[＋➕]/g,'+').replace(/٬/g,',')
    .replace(/[\u200e\u200f\u061c\ufe0f]/g,'').trim();
}
function readAmount_(s) {
  const m=/^([+-])[ \t]*(\d{1,3}(?:,\d{3})+|\d+)(?:[ \t]+([^\n\r]{1,70}))?$/.exec(s);
  if(!m) return null;
  const amount=Number(m[2].replace(/,/g,''))*(m[1]==='-'?-1:1);
  const note=(m[3]||'').trim();
  if(!amount || Math.abs(amount)>1e12 || (note && (!/^[A-Za-z\u0621-\u064A\u0671-\u06D3]/.test(note) ||
      /[0-9=+@\-$€]|دولار|يورو|^(?:الف|ألف|آلاف|الاف|ألاف|مليون|ملايين|[kK])(?:\s|$)/.test(note)))) return null;
  return {amount:amount,note:note};
}
function money_(n) {return '\u200e'+String(n).replace(/\B(?=(\d{3})+(?!\d))/g,',')+' د.ع';}
function message_(text){return {text:text};}
function plain_(s){return normalize_(s).replace(/^[^\p{L}\p{N}\/+\-]+/u,'').trim();}
function valid_(s){return /^[\p{L}][\p{L}\p{N}\p{M} _.,،()]{0,69}$/u.test(s);}
function number_(s){return /^(?:\d+|\d{1,3}(?:,\d{3})+)$/.test(s)&&Number(s.replace(/,/g,''))<=1e12?Number(s.replace(/,/g,'')):NaN;}
function category_(note,n){
  if(n>0) return 'إيداع';
  const groups={'بنزين':'بنزين|وقود|بانزين','كوفي':'قهوة|قهوه|كوفي|چاي|شاي',
    'طعام':'طعام|اكل|أكل|غداء|غدا|فطور|ريوق|عشاء|مطعم|بيتزا|عشا|كباب',
    'نقل':'تكسي|تاكسي|نقل|توصيل|باص|كيا','دراسة':'دراسة|جامعة|كتب|قرطاسية',
    'صحة':'صحة|طبيب|دواء|دكتور|صيدلية|علاج','ملابس':'ملابس|حذاء|قميص',
    'رصيد ونت':'رصيد|انترنت|إنترنت|نت|ونت','تسوق':'تسوق|سوق|بقالة|خضرة',
    'سكن':'سكن|ايجار|إيجار','فواتير':'مولدة|كهرباء|كهربا|ماء|فواتير','ترفيه':'سينما|ترفيه|طلعة|سفر'};
  for(const k of Object.keys(groups)) if(new RegExp('(^|\\s)('+groups[k]+')(\\s|$)').test(note)) return k;
  return 'أخرى';
}
function totals_(rows,key){
  const cats={}; let income=0,spent=0,count=0;
  for(const r of rows){
    if(r[4] || !String(r[0]).startsWith(key) || !r[1]) continue;
    count++;
    const n=Number(r[1]);
    if(n>0) income+=n;
    else {
      spent-=n;
      const cat=r[6]||category_(String(r[2]),n);
      cats[cat]=(cats[cat]||0)-n;
    }
  }
  const groups=Object.entries(cats).sort((a,b)=>b[1]-a[1]);
  return {income,spent,count,net:income-spent,groups};
}
function summary_(rows,key){
  const t=totals_(rows,key);
  const groups=t.groups.map(a=>a[0]+'  '+money_(a[1]));
  const text=['📅 '+key+'  ·  '+t.count+' عملية','🟢 دخل  '+money_(t.income),'🔴 صرف  '+money_(t.spent),'💰 الصافي  '+money_(t.net)];
  if(groups.length) text.push('أكثر صرف على '+groups[0],...groups.slice(1));
  return text.join('\n');
}
function budget_(db,month){
  const cap=db.log.filter(r=>r[2]==='ميزانية' && r[5]===month).pop();
  return cap?Number(cap[4]):0;
}
function budgetText_(db,month,before){
  const limit=budget_(db,month);
  if(!limit) return before===undefined?'حدد سقف الشهر مثل «ميزانية 600000». صفر يلغي الحد.':'';
  const cost=totals_(db.rows,month).spent;
  const level=[100,80,50].find(n=>cost*100>=limit*n && (before===undefined || before*100<limit*n));
  return (level?'⚠️ وصلت إلى '+level+'% من الميزانية أو أكثر.\n':'')+
    '🎯 '+month+' · الحد '+money_(limit)+'\n'+(cost>limit?'التجاوز ':'المتبقي ')+money_(Math.abs(limit-cost));
}
function ask_(pending){
  return (pending.amount>0?'🟢 شنو سبب الإيداع؟':'🔴 شنو سبب الصرف؟')+'\n'+money_(Math.abs(pending.amount))+
    ' · '+pending.day+' '+(pending.time||'')+'\nاختار زر أو دز السبب كتابة. «إلغاء» يوقف الطلب.';
}
function rowText_(r){
  return '#'+r[3]+'  '+r[0]+' '+(r[5]||'')+'  '+(r[1]>0?'+':'')+money_(r[1])+' · '+r[2];
}
function respond_(db,c,m,stamp){
  const p=props_(), mid=m.message_id, raw=normalize_(m.text), s=plain_(raw);
  if(raw.length>220) return message_('الرسالة طويلة. دز عملية واحدة مختصرة.');
  const day=stamp.slice(0,10), month=day.slice(0,7), year=day.slice(0,4);
  const pending=c.pending?JSON.parse(c.pending):null;
  let match;
  if(db.rows.some(r=>[r[3],r[4],r[7]].includes(mid)) || db.log.some(r=>r[6]===mid)){
    if(pending && db.rows.some(r=>r[3]===mid)) p.setProperty('pending','');
    return message_('هالطلب مسجّل سابقاً. راجع آخر العمليات.');
  }
  if(['/start','/help','مساعدة','القائمة'].includes(s)) return message_(HELP+(pending?'\n'+ask_(pending):''));
  if(['إلغاء','الغاء','إلغاء العملية','/cancel'].includes(s) || (s==='تراجع' && pending)){
    p.setProperty('pending','');
    return message_(pending?'ألغيت الطلب. الرصيد ما تغيّر.':'ما عندك مبلغ معلّق.');
  }
  if(['رصيد','رصيدي','/balance','السنة','السنه'].includes(s)) return message_(summary_(db.rows,year));
  if(s==='اليوم') return message_(summary_(db.rows,day));
  if(s==='الشهر') return message_(summary_(db.rows,month)+'\n'+budgetText_(db,month));
  if((match=/^(?:شهر (\d{4}-(?:0[1-9]|1[0-2]))|سنة (\d{4}))$/.exec(s))) return message_(summary_(db.rows,match[1]||match[2]));
  if(s==='الرسوم'||s==='رسم') return {text:'📊 مصاريف '+month+' ومقارنة آخر ستة أشهر.',chart:true};
  if(s==='آخر العمليات'||s==='السجل'){
    const recent=db.rows.filter(r=>!r[4]).slice(-10).reverse().map(rowText_);
    return message_((recent.join('\n')||'بعدك ما سجلت حركات.')+'\nمثال حسب رقم العملية\nتعديل 123 -4500 غداء\nحذف 123\nاسترجاع 123');
  }
  if(s==='الإعدادات'||s==='الاعدادات'){
    return message_('🕒 '+stamp+' بغداد\nتاريخ التحديث '+c.installed+'\n'+(c.mode==='fast'?'الرد السريع':'فحص كل دقيقة تقريباً')+'\nالتقرير اليومي '+(c.daily==='on'?'مفعّل':'متوقف')+'\nاكتب «تقرير تشغيل» أو «تقرير إيقاف».');
  }
  if(s==='الميزانية'||s==='ميزانية') return message_(budgetText_(db,month)+'\nتغيير الحد «ميزانية 600000».');
  if(s==='الديون'||s==='التوفير') return message_(s==='الديون'?debtText_(db):goalText_(db));
  if(s==='بحث') return message_('جرّب «شكد صرفت بنزين هذا الشهر؟» أو «بحث غداء» أو «بحث بنزين 2026-12».');
  match=/^شكد صرفت (.+?) (هذا الشهر|اليوم|هاي السنة|هذه السنة)[؟?]?$/.exec(s);
  if(match) return message_(search_(db,match[1],match[2]==='اليوم'?day:match[2]==='هذا الشهر'?month:year));
  match=/^بحث (.+?)(?: (\d{4}(?:-\d{2})?))?$/.exec(s);
  if(match) return message_(search_(db,match[1],match[2]||month));
  let entry;
  if(pending){
    if(s==='سبب آخر') return message_('اكتب السبب برسالة واحدة.');
    if(mid===pending.id || !valid_(s) || /^[\/=+@\-]/.test(raw) || /^(تعديل|حذف|ميزانية|استرجاع|لي|علي|تسديد|هدف|ادخار|تقرير|سحب)\s/.test(s))
      return message_('بعدني أنتظر جوابك.\n'+ask_(pending));
    entry={amount:pending.amount,note:s};
  }else{
    if(/^تقرير (تشغيل|إيقاف|ايقاف)$/.test(s)){
      p.setProperty('daily',s==='تقرير تشغيل'?'on':'off');
      return message_(s==='تقرير تشغيل'?'فعّلت التقرير الساعة 11 بالليل بتوقيت بغداد.':'أوقفت التقرير اليومي.');
    }
    match=/^ميزانية (.+)$/.exec(s);
    if(match){
      const n=number_(match[1]);
      if(!Number.isFinite(n)) return message_('مثال «ميزانية 600000».');
      event_(db,stamp,mid,'ميزانية','الحد',n,month);
      return message_(n?budgetText_(db,month):'لغيت حد الشهر.');
    }
    if(/^(لي|علي|تسديد|هدف|ادخار|سحب)\s/.test(s)) return message_(extraAction_(db,stamp,mid,s));
    if(/^(تراجع|تعديل|حذف|استرجاع)( |$)/.test(s)) return message_(change_(db,mid,s));
    entry=readAmount_(raw);
    if(!entry) return message_('ما سجّلت شي. اكتب المبلغ كاملاً بالدينار مثل ‎-5000 أو ‎+50000. اكتب «مساعدة» للأوامر.');
    if(!entry.note){
      const request={id:mid,amount:entry.amount,day:day,time:stamp.slice(11)};
      p.setProperty('pending',JSON.stringify(request));
      return message_(ask_(request));
    }
  }
  const d=pending?pending.day:day, time=pending?(pending.time||''):stamp.slice(11);
  const row=[d,entry.amount,entry.note,mid,'',time,category_(entry.note,entry.amount),''];
  const period=d.slice(0,7), before=totals_(db.rows,period).spent;
  ledgerWrite_(db,db.rows.length,row);
  SpreadsheetApp.flush();
  if(pending) p.setProperty('pending','');
  const budget=entry.amount<0?budgetText_(db,period,before):'';
  return message_((entry.amount>0?'🟢 إيداع':'🔴 صرف')+' · '+rowText_(row)+'\nصافي '+d.slice(0,4)+'  '+money_(totals_(db.rows,d.slice(0,4)).net)+(budget?'\n'+budget:''));
}
function search_(db,term,period){
  const found=db.rows.filter(r=>!r[4] && r[1]<0 && String(r[0]).startsWith(period) &&
    (String(r[2]).includes(term) || (r[6]||category_(String(r[2]),r[1])).includes(term)));
  return '🔍 '+period+' · '+term.slice(0,70)+'\n'+found.length+' عمليات · '+money_(totals_(found,period).spent)+'\n'+found.slice(-8).reverse().map(rowText_).join('\n');
}
function change_(db,mid,s){
  const m=/^(تعديل|حذف|استرجاع) #?(\d+)(?: (.+))?$/.exec(s);
  if(s!=='تراجع' && !m) return 'مثال «تعديل 123 -4500 غداء» أو «حذف 123».';
  let index=db.rows.length-1;
  if(m) index=db.rows.findIndex(r=>r[3]===Number(m[2]));
  else while(index>=0 && db.rows[index][4]) index--;
  if(index<0) return 'ما لكيت العملية.';
  const r=db.rows[index].slice(), action=m?m[1]:'حذف';
  if(action!=='تعديل' && m && m[3]) return 'اكتب الأمر ورقم العملية فقط.';
  if(!!r[4] !== (action==='استرجاع')) return 'راجع حالة العملية.';
  const before=totals_(db.rows,r[0].slice(0,7)).spent;
  if(action==='تعديل'){
    const edit=readAmount_(m[3]||'');
    if(!edit) return 'اكتب المبلغ الجديد بإشارته وسبب اختياري مثل «تعديل 123 -6000 غداء».';
    r[1]=edit.amount;
    r[2]=edit.note||r[2];
    r[6]=category_(r[2],r[1]);
  } else r[4]=action==='حذف'?mid:'';
  r[7]=mid;
  ledgerWrite_(db,index,r);
  return '✅ '+action+' · '+rowText_(r)+'\n'+budgetText_(db,r[0].slice(0,7),before);
}
function debts_(db){
  const items=new Map();
  for(const r of db.log){
    const action=r[2];
    if(!['لي','علي','تسديد لي','تسديد علي'].includes(action)) continue;
    const key=action.replace('تسديد ','')+' '+r[3];
    const item=items.get(key)||{amount:0,due:''};
    if(action.startsWith('تسديد')) item.amount-=r[4];
    else {item.amount+=r[4]; if(r[5]) item.due=r[5];}
    if(item.amount>0) items.set(key,item);
    else items.delete(key);
  }
  return items;
}
function debtText_(db){
  const lines=[];
  debts_(db).forEach((item,key)=>lines.push(key+' · '+money_(item.amount)+'  '+item.due));
  return '💳 الديون المفتوحة\n'+(lines.join('\n').slice(0,3200)||'ما عندك ديون مسجّلة.')+
    '\n\nمثال للتسجيل والتسديد\nلي أحمد 50000 2027-02-15\nعلي علي 30000\nتسديد لي أحمد 10000\nتسديد علي علي 30000\nالتاريخ اختياري. لكل اسم واتجاه موعد واحد. الديون ما تغيّر رصيدك النقدي.';
}
function goal_(db){
  let goal=null;
  for(const r of db.log){
    if(r[2]==='هدف') goal={name:r[3],amount:r[4],saved:0};
    if(goal && r[2]==='ادخار') goal.saved+=r[4];
    if(goal && r[2]==='سحب') goal.saved-=r[4];
  }
  return goal;
}
function goalText_(db){
  const g=goal_(db);
  if(!g) return '🏦 اكتب «هدف لابتوب 3000000». تتبّع الادخار منفصل عن رصيدك النقدي.';
  const pct=Math.floor(100*g.saved/g.amount), bars=Math.floor(pct/10);
  return ['🏦 '+g.name+' · '+money_(g.amount),'المدخر '+money_(g.saved),'المتبقي '+money_(g.amount-g.saved),
    '▓'.repeat(bars)+'░'.repeat(10-bars)+' '+pct+'%','ادخار 50000 أو سحب 10000. ما يتغيّر رصيدك النقدي.'].join('\n');
}
function extraAction_(db,stamp,id,text){
  const m=/^(تسديد لي|تسديد علي|لي|علي|هدف) (.+?) ([0-9,]+)(?: (\d{4}-\d{2}-\d{2}))?$/.exec(text);
  if(m){
    const action=m[1], name=m[2], n=number_(m[3]), due=m[4]||'';
    if(!valid_(name) || !n) return 'تحقق من الاسم والمبلغ.';
    if(due){
      const dt=new Date(due+'T12:00:00Z');
      if(!['لي','علي'].includes(action) || isNaN(dt.getTime()) || day_(dt)!==due) return 'اكتب موعد صحيح للدين مثل 2027-02-15.';
    }
    if(action==='هدف'){
      const current=goal_(db);
      if(current && current.saved<current.amount) return 'عندك هدف بعده مفتوح.\n'+goalText_(db);
    } else {
      const current=debts_(db).get(action.replace('تسديد ','')+' '+name);
      if(action.startsWith('تسديد') && (!current || n>current.amount)) return 'التسديد أكبر من الدين المتبقي أو الاسم غير موجود.';
      if(current && current.due && due && due!==current.due) return 'لهذا الاسم موعد مختلف. استخدم اسم مميز للدين الثاني.';
    }
    event_(db,stamp,id,action,name,n,due);
    return action==='هدف'?goalText_(db):debtText_(db);
  }
  const save=/^(ادخار|سحب) ([0-9,]+)$/.exec(text);
  if(save){
    const g=goal_(db), n=number_(save[2]);
    if(!g) return goalText_(db);
    if(!n || (save[1]==='سحب'?n>g.saved:g.saved+n>g.amount)) return 'راجع المبلغ والرصيد المتاح للهدف.';
    event_(db,stamp,id,save[1],g.name,n);
    return goalText_(db);
  }
  return 'اكتب «الديون» أو «التوفير» لعرض أمثلة.';
}
function reminders_(c,now){
  if(c.version!=='2') return;
  const p=props_(), day=day_(now), hour=Number(fmt_(now,'HH'));
  const due=hour>=9 && c.debtDay!==day;
  const daily=c.daily==='on' && hour>=23 && c.reportDay!==day;
  if(!due && !daily) return;
  const db=open_(c);
  if(due){
    const lines=[];
    debts_(db).forEach((item,key)=>{
      if(item.due && item.due<=day) lines.push(key+' · '+money_(item.amount)+' · '+item.due);
    });
    if(lines.length) send_(c,'⏰ ديون مستحقة\n'+lines.join('\n'),keys_(c.pending));
    p.setProperty('debtDay',day);
  }
  if(daily){
    send_(c,'ملخص اليوم حتى '+fmt_(now,'HH:mm')+'\n'+summary_(db.rows,day),keys_(c.pending));
    p.setProperty('reportDay',day);
  }
}
function charts_(c,rows,month){
  try{
    const t=totals_(rows,month);
    if(t.groups.length){
      const data=Charts.newDataTable().addColumn(Charts.ColumnType.STRING,'التصنيف').addColumn(Charts.ColumnType.NUMBER,'دينار');
      t.groups.forEach(pair=>data.addRow(pair));
      const pie=Charts.newPieChart().setDataTable(data.build()).setDimensions(900,520)
        .setTitle('الصرف حسب التصنيف · '+month).setLegendPosition(Charts.Position.RIGHT)
        .setColors(['#16755F','#DEA335','#345692','#BC6251','#9A72B1','#3698AD']).build();
      api_(c,'sendPhoto',{caption:'مصاريف '+month+' · '+money_(t.spent)},pie.getAs('image/png').setName('expenses.png'));
    }
    const table=Charts.newDataTable().addColumn(Charts.ColumnType.STRING,'الشهر').addColumn(Charts.ColumnType.NUMBER,'المصروف');
    const parts=month.split('-').map(Number);
    for(let i=5;i>=0;i--){
      const key=new Date(Date.UTC(parts[0],parts[1]-1-i,1)).toISOString().slice(0,7);
      table.addRow([key,totals_(rows,key).spent]);
    }
    const bars=Charts.newColumnChart().setDataTable(table.build()).setDimensions(950,550)
      .setTitle('مصاريف آخر ستة أشهر بالدينار').setColors(['#16755F']).build();
    api_(c,'sendPhoto',{caption:'مقارنة الصرف لآخر ستة أشهر'},bars.getAs('image/png').setName('months.png'));
  }catch(e){send_(c,'تعذّر إرسال الصورة. هذا الملخص بالأرقام\n'+summary_(rows,month),keys_(props_().getProperty('pending')));}
}
