from pathlib import Path
import json,re
p=Path
base=p('../Masarefi-3.2.txt').read_text()
def section(src,left,right,repl):
 a=src.index(left);b=src.index(right,a);return src[:a]+repl+'\n'+src[b:]
s=section(base,'const MAIN=', 'const OUT=',"""const MAIN=[['🔴 صرف','🟢 إيداع'],['📋 العمليات','💰 رصيدي'],['🔄 الاشتراكات','💳 الديون'],['💼 شغلي','🧾 مستحقاتي'],['📊 التقارير','👛 المحافظ'],['🗑 المحذوفات','⚙️ الإعدادات'],['📱 مصاريفي','📈 لوحة التحكم'],['⏳ شكد تكفيني','📑 ملف السنة'],['📉 الرسوم','💡 التحليل'],['🏦 التوفير','🗄 نسخة الآن'],['⚡ سرعة','📖 مساعدة']];""")
s=section(s,'const HELP=', 'function props_',"""const HELP=['اختار الزر المطلوب واضغط زر الفتح الخاص إلك.','للإدخال السريع يبقى المبلغ بإشارته يشتغل، وبعده تختار السبب.','اضغط «العمليات» ثم على الحركة للتعديل أو الحذف. تگدر تسترجعها من «المحذوفات».','تسديد دين ودفع اشتراك من سجلاتهم يحدّث المحفظة. لا تسجّل المبلغ مرّة ثانية.'].join('\\n');""")
s=s.replace('function setupV3(){','function setupV4(){').replace('setupV3','setupV4').replace('V3.2','V4').replace('MasarefiFastReady','MasarefiFourReady')
s=s.replace('book.setSpreadsheetTimeZone(TZ);',"""if(extra && !book.getSheetByName('نسخة الحركات قبل V4'))extra.copyTo(book).setName('نسخة الحركات قبل V4');
    p.setProperties({ticket:'',access4:'',route4:'',until4:'0'});
    book.setSpreadsheetTimeZone(TZ);""")
s=s.replace('  const start=Date.now(),stamp=',"""  const route=m.text?route4_(plain_(m.text)):'';
  if(route&&!(cur.pending&&plain_(m.text)==='تراجع')){
    if(cur.pending)return send_(cur,'كمّل الطلب المعلّق أو اختار إلغاء.',keys_(cur.pending));
    launch4_(cur,route);
    p.setProperty('recent',JSON.stringify([m.message_id].concat(recent.slice(0,99))));
    return;
  }
  const start=Date.now(),stamp=""")
s=s.replace("return '#'+r[3]+' · '+(r[8]","return (r[8]")
s=s.replace("+' · اكتب دفع '+b.name","")
s=section(s,'    debts_(db).forEach((item,key)=>{','    if(lines.length) send_',"""    const reg=books4_(db,day);
    reg.subs.filter(x=>!x.legacy&&!x.stopped&&x.due<=day).forEach(x=>lines.push('اشتراك '+x.name+' · '+money_(x.n)+' · '+x.due));
    reg.loans.filter(x=>!x.closed&&x.left>0&&x.due&&x.due<=day).forEach(x=>lines.push(x.side+' '+x.name+' · '+money_(x.left)+' · '+x.due));""")
s=s.replace("const model=dashboard_(open_(c),c,stamp_(new Date()));","if(c.route4&&c.route4!=='old')return screen4_(c,c.route4);\n    const model=dashboard_(open_(c),c,stamp_(new Date()));")
s=s.replace('setProperties({ticket:secret,','setProperties({route4:"old",ticket:secret,')
s=s.replace('Number(String(r[3]).split(\'-\')[0])||0,Number(r[4])||0,Number(r[7])||0','tg4_(r[3]),tg4_(r[4]),tg4_(r[7])').replace('Number(r[6])||0),maxId','tg4_(r[6])),maxId')
s=s.replace('function snapshot_(', """function tg4_(v){const n=Number(String(v).split('-')[0]);return n>0&&n<4000000000000?n:0;}
function snapshot_(""")
s=section(s,'  if(s===\'آخر العمليات\'', "  if(s==='الإعدادات'", """  if(s==='آخر العمليات'||s==='السجل')return message_('اختار زر العمليات.');""")
s=section(s,'  if(/^(تراجع|تعديل|حذف|استرجاع)', '    entry=parseCash_',"""  if(/^(تراجع|تعديل|حذف|استرجاع)( |$)/.test(s))return message_('افتح العمليات واختار الحركة.');""")
s=section(s,'function change_(', 'function debts_', '')
s=section(s,'function debtText_(', 'function goal_',"""function debtText_(db){
  return '💳 الديون المفتوحة\\n'+(books4_(db,day_(new Date())).loans.filter(x=>!x.closed&&x.left).map(x=>x.side+' '+x.name+' · '+money_(x.left)+' '+x.due).join('\\n')||'ما عندك ديون مفتوحة.')+'\\nاختار الديون للتسديد.';
}""")
s=section(s,'function feeList_(', 'function firstDay_',"""function feeList_(db,filter=''){
  return fees_(db).filter(f=>f.left>0&&f.name.includes(filter)).map(f=>f.name+' · '+money_(f.left)).join('\\n')+'\\nتگدر تقبض من زر مستحقاتي.';
}""")
s=section(s,'  if((m=/^تصنيف', "  if(['شكد تكفيني'", """  if(['شغلي','اعمالي','أعمالي'].includes(s))return message_('افتح زر شغلي للتفاصيل.');""")
s=section(s,"    return message_('🧾 مستحق #", "  if((m=/^تكلفة", """    return message_('تم تسجيل مستحق '+name+' · '+money_(n)+' بدون تغيير الرصيد. اختار مستحقاتي من الأزرار للقبض.');
  }""")
s=s.replace('function setupV4(){admin_();','function setupV4(){admin_();').replace('راجع دليل التثبيت قبل تشغيل enableFast.', 'حدّث نفس نشر الويب ثم شغّل enableFast.')
s=s.replace("const FMT=['@'","const FMT=['@'")
core=p('core.js').read_text()
def fn(name):
 a=base.index('function '+name+'(')
 return base[a:base.index('\nfunction ',a)]+'\n'
demojs="const W=['كاش','كي كارد','زين كاش','دولار'];\n"+''.join(fn(n) for n in ['when_','shift_','fees_','link_','wallets_','valid_','title_','workName_','personal_','cashRow_','category_','budget_','goal_'])+core+p('demo.js').read_text()
html=p('ui.html').read_text()
demo=html.replace('/* DEMOJS */',demojs).replace('__BOOT__','demoBoot()')
p('../Masarefi-4-demo.html').write_text(demo)
p('../Masarefi-4.txt').write_text(s+'\n'+core+'\n'+p('server.js').read_text()+'\nconst APP4='+json.dumps(html,ensure_ascii=False)+';\n')
