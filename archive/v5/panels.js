const labels5=['المصاريف','التوفير','تطوير الشغل','الطوارئ'],colors5=['#107665','#dfaa3f','#7470c9','#df7059'];
const dollars5=cents=>'<bdi class="num5">$'+(cents/100).toFixed(2)+'</bdi>';
const help5=s=>'<p class="quiet">'+s+'</p>',bill5=s=>'<div class="v5bill">'+s+'</div>';
const amount5=s=>s.cents?dollars5(s.cents)+' <small>حوالي '+money(s.n)+'</small>':money(s.n);
const next5=s=>s.remaining<0?'متأخر '+(-s.remaining)+' يوم':s.remaining===0?'مستحق اليوم':'باقي '+s.remaining+' يوم';
function hero5(label,val,body){return '<div class="fivehead"><small>'+label+'</small><h2>'+val+'</h2>'+body+'</div>'}
function choose5(kind,id){go(kind);record(id)}
function drill5(k,i,name,txt,n){
 return button('<span class="info">'+esc(name)+'<small>'+txt+'</small></span>'+money(n)+icon('left'),"choose5('"+k+"',"+i+")",'item');
}
function stack5(vals){
 const total=vals.reduce((a,b)=>a+b,0)||1;
 return '<div class="tinybar">'+vals.map((v,i)=>v?'<i style="width:'+100*v/total+'%;background:'+colors5[i%4]+'"></i>':'').join('')+'</div>'
}
function available5(){
 const p=M.plan,rs=M.prefs,debts=M.loans.filter(x=>p.loanIds.includes(x.id));
 let breakdown=[['اشتراكات ودفعات متأخرة',p.subs],['ديون عليّ',p.debts],['توفير محجوز',p.savings]];
 main.innerHTML=title('المتاح للصرف',button('تعديل الحجز','hold5()','link'))+
 hero5('من اليوم لغاية '+day(p.end),moneyVal(p.available),line('مصروف اليوم المقترح',money(p.cap),'gold')+
 (p.available<0?'<small>عجز بالتغطية. ماكو مبلغ متاح حالياً.</small>':''))+
 bill5(line('إجمالي المحافظ',moneyVal(M.total))+stack5([Math.max(0,p.available),p.subs,p.debts,p.savings])+
 breakdown.map(([k,n],i)=>line('<i class="wedge" style="background:'+colors5[i+1]+'"></i>'+k,money(n))).join(''))+
 help5('المتاح ينقسم على 30 يوم. ما حسبنا أرباح متوقعة أو ديون إلك. '+(rs.undated?'حجزنا الديون اللي عليك بدون تاريخ.':'استبعدنا الديون اللي عليك بدون تاريخ.')+(rs.reserve===null?' التوفير يساوي المدّخر بالهدف الحالي.':' حجز التوفير ثابت ويغطي الهدف أيضاً.'))+
 title('الدفعات المحجوزة')+card(p.dates.map(d=>drill5('subs',d.id,d.name,day(d.date),d.n)).join('')+debts.map(d=>drill5('loans',d.id,d.name,d.due?day(d.due):'بدون تاريخ',d.left)).join(''),'ماكو استحقاقات محجوزة')+
 title('شكد يكفيني المتاح؟')+bill5(p.runway===null?'بعد ماكو صرف عادي كافي للحساب.':'حسب معدّل الصرف، '+(p.available<=0?'المتاح صفر أو أقل.':p.runway===0?'يكفي أقل من يوم.':'يكفي تقريباً '+p.runway+' يوم.')+help5('صرف عادي '+money(p.ordinary)+' خلال '+p.days+' يوم. استبعدنا دفعات الديون والاشتراكات المرتبطة حتى ما تنحسب مرتين. '+(p.days<7?'المدة بعد قصيرة والتقدير أولي.':'')))+goBtn('التقويم المالي','calendar','wide');
}
function savePrefs5(p){submit({op:'plan5',...M.prefs,...p})}
function hold5(){
 pop('تعديل الحجز','<label>مبلغ التوفير المحجوز بالدينار<input type="number" id="hold" step="1" min="0" placeholder="تلقائي من هدف التوفير" value="'+(M.prefs.reserve??'')+'"></label><small>خلّيه فارغ لاعتماد المدّخر بالهدف الحالي. اكتب صفر إذا التوفير خارج المحافظ. أي مبلغ تحدده هنا يحل محل الحجز التلقائي.</small><label class="opt5"><input id="undated" type="checkbox" '+(M.prefs.undated?'checked':'')+'>احجز الديون اللي عليّ بدون موعد</label><div id="he" class="neg"></div>'+primary('حفظ الحجز','finishHold5()'))
}
function finishHold5(){
 const el=$('#hold'),n=el.value===''?null:Number(el.value);if(!el.validity.valid||n!==null&&(!Number.isSafeInteger(n)||n<0||n>1e12)){$('#he').textContent='تأكد من مبلغ التوفير.';return}
 savePrefs5({reserve:n,undated:$('#undated').checked})
}
function portions5(n){
 const p=M.prefs.percent,parts=split5_(n,p);
 return stack5(p)+parts.map((v,i)=>line('<i class="wedge" style="background:'+colors5[i]+'"></i>'+labels5[i]+' · '+p[i]+'%',money(v),'row')).join('')+help5('اقتراح فقط. فلوسك تبقى بمحفظتك وما ينحجز شي تلقائياً.');
}
function showSplit5(id){
 const r=find(id);pop('توزيع الدخل المقترح',receipt(r)+portions5(r.n)+grid(button('تم','modal.close()','primary')+button('تعديل النسب','editSplit5()')))
}
function splitPanel5(){
 const receipts=all().filter(r=>r.n>0&&(!r.ref||r.ref.startsWith('fee:'))).reverse();
 const n=sum(receipts.filter(r=>r.day.startsWith(M.day.slice(0,7))),r=>r.n);
 main.innerHTML=title('توزيع الدخل',button('تعديل النسب','editSplit5()','link'))+
 bill5(line('إيداعات هالشهر',money(n))+portions5(n))+
 help5('حسب نسبك الحالية. تسديدات الديون والتحويل بين المحافظ مستبعدة. اضغط أي إيداع حتى تشوف اقتراحه.')+
 title('آخر الإيداعات')+card(receipts.slice(0,12).map(r=>button('<span class="info">'+esc(r.name)+caption(r)+'</span>'+signed(r.n)+icon('left'),'showSplit5('+r.id+')','item')).join(''))
}
function editSplit5(){
 pop('نسب توزيع الدخل','<div class="perc5">'+labels5.map((k,i)=>'<label>'+k+' %<input type="number" min="0" max="100" step="1" oninput="readPct5()" class="pct5" value="'+M.prefs.percent[i]+'"></label>').join('')+'</div><div class="perSum" id="sum5"></div>'+button('رجّع النسب الأصلية','resetPct5()','wide')+'<button class="wide primary" id="save5" onclick="savePrefs5({percent:readPct5()})">حفظ النسب</button>');readPct5();
}
function resetPct5(){document.querySelectorAll('.pct5').forEach((e,i)=>e.value=[50,20,20,10][i]);readPct5()}
function readPct5(){
 const p=Array.from(document.querySelectorAll('.pct5'),el=>el.value===''?NaN:Number(el.value)),v=p.reduce((a,b)=>a+b,0),ok=v===100&&p.every(x=>Number.isInteger(x)&&x>=0&&x<=100);
 $('#sum5').className='perSum '+(ok?'pos':'neg');$('#sum5').textContent=(isFinite(v)?'المجموع '+v+'%':'كمّل كل النسب')+(ok?' ✓':' · المطلوب 100% بأعداد صحيحة');$('#save5').disabled=!ok;return p
}
function insights5(){
 const a=M.stats,top=a.groups[0],max=Math.max(1,...a.byMonth.map(x=>x.spent)),best=a.jobs.find(x=>x.net>0);
 const trend=a.delta===null?'بعد ماكو فترة سابقة كافية للمقارنة.':a.delta===0?'الصرف ثابت تقريباً.':(a.delta>0?'ارتفاع ':'انخفاض ')+Math.abs(a.delta)+'% عن الأسبوع السابق.';
 main.innerHTML=title('تحليل الصرف',goBtn('التقارير','reports','link'))+
 hero5('أكبر بند صرف هالشهر',top?esc(top[0]):'ماكو صرف',line('المبلغ',money(top?top[1]:0),'gold')+line('أعلى صافي شغل',best?esc(best.name):'ماكو ربح مسجّل'))+
 title('آخر 7 أيام')+bill5(line('هالأسبوع',money(a.current))+line('الـ7 أيام قبلها',money(a.prev))+help5(trend))+
 title('المقارنة الشهرية')+card(a.byMonth.map((x,i)=>'<div class="stat">'+line(day(x.key),x.seen?money(x.spent):'ماكو سجل')+
 (x.seen?'<div class="tinybar"><i style="width:'+100*x.spent/max+'%"></i></div><small>'+(i?'لغاية يوم '+Number(x.cut.slice(8))+' · '+money(x.same):'حتى اليوم')+(!x.covered?' · سجل جزئي':'')+'</small>':'')+'</div>').join(''))+
 help5('الشريط يبيّن إجمالي الصرف المسجّل بالشهر، وتحته نفس عدد الأيام من بداية الشهر للمقارنة. يشمل التسديدات.')+
 title('أكثر التصنيفات صرفاً')+card(a.groups.slice(0,6).map(([k,n])=>line(esc(k),money(n),'stat')).join(''))+
 title('مصاريف تتكرّر')+card(a.repeated.map(x=>line(esc(x.name)+'<small>'+x.days+' أيام مختلفة</small>',money(x.n),'stat')).join(''),'ماكو وصف تكرّر بثلاثة أيام بعد')+help5('نفس الوصف في 3 أيام مختلفة على الأقل خلال آخر 90 يوم.')+
 title('أرباح الشغل هالشهر')+card(a.jobs.map(j=>line(esc(j.name)+'<small>بعد تكلفة الشغل</small>',moneyVal(j.net),'stat')).join(''))+
 title('أعلى صافي من البداية')+card(a.bestAll.filter(j=>j.net>0).map(j=>line(esc(j.name),money(j.net),'stat')).join(''),'ماكو أرباح محقّقة')+goBtn('تفاصيل المشاريع','work','wide')
}
function alerts5(){
 main.innerHTML=title('التنبيهات')+card(M.alerts.map(s=>'<div class="stat">'+esc(s)+'</div>').join(''),'ما عندك تنبيهات حالياً')+
 button(M.prefs.alerts?'إيقاف رسائل التنبيه':'تشغيل رسائل التنبيه','savePrefs5({alerts:!M.prefs.alerts})','wide primary')+
 help5('تنرسل مرة باليوم من الساعة 9 الصبح بتوقيت بغداد إذا أكو تنبيهات. الملخص الليلي منفصل.')+
 bill5('تشمل تجديد الاشتراكات قبل 3 أيام، الاستحقاقات، زيادة الصرف 25% أو أكثر، والمتاح إذا يكفي 10 أيام أو أقل. حدّد موعد الأجر حتى يصلك تنبيه بالمبلغ الباقي.')+goBtn('مواعيد الأجور','fees','wide');
}
function editFee5(i){
 const f=M.fees[i-1];
 pop('موعد استلام الأجر',box(esc(f.name))+'<label>تاريخ الاستحقاق<input id="feeDate" type="date" min="2000-01-01" max="2099-12-31" value="'+esc(f.due)+'"></label>'+primary('حفظ الموعد','feeDate5('+i+',false)')+button('إزالة الموعد','feeDate5('+i+',true)','wide'))
}
function feeDate5(id,clear){const due=clear?'':$('#feeDate').value;if(!due&&!clear)return;submit({op:'setFeeDate',id,due})}
let calDate5=M.day;
function changeMonth5(step){calDate5=step?when_(shift_(calDate5.slice(0,7),step),Number(calDate5.slice(8))):M.day;calendar5()}
function pickDay5(d){calDate5=calDate5.slice(0,8)+String(d).padStart(2,'0');calendar5()}
function calendar5(){
 const mo=calDate5.slice(0,7),from=mo+'-01',end=when_(mo,31),count=Number(end.slice(8)),offset=(new Date(from+'T00:00:00Z').getUTCDay()+1)%7;
 const events=new Map(),push=(date,kind,r)=>{if(!date||!date.startsWith(mo))return;if(!events.has(date))events.set(date,[]);events.get(date).push({kind,r})};
 for(const r of all())push(r.day,r.n>0?'in':'out',r);
 for(const x of subscriptionDates5_(M,from,end))push(x.date,'sub',x);
 for(const x of M.loans)if(x.left&&!x.closed)push(x.due,'loan',x);
 for(const x of M.fees)if(x.left&&!x.closed)push(x.due,'fee',x);
 const pin=k=>'<i class="pin '+k+'"></i>';
 let cells=['سبت','أحد','إثن','ثلا','أرب','خمي','جمعة'].map(x=>'<small>'+x+'</small>').join('')+'<span></span>'.repeat(offset);
 for(let i=1;i<=count;i++){
  const d=mo+'-'+String(i).padStart(2,'0'),list=events.get(d)||[],markers=[...new Set(list.map(x=>x.kind))].map(pin).join('');
  cells+=button(i+'<span class="pins">'+markers+'</span>','pickDay5('+i+')',(d===calDate5?'chosen ':'')+(d===M.day?'today':''));
 }
 const chosen=events.get(calDate5)||[];
 main.innerHTML=title('التقويم المالي',button('اليوم','changeMonth5(0)','link'))+
 '<div class="minihead">'+button('السابق','changeMonth5(-1)')+'<bdi class="counter5">'+mo+'</bdi>'+button('التالي','changeMonth5(1)')+'</div>'+
 '<div class="calbox"><div class="daygrid">'+cells+'</div><div class="legend">'+[['in','وارد'],['out','صادر'],['sub','اشتراك'],['loan','دين'],['fee','أجر']].map(([v,k])=>'<span>'+pin(v)+' '+k+'</span>').join('')+'</div></div>'+
 title('<bdi>'+calDate5+'</bdi>')+card(chosen.map(({kind:k,r})=>k==='in'||k==='out'?item(r):drill5(k==='loan'?'loans':k==='fee'?'fees':'subs',r.id,r.name,pin(k)+' '+(k==='sub'?'موعد اشتراك':k==='fee'?'أجر مستحق':r.side==='لي'?'دين إليّ':'دين عليّ'),k==='sub'?r.n:r.left)).join(''),'ماكو عملية أو موعد بهاليوم')+
 help5('الوارد والصادر عمليات فعلية. باقي الألوان مواعيد غير مسدّدة. عند الدفع تشوف الحركة بتاريخ تسجيلها.');
}
function subHead5(){
 const p=M.plan;
 return hero5('متوسط كلفة الاشتراكات بالشهر',money(p.monthly),line('كلفة سنة كاملة',money(p.annual),'gold')+line('المستحق لليوم',money(p.unpaid)))+
 help5('للاشتراكات النشطة إذا استمرّت سنة. المتوسط الشهري يشمل حصة الاشتراكات السنوية. '+(M.fx?'الدولار حسب سعرك · '+money(M.fx):'حدّد سعر الدولار حتى تضيف اشتراك بالدولار.'))+
 button(M.fx?'تغيير سعر الدولار':'تحديد سعر الدولار','fxStart()','smallbtn wide')
}
function subSaving5(s){
 const annual=s.n*(12/s.months);
 return bill5('<b>إذا تلغي التجديد عند المزوّد</b>'+line('توفر بالسنة',money(annual))+line('متوسط التوفير الشهري',money(Math.round(annual/12)))+line('تبقى كلفة السنة',money(M.plan.annual-annual))+help5('تقدير لسنة كاملة. الإيقاف هنا يوقف التتبع فقط.'))
}
function dollarPad5(){
 pop('قيمة الاشتراك بالدولار','<label>المبلغ بالدولار<input inputmode="decimal" id="usd5" dir="ltr" placeholder="9.99" oninput="previewUsd5()" value="'+(draft.cents?(draft.cents/100).toFixed(2):'')+'"></label><p id="price5"></p><small>سعر الدولار '+money(M.fx)+' حسب الإعدادات.</small><button class="wide primary" id="saveUsd5" onclick="saveUsd5()">التالي</button>');previewUsd5()
}
function previewUsd5(){
 const txt=$('#usd5').value.trim().replace(/[٠-٩]/g,x=>String(x.charCodeAt(0)-1632)).replace(/[۰-۹]/g,x=>String(x.charCodeAt(0)-1776)).replace(/[٫,]/,'.');
 const cents=Math.round(Number(txt)*100),n=Math.round(cents*M.fx/100);
 const valid=/^\d{1,8}(?:\.\d{1,2})?$/.test(txt)&&cents>0&&cents<=1e9&&n>0&&n<=1e12;
 $('#saveUsd5').disabled=!valid;$('#price5').innerHTML=valid?money(n):'اكتب مبلغ موجب، لحد منزلتين بعد الفاصلة.';return valid?cents:0
}
function saveUsd5(){const cents=previewUsd5();if(!cents)return;draft.cents=cents;amount=String(Math.round(cents*M.fx/100));review()}
function returnPad5(){if(draft.cents)dollarPad5();else pad()}
