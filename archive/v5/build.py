from pathlib import Path as P
import json,re
base=P('../Masarefi-4.txt').read_text()
s=base[:base.index('// A single ledger row')]
def rep(a,b):
 global s
 assert a in s,a
 s=s.replace(a,b)
rep('V4','V5')
rep('MasarefiFourReady','MasarefiFiveReady')
rep("['📋 العمليات','💰 رصيدي']", "['📋 العمليات','💰 رصيدي'],['🟡 المتاح للصرف','📅 التقويم المالي'],['🔔 التنبيهات','📊 توزيع الدخل']")
rep("const HELP=[","const HELP=['V5 · افتح المتاح للصرف والتقويم وتوزيع الدخل والتنبيهات من الأزرار.','للتنبيه بأجر متأخر افتح مستحقاتي وحدد موعده.',")
rep("fees.set(id,{id,day:r[0],", "fees.set(id,{id,due:String(r[5]||''),day:r[0],")
rep("    if(r[2]==='إغلاق مستحق'", """    if(r[2]==='موعد أجر'){
      const [fid,due]=String(r[5]).split('|');
      if(fees.has(fid))fees.get(fid).due=due||'';
    }
    if(r[2]==='إغلاق مستحق'""")
rep("const due=hour>=9 && c.debtDay!==day;", "const due=hour>=9 && c.debtDay!==day && prefs5_(c).alerts;")
s=s[:s.index('    const lines=bills_(db,day).filter')]+"""    const lines=model4_(db,c,day).alerts;
    if(lines.length){
      const msg=lines.join('\\n');
      send_(c,'🔔 مصاريفي · '+day+'\\n'+msg.slice(0,3600)+(msg.length>3600?'\\nالمزيد داخل التنبيهات.':''),keys_(c.pending));
    }
"""+s[s.index("    p.setProperty('debtDay'"):]
rep("'@','@','#,##0','0','@'];","'@','@','#,##0.##','0','@'];")
rep("  const total=w['كاش']+w['كي كارد']+w['زين كاش']+w['دولار']*Number(c.fx||0);","""  w['دولار']=Math.round(w['دولار']*100)/100;
  const total=w['كاش']+w['كي كارد']+w['زين كاش']+Math.round(w['دولار']*Number(c.fx||0));""")
rep("  q.view.total+=usd?", "  if(usd)q.view.w[row[8]]=Math.round(q.view.w[row[8]]*100)/100;\n  q.view.total+=usd?")
rep("+(budget?'\\n'+budget:''));", "+(budget?'\\n'+budget:'')+(n>0?splitText5_(n,c):''));")
rep("rows.map(rowText_).join('\\n')","rows.map(r=>rowText_(r)+(r[1]>0?splitText5_(r[1],c):'')).join('\\n')")
rep("  if(s==='التحليل'||s==='التحديات')","  if(s==='التحليل'||s==='التحديات')")
def fn(name):
 start=s.index('function '+name+'(')
 return s[start:s.index('\nfunction ',start)]+'\n'
dateFns=fn('when_')+fn('shift_')
common=P('common.js').read_text()
core=P('core.js').read_text()+P('finance.js').read_text()
server=P('server.js').read_text()
html=P('ui.html').read_text().replace('/* DEMOJS */','/* DEMOJS */\n'+dateFns+common).replace('</style>',P('v5.css').read_text()+'\n</style>').replace("$('#reset').onclick=",P('panels.js').read_text()+"\n$('#reset').onclick=")
demoSrc="const W=['كاش','كي كارد','زين كاش','دولار'];\n"+''.join(fn(n) for n in ['fees_','link_','wallets_','valid_','title_','workName_','personal_','cashRow_','category_','budget_','goal_','workOf_','jobStats_','money_'])+core+P('demo.js').read_text()
demo=html.replace('/* DEMOJS */',demoSrc).replace('__BOOT__','demoBoot()')
P('../Masarefi-5-demo.html').write_text(demo)
P('../Masarefi-5.txt').write_text(s+common+core+server+'\nconst APP4='+json.dumps(html,ensure_ascii=False)+';\n')
