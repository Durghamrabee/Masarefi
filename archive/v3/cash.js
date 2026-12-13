const W=['كاش','كي كارد','زين كاش','دولار'];
const FMT=['@','+#,##0;[Red]-#,##0;0','@','@','0','@','@','0','@','@','#,##0','0','@'];
function admin_(){
  const who=Session.getActiveUser().getEmail();
  if(!who || who!==Session.getEffectiveUser().getEmail()) throw Error('لصاحب المشروع فقط.');
}
function wallets_(db,c){
  const w=Object.fromEntries(W.map(x=>[x,0]));
  const openings={};
  for(const r of db.log){
    if(r[2]==='افتتاحي') openings[r[3]]=r[4];
    if(r[2]==='تحويل'){w[r[3]]-=r[4];w[r[5]]+=r[4];}
  }
  for(const key of W) w[key]+=openings[key]||0;
  for(const r of db.rows) if(!r[4]) w[r[8]||'كاش']+=r[9]==='USD'?Number(r[10]):Number(r[1]);
  const total=w['كاش']+w['كي كارد']+w['زين كاش']+w['دولار']*Number(c.fx||0);
  return {w,total,openings};
}
function balance_(db,c){
  const {w,total}=wallets_(db,c);
  return ['💰 رصيدك مع الترحيل',...W.map(k=>k+'  '+(k==='دولار'?w[k]+' $':money_(w[k]))),
    'المجموع '+money_(total), c.fx?'الدولار '+money_(Number(c.fx)):'للدولار اكتب «سعر 1500» حسب السعر عندك.',
    'المحفظة الحالية '+(c.wallet||'كاش')].join('\n');
}
function parseCash_(text,c){
  const usd=/^[+-]\s*[\d,]+\s*(?:\$|دولار)(?:\s|$)/.test(text);
  const entry=readAmount_(usd?text.replace(/\s*(?:\$|دولار)(?=\s|$)/,''):text);
  if(!entry) return null;
  entry.wallet=c.wallet||'كاش';
  if(usd){
    if(!c.fx || Math.abs(entry.amount)*Number(c.fx)>1e12) return null;
    entry.wallet='دولار'; entry.usd=entry.amount; entry.rate=Number(c.fx); entry.amount*=entry.rate;
  }
  return entry;
}
function cashRow_(e,stamp,id){
  return [stamp.slice(0,10),e.amount,e.note,id,'',stamp.slice(11),category_(e.note,e.amount),'',
    e.wallet||'كاش',e.usd?'USD':'IQD',e.usd||e.amount,e.rate||'',e.bill||''];
}
function when_(month,d){
  const [y,m]=month.split('-').map(Number);
  return month+'-'+String(Math.min(d,new Date(Date.UTC(y,m,0)).getUTCDate())).padStart(2,'0');
}
function shift_(month,n){
  const [y,m]=month.split('-').map(Number);
  return new Date(Date.UTC(y,m-1+n,1)).toISOString().slice(0,7);
}
function bills_(db,day){
  const month=day.slice(0,7), list=new Map();
  for(const r of db.log){
    if(r[0]>day) continue;
    if(r[2]==='التزام') list.set(r[3],{name:r[3],n:r[4],due:when_(month,Number(r[5]))});
    if(r[2]==='إيقاف التزام') list.delete(r[3]);
  }
  const paid=new Set(db.rows.filter(r=>!r[4] && r[12]).map(r=>r[12]));
  return [...list.values()].map(b=>({...b,key:month+'|'+b.name,paid:paid.has(month+'|'+b.name)}));
}
function safe_(db,c,day){
  const payday=Number(c.payday||1), month=day.slice(0,7);
  let until=when_(month,payday);
  if(until<=day) until=when_(shift_(month,1),payday);
  const days=(Date.parse(until)-Date.parse(day))/86400000;
  const next=shift_(month,1)+'-01';
  const bills=bills_(db,day).concat(next<until?bills_(db,next):[]);
  const reserved=bills.filter(b=>!b.paid && b.due<until).reduce((a,b)=>a+b.n,0);
  const available=wallets_(db,c).total-reserved;
  return {days,until,reserved,daily:Math.max(0,Math.floor(available/days))};
}
function billsText_(db,day){
  const list=bills_(db,day).map(b=>(b.paid?'✅ ':'▫️ ')+b.name+' · '+money_(b.n)+' · '+b.due);
  return ['التزامات الشهر',...list,'«التزام انترنت 35000 15» شهرياً يوم 15.','«دفع انترنت» ثم أكّد الخصم. «إيقاف التزام انترنت» يلغي التكرار.'].join('\n');
}
function v3_(db,c,s,raw,stamp,mid){
  const day=stamp.slice(0,10),p=props_(),month=day.slice(0,7);
  let m;
  if(s==='لوحة التحكم'||s==='/app') return {text:'لوحة خاصة بحسابك. لا تشارك رابطها.',panel:true};
  if(s==='المحافظ') return message_(balance_(db,c)+'\n\nافتتاحي كاش 100000\nمطابقة كاش 120000\nمحفظة كي كارد\nتحويل 20000 من كاش إلى زين كاش\nسعر 1500\n+100$ هدية\n«افتتاحي» لما قبل كل القيود و«مطابقة» لرصيدك الحالي.');
  if((m=/^سعر ([\d,]+)$/.exec(s))){
    const r=number_(m[1]);
    if(!r || r>100000) return message_('اكتب سعر دولار واحد بالدينار.');
    p.setProperty('fx',String(r));return message_('الدولار '+money_(r)+'، يبقى سعر الحركات القديمة محفوظ.');
  }
  if((m=/^محفظة (كاش|كي كارد|زين كاش)$/.exec(s))){
    p.setProperty('wallet',m[1]);return message_('الحركات بالدينار من الآن على '+m[1]+'. للدولار أضف $ بعد الرقم.');
  }
  if((m=/^(افتتاحي|مطابقة) (كاش|كي كارد|زين كاش|دولار) ([\d,]+)$/.exec(s))){
    const k=m[2], n=number_(m[3]), view=wallets_(db,c);
    if(!Number.isFinite(n) || (k==='دولار' && (!c.fx || n*c.fx>1e12))) return message_('تأكد من المبلغ وسعر الدولار.');
    const base=m[1]==='افتتاحي'?n:n-view.w[k]+(view.openings[k]||0);
    event_(db,stamp,mid,'افتتاحي',k,base);
    return message_('تم اعتماد الرصيد بدون إضافته للدخل.\n'+balance_(db,c));
  }
  if((m=/^تحويل ([\d,]+) من (كاش|كي كارد|زين كاش) (?:الى|إلى) (كاش|كي كارد|زين كاش)$/.exec(s))){
    const n=number_(m[1]);
    if(!n || m[2]===m[3] || n>wallets_(db,c).w[m[2]]) return message_('راجع المبلغ والمحفظتين والرصيد المتوفر.');
    event_(db,stamp,mid,'تحويل',m[2],n,m[3]);
    return message_('سجلت التحويل الداخلي فقط.\n'+balance_(db,c));
  }
  if((m=/^راتبي يوم (\d{1,2})$/.exec(s))){
    if(+m[1]<1||+m[1]>31) return message_('يوم الراتب بين 1 و31.');
    p.setProperty('payday',m[1]); c.payday=m[1]; s='المتاح اليوم';
  }
  if(s==='المتاح اليوم'){
    const a=safe_(db,c,day);
    return message_('مقترح يومي '+money_(a.daily)+'\n'+a.days+' يوم لغاية '+a.until+'\nمحجوز للالتزامات '+money_(a.reserved)+'\nيُحسب من الرصيد الحالي حتى الراتب. للتغيير «راتبي يوم 25».');
  }
  if(s==='الالتزامات') return message_(billsText_(db,day));
  if((m=/^التزام (.+) ([\d,]+) (\d{1,2})$/.exec(s))){
    if(!valid_(m[1])||!number_(m[2])|| +m[3]<1 || +m[3]>31) return message_('مثال «التزام انترنت 35000 15».');
    event_(db,stamp,mid,'التزام',m[1],number_(m[2]),m[3]);
    return message_(billsText_(db,day));
  }
  if((m=/^(دفع|إيقاف التزام|ايقاف التزام) (.+)$/.exec(s))){
    const b=bills_(db,day).find(x=>x.name===m[2]);
    if(!b) return message_('ما لكيت الالتزام.');
    if(m[1]!=='دفع'){
      event_(db,stamp,mid,'إيقاف التزام',b.name,0);return message_('توقف تكرار '+b.name);
    }
    if(b.paid) return message_('مدفوع لهذا الشهر.');
    return preview_([{amount:-b.n,note:b.name,wallet:c.wallet,bill:b.key}],stamp);
  }
  if(s==='التحليل'||s==='التحديات') return message_(analysis_(db,c,day));
  if(s==='النسخ') return message_('نسخة أسبوعية مستقلة بملفات Google. اكتب «نسخة الآن» أو «نسخ إيقاف» أو «نسخ تشغيل».\n'+(c.lastBackup||''));
  if(/^نسخ (تشغيل|إيقاف|ايقاف)$/.test(s)){
    p.setProperty('backups',s==='نسخ تشغيل'?'on':'off');return message_('تم ضبط '+s);
  }
  if(s==='نسخة الآن') return message_(backup_(c,day));
  if(s==='ملف السنة'||/^ملف \d{4}$/.test(s)) return {text:'أجهز تقرير السنة بصيغة PDF.',pdf:s==='ملف السنة'?day.slice(0,4):s.slice(-4)};
  if(s==='وسائط') return message_('لتحليل الصورة أو البصمة فعّل GEMINI_API_KEY وGEMINI_MODEL بخصائص المشروع. لن يرسل الملف إلى Gemini إلا بعد موافقتك. راجع المبالغ قبل التأكيد.');
  if(/^[+-].*(دولار|\$)/.test(raw) && !c.fx) return message_('حدد سعر دولار واحد قبل التسجيل، مثلاً «سعر 1500».');
  return null;
}
