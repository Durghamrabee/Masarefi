from pathlib import Path
s=Path("Masarefi-V3.txt").read_text()
def sub(a,b):
 global s
 assert a in s,a
 s=s.replace(a,b)
sub("مصاريفي V3 |","مصاريفي V3.1 |")
sub('مصاريفي V3 جاهز','مصاريفي V3.1 جاهز')
sub("  const {w,total}=wallets_(db,c);","  return formatBalance_(wallets_(db,c),c);\n}\nfunction formatBalance_(view,c){\n  const {w,total}=view;")
sub("  const cost=totals_(db.rows,month).spent;","  return budgetNote_(month,limit,totals_(db.rows,month).spent,before);\n}\nfunction budgetNote_(month,limit,cost,before){\n  if(!limit) return '';")
sub("  const stamp=stamp_(new Date(m.date*1000));\n  const db=open_(c);\n  const result=(m.photo||m.voice)?mediaRequest_(cur,m,stamp):respond_(db,cur,m,stamp);\n  SpreadsheetApp.flush();", """  const start=Date.now(),stamp=stamp_(new Date(m.date*1000));
  let db, result=(m.photo||m.voice)?mediaRequest_(cur,m,stamp):quickReply_(cur,m,stamp,start);
  if(!result){
    db=cashDb_(cur,m,stamp)||open_(cur);
    result=respond_(db,cur,m,stamp);
    if(!db.saved && !db.quick) SpreadsheetApp.flush();
  }""")
a=s.index("  const period=d.slice(0,7), before=")
b=s.index("\n}",a)
s=s[:a]+"""  return saveCash_(db,c,row);"""+s[b:]
sub("  write_(db.ledger,index+2,row,FMT);","  resetQuick_();\n  write_(db.ledger,index+2,row,FMT);")
sub("  write_(db.events,db.log.length+2,row,", "  resetQuick_();\n  write_(db.events,db.log.length+2,row,")
sub("  sheet.getRange(start,1,rows.length,13)", "  resetQuick_();\n  sheet.getRange(start,1,rows.length,13)")
sub("  p.setProperties({version:'3',", "  p.setProperties({quick:'',version:'3',")
sub("    p.setProperty('fx',String(r));","    p.setProperties({fx:String(r),quick:''});")
sub("  if(db.rows.some(r=>[r[3]", "  if(!db.quick && (db.rows.some(r=>[r[3]")
sub("db.log.some(r=>r[6]===mid)){","db.log.some(r=>r[6]===mid))){")
sub("function doPost(e){","""function doPost(e){
  if(e && e.parameter && e.parameter.check && e.parameter.check===props_().getProperty('fastCheck'))
    return HtmlService.createHtmlOutput('MasarefiFastReady');""")
sub("    const old=api_(c,'getWebhookInfo',{}).url;", """    const old=api_(c,'getWebhookInfo',{}).url;""")
sub("    const key=Utilities.getUuid().replace(/-/g,'')+Utilities.getUuid().replace(/-/g,'');","""    checkDeployment_(url);
    const key=Utilities.getUuid().replace(/-/g,'')+Utilities.getUuid().replace(/-/g,'');""")
sub("    props_().setProperties({hookKey:key,mode:'fast'});","    props_().setProperties({hookKey:key,mode:'fast',WEB_APP_URL:url});")
sub("    console.log('جرّب إرسال كلمة رصيد. إذا لم يرد شغّل usePolling.');","    console.log('تم ضبط الاستقبال المباشر. أرسل «سرعة» للبوت. للرجوع شغّل usePolling.');")
sub("  const key=e && e.parameter && e.parameter.k;", "  const key=e && e.parameter && e.parameter.k;")
sub("'ابدأ بزر المحافظ.", "'«سرعة» يعرض وضع الاستقبال. «تحديث الرصيد» بعد أي تعديل يدوي في الجدول.',\n'ابدأ بزر المحافظ.")
q=Path('fast/quick.js').read_text()
q=q[:q.index("  const raw=normalize_(m.text)",q.index('function cashDb_'))]+"""  if(!pending && !/^[+-]/.test(normalize_(m.text))) return null;
"""+q[q.index("  const q=cached_(c,(pending?"):]
q=q.replace("  return {quick:q,ledger,rows:[],log:[]};","""  let full;
  function all(){if(!full) full=open_(c);return full;}
  return {quick:q,ledger,get rows(){return all().rows;},get log(){return all().log;},get events(){return all().events;}};
""")
q=q.replace('  const before=q.spent;', '  db.saved=true;\n  const before=q.spent;')
s=s.replace("const PAGE=",q+'\n'+Path('fast/check.js').read_text()+'\nconst PAGE=')
Path('Masarefi-Fast.txt').write_text(s)
