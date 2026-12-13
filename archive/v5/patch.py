from pathlib import Path
def edit(file,pairs):
 p=Path(file);s=p.read_text()
 for a,b in pairs:
  assert a in s, a
  s=s.replace(a,b)
 p.write_text(s)
edit('core.js',[
 ("start:due,months", "start:due.slice(0,10),cents:Number(due.split('|')[1]||0),months"),
 ("legacy:true,stopped:false,due:when_", "legacy:true,anchor:Number(r[5]),stopped:false,due:when_"),
 ("  const rows=db.rows.map", """  for(const s of books.subs){
    if(s.cents&&Number(c.fx)>0)s.n=Math.round(s.cents*Number(c.fx)/100);
    if(s.legacy&&s.paid)s.next=when_(shift_(day.slice(0,7),1),s.anchor);else s.next=s.due;
    s.remaining=distance5_(day,s.next);
  }
  const rows=db.rows.map"""),
 ("name:String(r[2]),time", "name:String(r[2]),category:String(r[6]||category_(String(r[2]),Number(r[1]))),rate:Number(r[11]||0),time"),
 ("value:r[9]==='USD'?Number(r[10])*Number(c.fx||0)", "value:r[9]==='USD'?Math.round(Number(r[10])*Number(c.fx||0))"),
 ("  return {day,rows,fees", "  return enrich5_({day,rows,fees"),
 ("fx:Number(c.fx||0)};", "fx:Number(c.fx||0)},db,c);"),
 ("  if(op==='add'){", """  if(op==='plan5'){
    need4_(validSplit5_(a.percent),'مجموع النسب لازم يكون 100%.');
    need4_(a.reserve===null||(Number.isSafeInteger(a.reserve)&&a.reserve>=0&&a.reserve<=1e12));
    need4_(typeof a.undated==='boolean'&&typeof a.alerts==='boolean');
    return {plan5:JSON.stringify({percent:a.percent,reserve:a.reserve,undated:a.undated,alerts:a.alerts})};
  }
  if(op==='setFeeDate'){
    const f=state.fees.find(x=>x.id===id);
    need4_(f&&!f.closed&&f.left>0&&(due===''||date4_(due)));
    return event('موعد أجر',f.name,0,f.key.slice(4)+'|'+due);
  }
  if(op==='add'){"""),
 ("return event('أجر مستحق',name,n);","need4_(!due||date4_(due));return event('أجر مستحق',name,n,due);"),
 ("    return event(a.months===1?'اشتراك شهري':'اشتراك سنوي',name,n,due);", """    if(a.cents!==undefined){
      need4_(Number.isSafeInteger(a.cents)&&a.cents>0&&a.cents<=1000000000&&state.fx>0&&Math.round(a.cents*state.fx/100)===n,'راجع قيمة الدولار وسعر الصرف.');
    }
    return event(a.months===1?'اشتراك شهري':'اشتراك سنوي',name,n,due+(a.cents?'|'+a.cents:''));"""),
 ("    return cash(-s.n,'اشتراك '+s.name,s.key);","""    if(s.cents){
      need4_(state.fx>0,'اضبط سعر الدولار أولاً.');
      const r=cashRow_({amount:-s.n,note:'اشتراك '+s.name,wallet:w,bill:s.key,rate:state.fx},stamp,mid);
      if(w==='دولار'){r[9]='USD';r[10]=-s.cents/100}else wallet();
      r[6]='اشتراكات';
      return {index:db.rows.length,row:r};
    }
    return cash(-s.n,'اشتراك '+s.name,s.key);""")
])
edit('server.js',[
 ('c.backups,db.rows','c.backups,c.plan5,db.rows'),
 ('      else if(plan.backups)',"""      else if(plan.plan5){p.setProperty('plan5',plan.plan5);c.plan5=plan.plan5}
      else if(plan.backups)"""),
 ("const label={saving", "const label={available:'المتاح للصرف',insights:'تحليل الصرف',calendar:'التقويم المالي',split:'توزيع الدخل',alerts:'التنبيهات',saving"),
 ("const map={'التوفير'", "const map={'المتاح للصرف':'available','التحليل':'insights','تحليل الصرف':'insights','التقويم':'calendar','التقويم المالي':'calendar','توزيع الدخل':'split','التنبيهات':'alerts','التوفير'")
])
edit('demo.js',[(" if(x.backups)"," if(x.plan5)prefs.plan5=x.plan5;\n if(x.backups)")])
