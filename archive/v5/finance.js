function validSplit5_(v){return Array.isArray(v)&&v.length===4&&v.every(x=>Number.isInteger(x)&&x>=0&&x<=100)&&v.reduce((a,b)=>a+b,0)===100}
function prefs5_(c){
  let p={};try{p=JSON.parse(c.plan5||'{}')||{}}catch(e){}
  return {percent:validSplit5_(p.percent)?p.percent:[50,20,20,10],
    reserve:Number.isSafeInteger(p.reserve)&&p.reserve>=0?p.reserve:null,
    undated:p.undated!==false,alerts:p.alerts!==false};
}
function splitText5_(n,c){
  const p=prefs5_(c).percent,parts=split5_(n,p);
  return '\nاقتراح توزيع · بدون تحويل\n'+['مصاريف','توفير','تطوير الشغل','طوارئ'].map((name,i)=>name+' '+p[i]+'% · '+money_(parts[i])).join('\n');
}
function enrich5_(m,db,c){
  const day=m.day,month=day.slice(0,7),prefs=prefs5_(c),end=addDays5_(day,29);
  m.prefs=prefs;
  const dates=subscriptionDates5_(m,'2000-01-01',end);
  const loans=m.loans.filter(d=>!d.closed&&d.left&&d.side==='علي'&&(d.due?d.due<=end:prefs.undated));
  const total=(xs,fn)=>xs.reduce((a,x)=>a+fn(x),0);
  const active=m.subs.filter(s=>!s.stopped);
  const annual=total(active,s=>s.n*(12/s.months));
  const subs=total(dates,s=>s.n),debts=total(loans,d=>d.left);
  const savings=prefs.reserve===null?(m.goal?m.goal.saved:0):prefs.reserve;
  const available=m.total-subs-debts-savings,cap=Math.max(0,Math.floor(available/30));
  const rows=m.rows.filter(r=>!r.deleted&&r.day<=day),expenses=rows.filter(r=>r.n<0);
  const first=rows.reduce((f,r)=>r.day<f?r.day:f,day);
  const days=Math.min(30,distance5_(first,day)+1);
  const ordinary=-total(expenses.filter(r=>!r.ref&&r.day>=addDays5_(day,-29)),r=>r.n);
  const runway=available<=0?0:ordinary?Math.floor(available*days/ordinary):null;
  m.plan={end,subs,debts,savings,available,cap,days,runway,ordinary,annual,monthly:Math.round(annual/12),
    loanIds:loans.map(d=>d.id),unpaid:total(dates.filter(x=>x.date<=day),x=>x.n),dates};
  const recent=expenses.filter(r=>r.day>=addDays5_(day,-89));
  const repeats=new Map(),groups=new Map();
  for(const r of recent){
    const key=title_(r.name).toLowerCase();
    const rec=repeats.get(key)||{name:r.name,days:new Set(),n:0};
    rec.days.add(r.day);rec.n-=r.n;repeats.set(key,rec);
  }
  for(const r of expenses.filter(x=>x.day.startsWith(month))){
    const cat=r.category||'أخرى';groups.set(cat,(groups.get(cat)||0)-r.n);
  }
  const byMonth=Array.from({length:4},(_,i)=>{
    const key=shift_(month,-i),cut=when_(key,Number(day.slice(-2)));
    const list=expenses.filter(x=>x.day.startsWith(key));
    return {key,spent:-total(list,x=>x.n),same:-total(list.filter(r=>r.day<=cut),r=>r.n),cut,covered:first<=key+'-01',seen:first<=cut};
  });
  const week=n=>-total(recent.filter(r=>r.day>=addDays5_(day,-6-n)&&r.day<=addDays5_(day,-n)),r=>r.n);
  const prev=week(7),current=week(0),enough=first<=addDays5_(day,-13);
  const delta=prev&&enough?Math.round((current-prev)*100/prev):null;
  m.stats={byMonth,first,prev,current,delta,enough,groups:[...groups].sort((a,b)=>b[1]-a[1]),
    repeated:[...repeats.values()].filter(x=>x.days.size>=3).map(x=>({...x,days:x.days.size})).sort((a,b)=>b.n-a.n).slice(0,8),
    jobs:jobStats_(db.rows,month).types.slice(0,6),bestAll:jobStats_(db.rows,'').types.slice(0,3)};
  const alerts=[];
  for(const sub of active){
    const list=dates.filter(x=>x.id===sub.id),late=list.filter(x=>x.date<=day);
    if(late.length)alerts.push('اشتراك '+sub.name+' · '+late.length+' دفعة مستحقة · '+money_(late.length*sub.n)+' من '+late[0].date);
    const soon=list.find(x=>x.date===addDays5_(day,3));
    if(soon)alerts.push('بعد 3 أيام يتجدّد '+sub.name+' · '+money_(sub.n)+' · '+soon.date);
  }
  for(const d of m.loans)if(!d.closed&&d.left&&d.due&&d.due<=day)
    alerts.push('دين '+d.side+' · '+d.name+' · '+money_(d.left)+' · '+d.due);
  for(const f of m.fees)if(!f.closed&&f.left&&f.due&&f.due<=day)
    alerts.push('أجر '+f.name+' · '+money_(f.left)+' · '+(f.due===day?'موعده اليوم':'متأخر '+distance5_(f.due,day)+' يوم'));
  if(enough&&prev>0&&current>=prev*1.25)alerts.push('صرف آخر 7 أيام زاد '+delta+'% عن الـ7 قبلها · '+money_(current));
  if(available<0)alerts.push('ينقصك '+money_(-available)+' لتغطية المبالغ المحجوزة.');
  else if(rows.length&&runway!==null&&runway<=10&&(days>=7||available===0))
    alerts.push(available===0?'المتاح للصرف صفر.':'المتاح يكفي تقريباً '+(runway===0?'أقل من يوم':runway+' يوم')+' حسب صرفك العادي.');
  m.alerts=alerts;
  return m;
}
