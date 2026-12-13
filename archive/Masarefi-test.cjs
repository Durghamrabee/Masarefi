const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const state={owner:'44',book:'oldBook',bot:'123',BOT_TOKEN:'123:fake'};
const properties={getProperty:k=>state[k],setProperty:(k,v)=>{state[k]=v},getProperties:()=>({...state}),setProperties:o=>Object.assign(state,o)};
const sheets={};
class Sheet{
  constructor(name,data){this.name=name;this.data=data;sheets[name]=this}
  getRange(i,j,n,m){
    const d=this.data;
    return {getValues:()=>Array.from({length:n},(_,a)=>Array.from({length:m},(_,b)=>d[i+a-1]?.[j+b-1]??'')),
      setValues(v){assert.equal(v[0].length,m);v.forEach((r,a)=>{d[i+a-1]=r.slice()});return this},
      setNumberFormats(){return this},setBackground(){return this},setFontColor(){return this},setFontWeight(){return this}}
  }
  getLastRow(){return this.data.length}
  getMaxRows(){return 1000}
  getLastColumn(){return this.data[0]?.length||0}
  setRightToLeft(){return this}
  setFrozenRows(){return this}
  setColumnWidths(){}
  copyTo(){return new Sheet('temp',structuredClone(this.data))}
  setName(name){delete sheets[this.name];sheets[name]=this;this.name=name;return this}
}
const ledger=new Sheet('سجل فلوسي',[['تاريخ بغداد','الحركة بالدينار','الوصف','رقم الرسالة','رقم رسالة التراجع'],['2026-12-13',-1000,'شاي',1,''],['2026-12-13',-5000,'تم الإلغاء',2,3]]);
const book={getSheetByName:n=>sheets[n],insertSheet:n=>new Sheet(n,[]),setSpreadsheetTimeZone:z=>assert.equal(z,'Asia/Baghdad')};
let sent=[],triggers=[],hook='',queue=[],photos=0;
function chart(){return new Proxy({},{get:(o,k)=>function(){return this}})}
const ctx={
  PropertiesService:{getScriptProperties:()=>properties},LockService:{getScriptLock:()=>({waitLock(){},releaseLock(){}})},
  ScriptApp:{getProjectTriggers:()=>triggers.slice(),newTrigger:f=>({timeBased(){return this},everyMinutes(n){this.rate=n;return this},create(){triggers.push({getHandlerFunction:()=>f,rate:this.rate})}}),deleteTrigger:t=>triggers.splice(triggers.indexOf(t),1)},
  SpreadsheetApp:{openById:id=>{assert.equal(id,'oldBook');return book},flush(){}},
  Utilities:{getUuid:()=>require('node:crypto').randomUUID(),formatDate(d,tz,pattern){
    assert.equal(tz,'Asia/Baghdad');
    const iso=new Date(d.getTime()+10800000).toISOString().slice(0,19).replace('T',' ');
    return pattern==='HH'?iso.slice(11,13):pattern==='HH:mm'?iso.slice(11,16):pattern==='yyyy-MM-dd'?iso.slice(0,10):iso;
  }},
  HtmlService:{createHtmlOutput:s=>s},ContentService:{createTextOutput:s=>s},console,
  Charts:{newDataTable:chart,newColumnChart:chart,newPieChart:chart,Position:{},ColumnType:{}}
};
vm.createContext(ctx);
vm.runInContext(fs.readFileSync(__dirname+'/Masarefi-V2.txt','utf8'),ctx);
ctx.api_=(c,method,arg)=>{
  if(method==='getMe')return {id:123};
  if(method==='getWebhookInfo')return {url:hook};
  if(method==='setWebhook')hook=arg.url;
  if(method==='deleteWebhook')hook='';
  if(method==='getUpdates')return queue;
  if(method==='sendMessage'){assert.equal(arg.chat_id,'44');sent.push(arg)}
  if(method==='sendPhoto')photos++;
};
ctx.setupV2();ctx.setupV2();
assert.equal(triggers.length,1);
assert.equal(sheets['نسخة قبل تحديث V2'].data[0].length,5);
assert.equal(ledger.data.length,3);
assert.equal(ledger.data[0].length,8);
let mid=9,now='2026-12-13T02:33:21Z';
function update(text,time=now,who=44,id=++mid){return {update_id:id,message:{date:Date.parse(time)/1000,from:{id:who},chat:{type:'private',id:who},message_id:id,text}}}
function msg(text,time){ctx.deliver_(state,update(text,time));return sent.at(-1).text}
assert.match(msg('💰 رصيدي'),/1,000/);
assert.match(msg('+١٠٠٠٠٠'),/سبب الإيداع/);
ctx.deliver_(state,update('احتيال',now,55));
assert.equal(ledger.data.length,3);
assert.match(msg('💼 راتب'),/99,000/);
assert.match(msg('ميزانية 10000'),/10,000/);
assert.match(msg('-٤٠٠٠'),/سبب الصرف/);
assert.match(msg('-500'),/أنتظر/);
assert.match(msg('⛽ بنزين'),/50%/);
const num=mid;
assert.equal(ledger.data.at(-1)[5],'05:33:21');
assert.match(msg('شكد صرفت بنزين هذا الشهر؟'),/4,000/);
assert.match(msg('تعديل '+num+' -7000 بنزين'),/80%/);
assert.match(msg('تعديل '+num+' -9000 بنزين'),/100%/);
assert.match(msg('حذف '+num),/حذف/);
assert.match(msg('استرجاع '+num),/استرجاع/);
assert.match(msg('بحث بنزين'),/9,000/);
msg('هدف لابتوب 3000000');assert.match(msg('ادخار 900000'),/30%/);
assert.match(msg('سحب 300000'),/20%/);
assert.match(msg('لي أحمد 50000 2026-12-13'),/50,000/);
assert.match(msg('تسديد لي أحمد 10000'),/40,000/);
assert.match(msg('تسديد لي أحمد 50000'),/أكبر/);
assert.match(msg('علي حسن 1000'),/حسن/);
assert.match(msg('تسديد علي حسن 1000'),/أحمد/);
assert.match(msg('رصيد'),/90,000/);
msg('📉 الرسوم');assert.equal(photos,2);
const length=sent.length;
for(let i=0;i<2;i++) ctx.reminders_(state,new Date('2026-12-13T20:01:00Z'));
assert.equal(sent.length,length+2);
msg('-200');msg('إلغاء');assert.equal(state.pending,'');
state.WEB_APP_URL='https://script.google.com/macros/s/test/exec';
ctx.enableFast();assert.ok(hook.endsWith(state.hookKey));assert.equal(triggers[0].rate,5);
const event={parameter:{k:'wrong'},postData:{contents:JSON.stringify(update('-300','2026-12-31T20:59:59Z'))}};
assert.equal(ctx.doPost(event),'Denied');assert.ok(!state.pending);
event.parameter.k=state.hookKey;ctx.doPost(event);assert.ok(state.pending);
event.postData.contents=JSON.stringify(update('🚕 نقل','2026-12-31T21:01:30Z'));
ctx.doPost(event);const count=ledger.data.length;ctx.doPost(event);
assert.equal(ledger.data.length,count);
assert.equal(ledger.data.at(-1)[0],'2026-12-31');
assert.equal(ledger.data.at(-1)[5],'23:59:59');
assert.equal(ledger.data.at(-1)[2],'نقل');
ctx.usePolling();assert.equal(hook,'');assert.equal(triggers[0].rate,1);
queue=[update('+1000','2026-12-31T21:00:00Z'),update('هدية','2026-12-31T21:01:00Z')];
ctx.pollFloosi();ctx.pollFloosi();
assert.equal(ledger.data.length,count+1);assert.equal(ledger.data.at(-1)[0],'2027-01-01');
assert.equal(ledger.data.at(-1)[5],'00:00:00');
assert.match(msg('سنة 2027'),/1,000/);
assert.match(msg('سنة 2026'),/89,700/);
console.log('All integration simulations passed.');
