from pathlib import Path
s=Path('../Masarefi-V2.txt').read_text()
def rep(a,b):
 global s
 assert a in s,a
 s=s.replace(a,b)
rep('setupV2','setupV3')
rep('مصاريفي V2 |','مصاريفي V3 |')
rep('مصاريفي V2 جاهز','مصاريفي V3 جاهز')
rep('نسخة قبل تحديث V2','نسخة قبل تحديث V3')
rep("if(!c.version && !book.getSheetByName(copy))", "if(!book.getSheetByName(copy))")
rep("version:'2'","version:'3',v3Since:c.v3Since||stamp_(now),wallet:c.wallet||'كاش',backups:c.backups||'on'")
rep("version!=='2'","version!=='3'")
rep("'رقم آخر تعديل'];","'رقم آخر تعديل','المحفظة','العملة','المبلغ الأصلي','سعر الدولار','مرجع الفاتورة'];")
rep("if(cols>5 && (cols!==8 || sheet.getRange(1,1,1,8).getValues()[0].join('|')!==HEAD.join('|')))","if(![5,8,13].includes(cols) || sheet.getRange(1,1,1,cols).getValues()[0].join('|')!==HEAD.slice(0,cols).join('|'))")
rep("    header_(sheet,HEAD);","""    if(sheet.getMaxColumns()<13) sheet.insertColumnsAfter(sheet.getMaxColumns(),13-sheet.getMaxColumns());
    header_(sheet,HEAD);""")
rep("const MAIN=[[","const MAIN=[['📱 لوحة التحكم','👛 المحافظ'],['🗓 المتاح اليوم','🧾 الالتزامات'],['💡 التحليل','🏆 التحديات'],['📑 ملف السنة','🗄 النسخ'],[")
rep("'«رصيد» لصافي السنة.", "'«رصيد» لكل المحافظ مع الترحيل. «السنة» لصافي السنة.")
rep("'اختار الديون أو التوفير أو الميزانية حتى تظهر أمثلة.'","'ابدأ بزر المحافظ. «راتبي يوم 25» يحدد موعد الراتب. «وسائط» لشرح الفواتير والبصمات.'")
rep("read_(ledger,8)","read_(ledger,HEAD.length)")
rep("write_(db.ledger,index+2,row,['@','+#,##0;[Red]-#,##0;0','@','0','0','@','@','0']);","write_(db.ledger,index+2,row,FMT);")
rep("if(photo) request.payload={chat_id:c.owner,caption:args.caption,photo:photo};","if(photo) request.payload={chat_id:c.owner,caption:args.caption,[method==='sendDocument'?'document':'photo']:photo};")
rep("|| !m.text || !m.date","|| !(m.text||m.photo||m.voice) || !m.date")
rep('const result=respond_(db,cur,m,stamp);','''const result=(m.photo||m.voice)?mediaRequest_(cur,m,stamp):respond_(db,cur,m,stamp);''')
rep("  if(result.chart)", """  if(result.panel) panelLink_(c);
  if(result.pdf) sendPdf_(c,db,result.pdf);
  if(result.chart)""")
rep("function keys_(json){return !json?MAIN:JSON.parse(json).amount>0?IN:OUT;}", """function keys_(json){
  if(!json) return MAIN;
  const x=JSON.parse(json);
  if(x.stage) return [[x.stage==='media'?'تحليل الملف':'تأكيد','إلغاء']];
  return x.amount>0?IN:OUT;
}""")
rep("  if(['رصيد','رصيدي','/balance','السنة','السنه'].includes(s))","""  if(['رصيد','رصيدي','/balance'].includes(s)) return message_(balance_(db,c));
  if(pending && pending.stage) return accept_(db,c,pending,s,stamp,mid);
  if(!pending){
    const special=v3_(db,c,s,raw,stamp,mid);
    if(special) return special;
  }
  if(['السنة','السنه'].includes(s))""")
