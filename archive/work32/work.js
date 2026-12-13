// Cash is stored in the existing ledger. An open fee never changes the wallets.
// Descriptions use "work type / project". A fee payment has a unique link in column M.
function title_(s){return String(s).trim().replace(/\s+/g,' ').replace(/\s*\/\s*/g,' / ');}
function workName_(text){
  const name=title_(text),parts=name.split(' / ');
  return name.length<=70 && parts.length<=2 && parts.every(valid_) ? name : '';
}
function personal_(s){
  return /^(شخصي|هدية|هديه|هدايا|قرض|دين|تسديد|استرجاع|تحويل|سلفة|سلفه|إرجاع|ارجاع|مساعدة|تعويض|راتب|راتبي)(?:\s|$)/.test(s);
}
function link_(r){return /^fee:\d+$/.test(String(r[12]||''));}
function workOf_(r){
  if(r[4] || !r[1] || (r[12]&&!link_(r))) return null;
  let name=title_(r[2]);
  if(personal_(name)) return null;
  if(r[1]<0){
    if(/^تكلفة /.test(name)) name=name.slice(6).trim();
    else if(!name.includes(' / ')) return null;
  }
  if(!name) return null;
  return {name,type:name.split(' / ')[0]};
}
function jobStats_(rows,period){
  const projects=new Map(), types=new Map();
  let income=0,cost=0;
  for(const r of rows){
    if(!String(r[0]).startsWith(period)) continue;
    const job=workOf_(r);
    if(!job) continue;
    const n=Number(r[1]);
    if(n>0) income+=n; else cost-=n;
    for(const [map,key] of [[projects,job.name],[types,job.type]]){
      const item=map.get(key)||{name:key,income:0,cost:0,net:0};
      if(n>0) item.income+=n; else item.cost-=n;
      item.net+=n;map.set(key,item);
    }
  }
  const sorted=m=>Array.from(m.values()).sort((a,b)=>b.net-a.net || b.income-a.income);
  return {projects:sorted(projects),types:sorted(types),income,cost,net:income-cost};
}
function fees_(db){
  const fees=new Map();
  for(const r of db.log){
    if(r[2]==='أجر مستحق'){
      const id=String(r[6]);
      fees.set(id,{id,day:r[0],name:r[3],total:Number(r[4]),paid:0,closed:false});
    }
    if(r[2]==='إغلاق مستحق' && fees.has(String(r[5]))) fees.get(String(r[5])).closed=true;
  }
  for(const r of db.rows){
    if(r[4]||!link_(r)) continue;
    const f=fees.get(r[12].slice(4));
    if(f) f.paid+=Number(r[1]);
  }
  return [...fees.values()].map(f=>({...f,left:f.closed?0:f.total-f.paid}));
}
function feeList_(db,filter=''){
  const open=fees_(db).filter(f=>f.left>0 && (!filter||f.name.includes(filter)));
  const total=open.reduce((a,f)=>a+f.left,0);
  return ['🧾 باقي إلك '+money_(total)+' · '+open.length+' مستحق',
    ...open.slice(-20).reverse().map(f=>'#'+f.id+' · '+f.name+' · '+f.day+'\nباقي '+money_(f.left)+' من '+money_(f.total)),
    open.length>20?'عرضت آخر 20. دز «مستحقاتي تصميم» للبحث بالاسم.':'',
    'إضافة «مستحق 50000 تصميم / محل علي»\nقبض جزء «قبض 123 20000» أو الباقي «قبض 123». استعمل رقم المستحق.'].filter(Boolean).join('\n');
}
function firstDay_(rows,day){
  return rows.reduce((d,r)=>!r[4] && r[0] && r[0]<d?String(r[0]):d,day);
}
function span_(start,end){return Math.round((Date.parse(end)-Date.parse(start))/86400000)+1;}
function averages_(rows,day){
  const start=firstDay_(rows,day), days=span_(start,day);
  const months=(+day.slice(0,4)-Number(start.slice(0,4)))*12+Number(day.slice(5,7))-Number(start.slice(5,7))+1;
  const t=jobStats_(rows.filter(r=>r[0]<=day),'');
  return {start,days,months,daily:Math.round(t.income/days),monthly:Math.round(t.income/months),income:t.income};
}
function runway_(db,c,day){
  const cutoff=new Date(Date.parse(day)-29*86400000).toISOString().slice(0,10);
  const first=firstDay_(db.rows,day), start=first>cutoff?first:cutoff;
  const days=span_(start,day), balance=wallets_(db,c).total;
  const spent=totals_(db.rows.filter(r=>r[0]>=start && r[0]<=day),'').spent;
  const left=balance<=0?0:spent?Math.floor(balance*days/spent):null;
  const label=left===null?'بعد ماكو صرف مسجّل حتى نقدّر المدّة':balance<=0?'ماكو رصيد موجب':left===0?'الرصيد يكفي أقل من يوم':'رصيدك يكفي تقريباً '+left+' يوم';
  return {label,start,days,balance,spent,left,avg:Math.round(spent/days)};
}
function workReport_(db,key,projects){
  const stats=jobStats_(db.rows,key), top=stats.types[0];
  const lines=['💼 '+(projects?'المشاريع':'أنواع الشغل')+' · '+(key||'كل السجل'),
    'مقبوض '+money_(stats.income)+'\nتكاليف '+money_(stats.cost)+'\nصافي محقّق '+money_(stats.net)];
  if(top && top.net>0) lines.push('🏆 أعلى صافي حسب النوع · '+top.name+' · '+money_(top.net));
  const list=projects?stats.projects:stats.types;
  if(!list.length) lines.push('دز مثلاً ‎+150000 تصميم أو ‎+150000 تصميم / محل علي');
  for(const a of list){
    const line='\n'+a.name+'\n'+money_(a.income)+' مقبوض − '+money_(a.cost)+' تكاليف\nالصافي '+money_(a.net);
    if(lines.join('\n').length+line.length>3650){lines.push('باقي النتائج بملف السنة.');break;}
    lines.push(line);
  }
  lines.push('الأجور غير المقبوضة تظهر في «مستحقاتي» فقط.');
  return lines.join('\n');
}
function jobs_(db,c,s,raw,stamp,mid){
  const day=stamp.slice(0,10),month=day.slice(0,7);
  let m;
  if((m=/^تصنيف #?(\d+(?:-\d+)?) (.+)$/.exec(s))){
    const i=db.rows.findIndex(a=>String(a[3])===m[1] && !a[4]);
    let name=workName_(m[2]);
    if(i<0||!name) return message_('راجع رقم الحركة والاسم. مثال «تصنيف 5 تصميم / محل علي».');
    const r=db.rows[i].slice();
    if(r[12]) return message_('ما يتغير تصنيف دفعة مستحق أو فاتورة مرتبطة.');
    if(r[1]<0&&!personal_(name)&&!name.includes(' / ')&&!name.startsWith('تكلفة ')) name='تكلفة '+name;
    if(name.length>70)return message_('اختصر الاسم.');
    r[2]=name;r[6]=category_(name,r[1]);r[7]=mid;
    ledgerWrite_(db,i,r);
    return message_('غيّرت وصف الحركة فقط بدون تغيير الرصيد.\n'+rowText_(r));
  }
  if(['شغلي','اعمالي','أعمالي'].includes(s)) return message_([
    '💼 سجّل كل شغل باسمه، وخلي اسم المشروع بعد / إذا تحب.',
    '‎+150000 تصميم / محل علي',
    '‎-25000 تصميم / محل علي',
    'أو دز المبلغ وحده، وبعد السؤال اكتب «تصميم / محل علي».',
    'لشغل بدون اسم مشروع دز ‎+150000 تصميم و‎-25000 تكلفة تصميم.',
    'لحركة قديمة «تصنيف 5 تصميم / محل علي» يبدّل الوصف بدون تغيير الرصيد.',
    'مبلغ شخصي؟ اكتب ‎+5000 شخصي هدية.',
    '«أرباحي» حسب النوع، «مشاريعي» بالتفصيل، «مشروع تصميم / محل علي» لواحد محدد.',
    '«مستحقاتي» للأجور غير المقبوضة. «متوسط دخلي» و«شكد تكفيني».'].join('\n'));
  if(['شكد تكفيني','شكد تكفيني؟','تكفيني','المتاح اليوم'].includes(s)||s.startsWith('راتبي يوم ')){
    const x=runway_(db,c,day);
    return message_('⏳ '+x.label+'\nرصيد المحافظ '+money_(x.balance)+'\nصرف '+money_(x.spent)+' من '+x.start+' إلى '+day+
      '\nمعدل اليوم '+money_(x.avg)+' على '+x.days+' يوم\nيشمل التكاليف وأيام الصرف صفر. التقدير يفترض نفس الصرف وبدون دخل جديد.'+
      (x.days<7?'\nالعينة أقل من أسبوع، فالتقدير أولي.':''));
  }
  if(['متوسط دخلي','معدل دخلي','متوسط الدخل'].includes(s)){
    const a=averages_(db.rows,day);
    return message_('📊 دخل الشغل المقبوض من '+a.start+' إلى '+day+'\nالإجمالي '+money_(a.income)+
      '\nمتوسط اليوم '+money_(a.daily)+' على '+a.days+' يوم\nمتوسط الشهر '+money_(a.monthly)+' على '+a.months+
      ' شهر\nقبل التكاليف. يشمل الأيام والأشهر بدون دخل، والشهر الجزئي ينحسب شهر.');
  }
  if((m=/^(أرباحي|ارباحي|مشاريعي|مصادر الدخل)(?: (الكل|السنة|\d{4}(?:-(?:0[1-9]|1[0-2]))?))?$/.exec(s))){
    const key=m[2]==='الكل'?'':m[2]==='السنة'?day.slice(0,4):m[2]||month;
    return message_(workReport_(db,key,m[1]==='مشاريعي'));
  }
  if((m=/^مشروع (.+)$/.exec(s))){
    const name=title_(m[1]),item=jobStats_(db.rows,'').projects.find(a=>a.name===name);
    const fees=fees_(db).filter(f=>f.name===name);
    if(!item&&!fees.length) return message_('ما لكيت هالمشروع. راجع «مشاريعي الكل» أو «مستحقاتي».');
    const t=item||{income:0,cost:0,net:0};
    return message_('📁 '+name+' · من البداية\nمقبوض '+money_(t.income)+'\nتكلفة '+money_(t.cost)+'\nصافي محقّق '+money_(t.net)+
      '\nباقي إلك '+money_(fees.reduce((n,f)=>n+f.left,0)));
  }
  if((m=/^مستحقاتي(?: (.+))?$/.exec(s)))return message_(feeList_(db,m[1]?title_(m[1]):''));
  if((m=/^مستحق ([\d,]+) (.+)$/.exec(s))){
    const n=number_(m[1]),name=workName_(m[2]);
    if(!n || !name || personal_(name)) return message_('دز الأجر بالدينار واسم الشغل مثل «مستحق 50000 تصميم / محل علي».');
    event_(db,stamp,mid,'أجر مستحق',name,n);
    return message_('🧾 مستحق #'+mid+' · '+name+' · '+money_(n)+'\nما تغيّر رصيدك. من تستلم كامل المبلغ دز «قبض '+mid+'». للجزء اكتب الرقم وبعده المبلغ. لا تسجّله مرة ثانية بالموجب.');
  }
  if((m=/^(قبض|إلغاء مستحق|الغاء مستحق) #?(\d+)(?: ([\d,]+))?$/.exec(s))){
    const f=fees_(db).find(f=>f.id===m[2]);
    if(!f||!f.left) return message_('ما لكيت مستحق مفتوح بهذا الرقم. راجع «مستحقاتي».');
    if(m[1]!=='قبض'){
      if(m[3]||f.paid) return message_('الإلغاء لمستحق بدون دفعات فقط. راجع الدفعات المسجّلة أولاً.');
      event_(db,stamp,mid,'إغلاق مستحق',f.name,0,f.id);
      return message_('لغيت المستحق #'+f.id+' بدون تغيير الرصيد.');
    }
    const amount=m[3]?number_(m[3]):f.left;
    if(!amount||amount>f.left) return message_('المبلغ لازم يكون موجب وما يتجاوز الباقي '+money_(f.left));
    const row=cashRow_({amount,note:f.name,wallet:c.wallet,bill:'fee:'+f.id},stamp,mid);
    const reply=saveCash_(db,c,row);
    reply.text+='\nباقي من المستحق #'+f.id+' · '+money_(f.left-amount);
    return reply;
  }
  if((m=/^تكلفة ([\d,]+) (.+)$/.exec(s))){
    const n=number_(m[1]),name=workName_(m[2]);
    if(!n || !name || name.length>64 || personal_(name))return message_('مثال «تكلفة 25000 تصميم / محل علي».');
    return saveCash_(db,c,cashRow_({amount:-n,note:'تكلفة '+name,wallet:c.wallet},stamp,mid));
  }
  if(/^(مستحق|قبض|تكلفة|مشروع|أرباحي|مشاريعي|إلغاء مستحق|الغاء مستحق)( |$)/.test(s))
    return message_('راجع الصيغة. دز «شغلي» للأمثلة أو «مستحقاتي» للأجور.');
  return null;
}
function workPdf_(db,year){
  const t=jobStats_(db.rows,year);
  const table=items=>'<table><tr><th>الاسم</th><th>المقبوض</th><th>الكلفة</th><th>الصافي</th></tr>'+
    items.map(r=>'<tr><td>'+esc_(r.name)+'</td><td>'+money_(r.income)+'</td><td>'+money_(r.cost)+'</td><td>'+money_(r.net)+'</td></tr>').join('')+'</table>';
  return t.types.length?'<div style="page-break-before:always"><h2>أرباح الشغل · '+year+'</h2><p>صافي المقبوض بعد التكاليف '+money_(t.net)+'</p>'+
    table(t.types)+'<h2>المشاريع</h2>'+table(t.projects)+'</div>':'';
}
