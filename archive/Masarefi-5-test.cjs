const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const state={owner:'44',book:'oldBook',bot:'123',BOT_TOKEN:'123:fake'};
const properties={getProperty:k=>state[k],setProperty:(k,v)=>{state[k]=v},getProperties:()=>({...state}),setProperties:o=>Object.assign(state,o)};
let rangeReads=0,opens=0,failProbe=false;
const sheets={};
class Sheet{
  constructor(name,data){this.name=name;this.data=data;sheets[name]=this}
  getRange(i,j,n,m){
    const d=this.data;
    return {getValues:()=>(rangeReads++,Array.from({length:n},(_,a)=>Array.from({length:m},(_,b)=>d[i+a-1]?.[j+b-1]??''))),
      setValues(v){assert.equal(v[0].length,m);v.forEach((r,a)=>{d[i+a-1]=r.slice()});return this},
      setNumberFormats(){return this},setBackground(){return this},setFontColor(){return this},setFontWeight(){return this}}
  }
  getLastRow(){return this.data.length}
  getMaxColumns(){return 26}
  getMaxRows(){return 1000}
  getLastColumn(){return this.data[0]?.length||0}
  setRightToLeft(){return this}
  setFrozenRows(){return this}
  setColumnWidths(){}
  copyTo(){return new Sheet('temp',structuredClone(this.data))}
  setName(name){delete sheets[this.name];sheets[name]=this;this.name=name;return this}
}
const ledger=new Sheet('سجل فلوسي',[['تاريخ بغداد','الحركة بالدينار','الوصف','رقم الرسالة','رقم رسالة التراجع'],['2026-12-13',-1000,'شاي',1,''],['2026-12-13',-5000,'تم الإلغاء',2,3]]);
const book={copy:n=>({getUrl:()=>'https://example.test/copy'}),getSheetByName:n=>sheets[n],insertSheet:n=>new Sheet(n,[]),setSpreadsheetTimeZone:z=>assert.equal(z,'Asia/Baghdad')};
let sent=[],triggers=[],hook='',queue=[],photos=0;
function chart(){return new Proxy({},{get:(o,k)=>function(){return this}})}
const user=()=>({getEmail:()=>'owner@example.test'});
const ctx={
  Session:{getEffectiveUser:user,getActiveUser:user},
  PropertiesService:{getScriptProperties:()=>properties},LockService:{getScriptLock:()=>({waitLock(){},releaseLock(){}})},
  ScriptApp:{getProjectTriggers:()=>triggers.slice(),newTrigger:f=>({timeBased(){return this},everyMinutes(n){this.rate=n;return this},create(){triggers.push({getHandlerFunction:()=>f,rate:this.rate})}}),deleteTrigger:t=>triggers.splice(triggers.indexOf(t),1)},
  SpreadsheetApp:{openById:id=>{opens++;assert.equal(id,'oldBook');return book},flush(){}},
  Utilities:{getUuid:()=>require('node:crypto').randomUUID(),formatDate(d,tz,pattern){
    assert.equal(tz,'Asia/Baghdad');
    const iso=new Date(d.getTime()+10800000).toISOString().slice(0,19).replace('T',' ');
    return pattern==='HH'?iso.slice(11,13):pattern==='HH:mm'?iso.slice(11,16):pattern==='yyyy-MM-dd'?iso.slice(0,10):iso;
  }},
  HtmlService:{createHtmlOutput:s=>s},ContentService:{createTextOutput:s=>s},console,
  Charts:{newDataTable:chart,newColumnChart:chart,newPieChart:chart,Position:{},ColumnType:{}}
};
ctx.UrlFetchApp={fetch:(url,params)=>{
 const key=new URL(url).searchParams.get('check');
 assert.equal(params.method,'post');
 return {getResponseCode:()=>failProbe?302:200,getContentText:()=>{const r=ctx.doPost({parameter:{check:key}});return r.text||r}};
}};
vm.createContext(ctx);
vm.runInContext(fs.readFileSync(__dirname+'/Masarefi-5.txt','utf8'),ctx);
ctx.api_=(c,method,arg)=>{
  if(method==='getMe')return {id:123};
  if(method==='getWebhookInfo')return {url:hook};
  if(method==='setWebhook')hook=arg.url;
  if(method==='deleteWebhook')hook='';
  if(method==='getUpdates')return queue;
  if(method==='sendMessage'){assert.equal(arg.chat_id,'44');sent.push(arg)}
  if(method==='sendPhoto')photos++;
};
ctx.setupV5();ctx.setupV5();
assert.equal(triggers.length,1);
assert.equal(sheets['نسخة قبل تحديث V5'].data[0].length,5);
assert.equal(ledger.data.length,3);
assert.equal(ledger.data[0].length,13);
let mid=9,now='2026-12-13T02:33:21Z';
function update(text,time=now,who=44,id=++mid){return {update_id:id,message:{date:Date.parse(time)/1000,from:{id:who},chat:{type:'private',id:who},message_id:id,text}}}
function msg(text,time){ctx.deliver_(state,update(text,time));return sent.at(-1).text}
Object.assign(ctx.Utilities,{DigestAlgorithm:{SHA_256:1},Charset:{UTF_8:'utf8'},computeDigest:(alg,src)=>require('crypto').createHash('sha256').update(src).digest(),base64EncodeWebSafe:b=>b.toString('base64url')});
ctx.HtmlService.createHtmlOutput=text=>({text,addMetaTag(){return this},setTitle(){return this}});
state.WEB_APP_URL='https://script.google.com/macros/s/test/exec';
ctx.enableFast();assert.equal(state.mode,'fast');
const db=()=>ctx.open_(state),bal=()=>ctx.wallets_(db(),state).total;
assert.match(msg('⚡ سرعة'),/Webhook/);
const t=sent.length;
ctx.deliver_(state,update('💳 الديون',now,55));assert.equal(sent.length,t);
msg('+١٠٠٠٠٠');msg('تصميم / مشروع');assert.equal(bal(),99000);
msg('-2000 غداء');assert.equal(bal(),97000);
assert.ok(!msg('حذف 123').includes('123'));assert.equal(bal(),97000);
msg('التزام انترنت 10000 12');
msg('لي زيد 75000 2027-02-15');ctx.event_(db(),'2026-12-13 13:44:01',++mid,'تسديد لي','زيد',5000);
msg('مستحق 30000 تصميم');
let model,key,rev;
const open=(label,route)=>{
 msg(label);
 assert.equal(state.route4,route);assert.ok(sent.at(-1).reply_markup.inline_keyboard);
 const param={parameter:{view:state.ticket}};
 const html=ctx.doGet(param).text;
 assert.equal(typeof ctx.doGet(param),'string');
 const data=JSON.parse(html.split('let boot=')[1].split(',M=boot.model')[0]);
 assert.equal(data.route,route);assert.equal(data.model.total,bal());
 assert.ok(!html.includes('123:fake'));assert.ok(!html.includes('</script><img'));
 model=data.model;key=data.key;rev=data.revision;
 new vm.Script(html.split('<script>')[1].split('</script>')[0]);
};
for(const [a,b] of [['💳 الديون','loans'],['🔄 الاشتراكات','subs'],['🧾 مستحقاتي','fees'],['📋 العمليات','list'],['🔴 صرف','out'],['🟢 إيداع','in'],['مصاريفي','home']])open(a,b);
const day=model.day,w='كاش';
const rpc=a=>ctx.applyMasarefi(key,rev,a);
function act(a){
 const old=key,oldRev=rev,x=rpc(a);
 assert.ok(!x.error,x.error);assert.ok(!x.conflict);
 model=x.model;key=x.key;rev=x.revision;assert.equal(model.total,bal());
 assert.throws(()=>ctx.applyMasarefi(old,oldRev,a),/انتهت الجلسة/);
}
assert.throws(()=>ctx.applyMasarefi('A'.repeat(64),rev,{op:'delete',id:1}),/انتهت الجلسة/);
assert.equal(model.loans[0].left,70000);assert.equal(model.subs[0].legacy,true);
act({op:'loanPay',id:model.loans[0].id,n:20000,w});assert.equal(bal(),117000);
assert.equal(model.loans[0].left,50000);
const paidId=model.rows.at(-1).id;
act({op:'delete',id:paidId});assert.equal(model.loans[0].left,70000);
act({op:'loanPay',id:model.loans[0].id,n:70000,w});
assert.match(rpc({op:'restore',id:paidId}).error,/يتجاوز/);
assert.equal(bal(),167000);
act({op:'newLoan',n:50000,name:'زيد',due:day,side:'علي'});const lid=model.loans.at(-1).id;
act({op:'loanPay',id:lid,w,n:15000});assert.equal(model.loans.at(-1).left,35000);assert.equal(bal(),152000);
assert.ok(rpc({op:'loanPay',id:lid,n:40000,w}).error);
assert.ok(rpc({op:'edit',id:model.rows.length,n:200,w,day,name:'قهوة'}).error);
act({op:'newSub',name:'نادي',n:30000,months:1,due:day});
const s=model.subs.find(s=>s.name==='نادي'),a={op:'subPay',id:s.id,n:s.n,key:s.key,w};
act(a);assert.equal(bal(),122000);assert.ok(rpc(a).error);
assert.ok(model.subs.find(f=>f.id===s.id).due>day);
const sid=model.rows.length;act({op:'delete',id:sid});assert.equal(bal(),152000);
act(a);assert.equal(bal(),122000);assert.ok(rpc({op:'restore',id:sid}).error);
act({op:'stopSub',id:s.id});assert.ok(model.subs.find(x=>x.id===s.id).stopped);
act({op:'feePay',id:1,n:15000,w});assert.equal(bal(),137000);
act({op:'newFee',name:'صيانة / متجر',n:23000});act({op:'feePay',id:2,n:23000,w});assert.equal(model.fees[1].left,0);assert.equal(bal(),160000);
assert.equal(ctx.jobStats_(db().rows,'').income,138000);
act({op:'add',day,n:12000,sign:-1,w,name:'غداء'});const last=model.rows.length;
act({op:'edit',id:last,n:5000,w,day,name:'طعام'});assert.equal(bal(),155000);
act({op:'transfer',n:23000,w,to:'زين كاش'});assert.equal(bal(),155000);
act({op:'setting',on:false});assert.equal(state.daily,'off');
act({op:'budget',n:300000});assert.equal(model.budget,300000);
act({op:'wallet',w:'كي كارد'});assert.equal(state.wallet,'كي كارد');
assert.ok(rpc({op:'newSub',name:'نادي',months:1,n:5000,due:'2027-02-30'}).error);
assert.ok(rpc({op:'newLoan',name:'=bad',side:'لي',n:5000}).error);
msg('-500');msg('نقل');assert.equal(bal(),154500);
assert.ok(rpc({op:'delete',id:last}).conflict);assert.equal(bal(),154500);
open('العمليات','list');const oldkey=key;
open('الديون','loans');assert.throws(()=>ctx.applyMasarefi(oldkey,rev,{op:'refresh'}),/انتهت الجلسة/);
state.until4='0';assert.throws(()=>rpc({op:'delete',id:1}),/انتهت الجلسة/);
for(const [months,start,expected] of [[1,'2027-01-31','2027-02-28'],[1,'2028-01-31','2028-02-29'],[12,'2028-02-29','2029-02-28']]){
 const d={rows:[],log:[[start,'',months===1?'اشتراك شهري':'اشتراك سنوي','نادي',10000,start,440]]};
 const sub=()=>ctx.books4_(d,start).subs[0];const add=()=>d.rows.push(ctx.cashRow_({amount:-10000,note:'نادي',wallet:w,bill:sub().key},start+' 13:00',300));
 add();assert.equal(sub().due,expected);add();if(months===1) assert.equal(sub().due,start.slice(0,4)+'-03-31');
}
now=new Date().toISOString();msg('تحديث الرصيد');rangeReads=0;
for(let i=0;i<50;i++){msg('-500');msg('نقل')}
assert.equal(rangeReads,0);assert.equal(bal(),129500);
const event={parameter:{k:state.hookKey},postData:{contents:JSON.stringify(update('+1000 صيانة'))}};
ctx.doPost(event);ctx.doPost(event);assert.equal(bal(),130500);
ctx.usePolling();assert.equal(state.mode,'poll');
console.log('V5 OK: upgrade, private launch, replay, stale sessions, debt and fee partial payments, linked reversals, renewals, legacy accounts, wallet balances, UI, webhook, fast entry');
// Tests for the 30-day cash plan, per-receipt splits, analytics, alerts and FX.
for(const [label,target] of [['التقويم المالي','calendar'],['المتاح للصرف','available'],['التنبيهات','alerts'],['توزيع الدخل','split'],['التحليل','insights']])open(label,target);
const pref={op:'plan5',percent:[55,15,20,10],reserve:11000,undated:false,alerts:true};
assert.ok(rpc({...pref,percent:[55,10,20,10]}).error);
assert.ok(rpc({...pref,reserve:-1}).error);
const original=bal();
act(pref);assert.equal(bal(),original);assert.equal(model.plan.savings,11000);
for(const n of [1,2,3,12,101,12550,999999999999]){
 const parts=ctx.split5_(n,model.prefs.percent);
 assert.equal(parts.reduce((a,b)=>a+b,0),n);assert.ok(parts.every(Number.isSafeInteger));
}
assert.match(msg('+100000 برمجة'),/55% · .?55,000/);assert.equal(bal(),original+100000);
open('مصاريفي','home');
const previousDay=ctx.addDays5_(day,-1);
act({op:'newFee',name:'صيانة / أ',n:50000,due:previousDay});
const newId=model.fees.at(-1).id;
assert.ok(model.alerts.some(a=>a.includes('متأخر 1 يوم')));
act({op:'feePay',id:newId,n:23000,w});
assert.ok(model.alerts.some(a=>a.includes('27,000')&&a.includes('صيانة / أ')));
act({op:'setFeeDate',id:newId,due:ctx.addDays5_(day,7)});
assert.ok(!model.alerts.some(a=>a.includes('صيانة / أ')));
act({op:'fx',n:1500});
act({op:'newSub',n:14985,cents:999,due:day,months:1,name:'نادي دولاري'});
const usd=model.subs.find(x=>x.name==='نادي دولاري');
const was=model.plan.available;
assert.ok(rpc({op:'subPay',w,key:usd.key,id:usd.id,n:3}).error);
act({op:'subPay',w,key:usd.key,id:usd.id,n:14985});
assert.equal(model.plan.available,was);
assert.equal(model.rows.at(-1).rate,1500);
act({op:'fx',n:1400});
assert.equal(model.rows.at(-1).n,-14985);assert.equal(model.subs.find(x=>x.name===usd.name).n,13986);
assert.ok(rpc({op:'newSub',name:'مزوّر',n:1000,cents:999,due:day,months:12}).error);
const stamp5='2026-12-13',base={rows:[],log:[]},cfg={fx:'1500'};
function cash5(date,n,name,key=''){base.rows.push(ctx.cashRow_({amount:n,note:name,wallet:'كاش',bill:key},date+' 09:00:00',100+base.rows.length))}
const projection=(d=stamp5)=>ctx.model4_(base,cfg,d);
cash5('2026-11-01',1000000,'تصميم / محل');
base.log=[
 [stamp5,'','هدف','بيت',900000,'',1],
 [stamp5,'','ادخار','بيت',150000,'',2],
 [stamp5,'','دين علي','علي',200000,'2027-01-11',3],
 [stamp5,'','دين لي','أحمد',750000,stamp5,4],
 [stamp5,'','دين علي','لاحق',90000,'2027-01-12',5],
 [stamp5,'','اشتراك شهري','خدمة',100000,'2026-12-16',6],
 [stamp5,'','أجر مستحق','متجر',260000,'2026-12-10',7]
];
let proj=projection();
assert.equal(proj.plan.available,550000);assert.equal(proj.plan.cap,18333);
assert.equal(proj.plan.monthly,100000);assert.equal(proj.plan.annual,1200000);
assert.equal(proj.alerts.filter(a=>a.includes('بعد 3 أيام')).length,1);
cash5(stamp5,-80000,'تسديد علي علي','debt:3');
assert.equal(projection().plan.available,550000);assert.equal(projection().plan.debts,120000);
cash5(stamp5,-100000,'اشتراك خدمة','sub:6:2026-12-16');
assert.equal(projection().plan.available,550000);assert.equal(projection().plan.subs,0);
base.rows.at(-1)[4]=1;assert.equal(projection().plan.available,550000);assert.equal(projection().plan.subs,100000);
base.log.push([stamp5,'','دين علي','مفتوح',600000,'',8]);
assert.equal(projection().plan.available,-50000);assert.equal(projection().plan.cap,0);
cfg.plan5=JSON.stringify({...pref,reserve:null});assert.equal(projection().plan.available,550000);
base.log.push([stamp5,'','اشتراك شهري','نهاية',14000,'2026-12-31',9]);
const testCal=(a,b)=>ctx.subscriptionDates5_(projection(),a,b).filter(r=>r.id===9).map(r=>r.date).join();
assert.equal(testCal('2027-01-01','2027-03-31'),'2027-01-31,2027-02-28,2027-03-31');
assert.equal(ctx.subscriptionDates5_(projection(),'2027-01-31','2027-03-01').filter(x=>x.id===9).length,2);
const behind=projection('2027-03-10');
assert.equal(behind.plan.dates.filter(x=>x.id===9).length,4);
base.log.push(['2027-03-10','','وقف اشتراك','نهاية',0,'9',10]);assert.equal(testCal('2027-03-01','2027-03-31'),'');
base.log.push([stamp5,'','التزام','قديم',9000,'31',11]);
assert.equal(ctx.subscriptionDates5_(projection('2027-02-28'),'2027-02-28','2027-04-01').filter(r=>r.name==='قديم').map(r=>r.date).join(),'2027-02-28,2027-03-31');
const jobs={rows:[],log:[]};
for(const [date,n,label] of [['2026-10-05',400000,'برمجة'],['2026-11-13',-5000,'قهوة'],['2026-12-06',-10000,'قهوة'],['2026-12-09',-12500,'قهوة'],['2026-12-10',45000,'صيانة'],['2026-12-12',50000,'تصميم / متجر'],['2026-12-12',-10000,'تصميم / متجر']])
 jobs.rows.push(ctx.cashRow_({amount:n,note:label,wallet:'كاش'},date+' 10:00:00',jobs.rows.length+1));
const ana=ctx.model4_(jobs,{},stamp5);
assert.equal(ana.stats.delta,125);assert.equal(ana.stats.repeated[0].days,3);
assert.equal(ana.stats.jobs[0].name,'صيانة');assert.equal(ana.stats.bestAll[0].name,'برمجة');
assert.equal(ana.stats.byMonth[1].same,5000);assert.equal(ana.stats.groups[0][0],'كوفي');
assert.ok(ana.alerts.some(a=>a.includes('125%')));
const morning=new Date(day+'T06:01:00Z');
act({op:'backupSetting',on:false});state.debtDay='';state.annual=String(+day.slice(0,4)-1);
act({op:'newSub',name:'تنبيه تجربة',months:1,n:4000,due:ctx.addDays5_(day,3)});
const initial=sent.length;ctx.reminders_(state,morning);ctx.reminders_(state,morning);
assert.equal(initial+1,sent.length);assert.match(sent.at(-1).text,/تنبيه تجربة/);
act({...pref,alerts:false});state.debtDay='';ctx.reminders_(state,morning);assert.equal(initial+1,sent.length);
console.log('V5 OK: planning and day 30 cutoff, live split settings, analytics, fee dates, due alerts, unpaid cycles, calendar, rounding and USD history');