rep("    entry={amount:pending.amount,note:s};","    entry={amount:pending.amount,note:s,wallet:pending.wallet,usd:pending.usd,rate:pending.rate};")
rep("    entry=readAmount_(raw);","    entry=parseCash_(raw,c);")
rep("const request={id:mid,amount:entry.amount,day:day,time:stamp.slice(11)};","const request={id:mid,...entry,day:day,time:stamp.slice(11)};")
rep("const row=[d,entry.amount,entry.note,mid,'',time,category_(entry.note,entry.amount),''];","const row=cashRow_(entry,d+' '+time,mid);")
rep("return '#'+r[3]","return '#'+r[3]+' · '+(r[8]||'كاش')+(r[9]==='USD'?' '+r[10]+'$':'')")
rep("if(action==='تعديل'){\n    const edit=readAmount_(m[3]||'');","""if(action==='تعديل'){
    const edit=readAmount_(m[3]||'');
    if(r[9]==='USD') return 'للتصحيح احذف حركة الدولار وسجلها مجدداً.';""")
rep("    r[1]=edit.amount;","    r[1]=edit.amount; r[10]=edit.amount;")
rep("  return (pending.amount>0", "  return (pending.amount>0") if "  return (pending.amount>0" in s else None
rep("return question+'\\nالمبلغ '","return question+'\\nالمبلغ '") if "return question+" in s else None
rep("+'\\nاختار زر أو دز السبب كتابة.", "+'\\n'+(pending.wallet||'كاش')+(pending.usd?' · '+pending.usd+'$':'')+'\\nاختار زر أو دز السبب كتابة.")
rep("  const due=hour>=9", """  periodic_(c,day,hour);
  const due=hour>=9""")
rep("    const lines=[];\n    debts_", "    const lines=bills_(db,day).filter(b=>b.due<=day && !b.paid).map(b=>b.name+' · '+money_(b.n)+' · اكتب دفع '+b.name);\n    debts_")
rep("  if(m) index=db.rows.findIndex(r=>r[3]===Number(m[2]));","  if(m) index=db.rows.findIndex(r=>String(r[3])===m[2]);")
rep(" #?(\\d+)(?: (.+))?", " #?(\\d+(?:-\\d+)?)(?: (.+))?")
rep("if(!!r[4] !== (action==='استرجاع'))", """if(action==='استرجاع' && r[12] && db.rows.some(item=>!item[4] && item[12]===r[12])) return 'الفاتورة مدفوعة بالفعل.';
  if(!!r[4] !== (action==='استرجاع'))""")
rep("  if(due){\n    const lines=", "  if(due){\n    const lines=")
rep("  if(!m || !m.chat", "  if(!m || !m.chat")
rep("function setupV3(){", """function setupV3(){""")
rep("if(db.rows.some(r=>[r[3],r[4],r[7]].includes(mid))", "if(db.rows.some(r=>[r[3],r[4],r[7]].some(id=>String(id)===String(mid)))")
rep("db.rows.some(r=>r[3]===mid)","db.rows.some(r=>String(r[3])===String(mid))")
rep("if(mid===pending.id || !valid_(s)", "if(MAIN.flat().some(label=>plain_(label)===s) || mid===pending.id || !valid_(s)")
rep("⏰ ديون مستحقة","⏰ ديون والتزامات مستحقة")
rep("const request={id:mid,...entry", "const request={id:mid,...entry")
rep("+'\\nصافي '+d.slice", "+'\\nرصيد المحافظ '+money_(wallets_(db,c).total)+'\\nصافي '+d.slice")
for name in ['setupV3','enableFast','usePolling','pollFloosi','checkReports']:
 rep('function '+name+'(){','function '+name+'(){admin_();')
import json
ui=Path('dashboard.html').read_text()
s+='\\n'.replace('\\\\n','\\n') if False else '\n'
for part in ('cash','tools','media','web'):
 s+=Path(part+'.js').read_text()+'\n'
s+='const PAGE='+json.dumps(ui,ensure_ascii=False)+';\n'
Path('../Masarefi-V3.txt').write_text(s)
