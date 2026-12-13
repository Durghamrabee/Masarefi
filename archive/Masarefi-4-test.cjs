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
vm.runInContext(fs.readFileSync(__dirname+'/Masarefi-4.txt','utf8'),ctx);
ctx.api_=(c,method,arg)=>{
  if(method==='getMe')return {id:123};
  if(method==='getWebhookInfo')return {url:hook};
  if(method==='setWebhook')hook=arg.url;
  if(method==='deleteWebhook')hook='';
  if(method==='getUpdates')return queue;
  if(method==='sendMessage'){assert.equal(arg.chat_id,'44');sent.push(arg)}
  if(method==='sendPhoto')photos++;
};
ctx.setupV4();ctx.setupV4();
assert.equal(triggers.length,1);
assert.equal(sheets['نسخة قبل تحديث V4'].data[0].length,5);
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
console.log('V4 OK: upgrade, private launch, replay, stale sessions, debt and fee partial payments, linked reversals, renewals, legacy accounts, wallet balances, UI, webhook, fast entry');
