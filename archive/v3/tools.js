function analysis_(db,c,day){
  const month=day.slice(0,7),start=month+'-01',prev=shift_(month,-1);
  const n=Math.min(+day.slice(-2),+when_(prev,31).slice(-2));
  const comparable=db.rows.filter(r=>+String(r[0]).slice(-2)<=n);
  const now=totals_(comparable,month),before=totals_(comparable,prev),t=totals_(db.rows,month);
  const lines=['📊 '+month+' · مقارنة أول '+n+' أيام'];
  if(before.spent){
    const delta=now.spent-before.spent;
    lines.push((delta===0?'ما تغيّر الصرف':(delta>0?'زاد':'قلّ')+' الصرف '+Math.round(100*Math.abs(delta)/before.spent)+'%')+' مقارنة بالشهر السابق.');
    const old=Object.fromEntries(before.groups);
    const diff=now.groups.map(([k,v])=>[k,v-(old[k]||0)]).sort((a,b)=>b[1]-a[1]);
    if(diff.length && diff[0][1]>0) lines.push('أكبر زيادة مسجّلة · '+diff[0][0]+' '+money_(diff[0][1]));
  } else lines.push('ماكو صرف مسجّل للفترة المقابلة حتى نقارن.');
  const active=db.rows.filter(r=>!r[4] && r[0]<=day);
  const first=active.reduce((a,r)=>a<r[0]?a:r[0],day);
  const begin=first>start?first:start;
  const days=new Set(active.filter(r=>r[1]<0 && r[0]>=begin).map(r=>r[0]));
  const complete=(Date.parse(day)-Date.parse(begin))/86400000;
  const free=complete-days.size+(days.has(day)?1:0);
  const limit=budget_(db,month),g=goal_(db);
  lines.push('🏆 أيام مكتملة بلا صرف مسجّل من '+begin+' · '+free+' من '+complete,
    days.has(day)?'تحدي اليوم يتجدّد باچر.':'تحدي اليوم · كمّل اليوم بدون صرف.');
  const weekStart=new Date(Date.parse(day)-6*86400000).toISOString().slice(0,10);
  const extras=new Set(active.filter(r=>r[0]>=weekStart && r[1]<0 && ['كوفي','ترفيه'].includes(r[6]||category_(String(r[2]),r[1]))).map(r=>r[0]));
  const recorded=1+Math.min(6,(Date.parse(day)-Date.parse(first))/86400000);
  lines.push('تحدّي أسبوع بلا كوفي أو ترفيه · '+(recorded-extras.size)+' أيام من '+recorded+' حسب السجل حتى الآن.');
  if(!g) lines.push('لتحدّي المليون اكتب «هدف المليون 1000000».');
  if(limit) lines.push('استخدمت '+Math.round(100*t.spent/limit)+'% من سقف الشهر.');
  if(g) lines.push('هدف '+g.name+' · '+Math.floor(g.saved*100/g.amount)+'%');
  if(t.spent) lines.push('تقليل صرف هذا الشهر 10% يوفّر '+money_(Math.round(.1*t.spent)));
  return lines.join('\n');
}
function backup_(c,day){
  const book=SpreadsheetApp.openById(c.book);
  const copy=book.copy('مصاريفي • نسخة '+stamp_(new Date()));
  const label='آخر نسخة '+day+'\n'+copy.getUrl();
  props_().setProperties({lastBackup:label,backupDay:day});
  return label;
}
function periodic_(c,day,hour){
  const p=props_(),year=String(+day.slice(0,4)-1);
  if(c.backups!=='off' && hour>=6 && (!c.backupDay || Date.parse(day)-Date.parse(c.backupDay)>=604800000) && c.backupAttempt!==day){
    p.setProperty('backupAttempt',day);
    try{backup_(c,day);}catch(e){send_(c,'تعذّرت النسخة الأسبوعية. تحقق من مساحة حسابك ثم اكتب «نسخة الآن».',keys_(c.pending));}
  }
  if(day.slice(5,7)==='01' && hour>=8 && !(c.annual||'').startsWith(year) && c.v3Since.slice(0,4)<=year){
    const db=open_(c);
    if(sendPdf_(c,db,year)) p.setProperty('annual',year);
    else p.setProperty('annual',year+'-failed');
  }
}
function esc_(s){return String(s).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;');}
function pdfHtml_(db,year){
  const t=totals_(db.rows,year);
  let top=0,peak='',body='';
  for(let i=1;i<=12;i++){
    const key=year+'-'+String(i).padStart(2,'0'), x=totals_(db.rows,key);
    if(x.spent>top){peak=key;top=x.spent;}
    body+='<tr><td>'+key+'</td><td>'+money_(x.income)+'</td><td>'+money_(x.spent)+'</td><td>'+money_(x.net)+'</td></tr>';
  }
  return '<!doctype html><html dir="rtl" lang="ar"><meta charset="utf-8"><style>@page{size:A4;margin:16mm}body{font:14px Arial,sans-serif;color:#163e38}header{background:#103f36;color:white;padding:16px}table{width:100%;border-collapse:collapse}td,th{padding:8px;text-align:right;border-bottom:1px solid #cce0db}th{background:#daeee7}p{line-height:1.8}</style><body><header><h1>مصاريفي | '+year+'</h1>الدخل '+money_(t.income)+'　 •　 الصرف '+money_(t.spent)+'　 •　 الصافي '+money_(t.net)+'</header>'+
    '<p>عدد العمليات '+t.count+' · '+(top?'أعلى شهر صرفاً '+peak+' · أكبر تصنيف '+esc_(t.groups[0][0]):'بدون مصاريف')+'</p>'+
    '<table><tr><th>الشهر</th><th>الدخل</th><th>الصرف</th><th>الصافي</th></tr>'+body+'</table><p>'+
    t.groups.map(a=>esc_(a[0])+' '+money_(a[1])).join('　•　')+'</p><small>توقيت بغداد · '+stamp_(new Date())+' · الصافي يخص حركات السنة فقط. التحويلات والأرصدة الافتتاحية مستبعدة.</small></body></html>';
}
function sendPdf_(c,db,year){
  try{
    const pdf=HtmlService.createHtmlOutput(pdfHtml_(db,year)).getAs('application/pdf').setName('Masarefi-'+year+'.pdf');
    api_(c,'sendDocument',{caption:'التقرير المالي '+year},pdf);
    return true;
  }catch(e){
    send_(c,'تعذّر إنشاء PDF. أعد المحاولة لاحقاً بكتابة «ملف '+year+'».\n'+summary_(db.rows,year),keys_(c.pending));
    return false;
  }
}
