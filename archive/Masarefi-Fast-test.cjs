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
vm.runInContext(fs.readFileSync(__dirname+'/Masarefi-Fast.txt','utf8'),ctx);
ctx.api_=(c,method,arg)=>{
  if(method==='getMe')return {id:123};
  if(method==='getWebhookInfo')return {url:hook};
  if(method==='setWebhook')hook=arg.url;
  if(method==='deleteWebhook')hook='';
  if(method==='getUpdates')return queue;
  if(method==='sendMessage'){assert.equal(arg.chat_id,'44');sent.push(arg)}
  if(method==='sendPhoto')photos++;
};
ctx.setupV3();ctx.setupV3();
assert.equal(triggers.length,1);
assert.equal(sheets['نسخة قبل تحديث V3'].data[0].length,5);
assert.equal(ledger.data.length,3);
assert.equal(ledger.data[0].length,13);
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
failProbe=true;
assert.throws(()=>ctx.enableFast(),/النشر/);
assert.equal(hook,'');assert.equal(state.mode,'poll');
failProbe=false;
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

const db=()=>ctx.open_(state), balances=()=>ctx.wallets_(db(),state);
now='2027-01-01T12:00:00Z';
assert.equal(balances().total,90700);
assert.match(msg('مطابقة كاش 500000'),/500,000/);
assert.equal(balances().total,500000);
msg('افتتاحي كي كارد 200000');msg('افتتاحي كي كارد 200000');
assert.equal(balances().total,700000);
msg('تحويل 200000 من كاش إلى زين كاش');assert.equal(balances().w['كاش'],300000);
assert.equal(balances().total,700000);
msg('تحويل 400000 من كاش الى زين كاش');assert.equal(balances().w['كاش'],300000);
assert.equal(ctx.totals_(db().rows,'2027').spent,0);
msg('محفظة كي كارد');msg('-٥٠٠٠');msg('🍔 طعام');assert.equal(balances().w['كي كارد'],195000);
msg('سعر 1500');msg('+100$ هدية');assert.equal(balances().total,845000);
msg('سعر 1400');assert.equal(balances().total,835000);
assert.equal(ctx.totals_(db().rows,'2027').income,151000);
msg('راتبي يوم 16');msg('التزام انترنت 35000 1');
assert.equal(ctx.safe_(db(),state,'2027-01-01').daily,53333);
assert.match(msg('دفع انترنت'),/راجع/);assert.equal(balances().total,835000);
assert.match(msg('تأكيد'),/الحفظ/);assert.equal(balances().total,800000);
assert.match(msg('دفع انترنت'),/مدفوع/);
assert.equal(ctx.safe_(db(),state,'2027-01-01').reserved,0);
assert.equal(ctx.when_('2028-02',31),'2028-02-29');
assert.equal(ctx.when_('2027-02',31),'2027-02-28');
assert.match(msg('التحليل'),/أيام/);assert.match(msg('النسخ'),/نسخة/);
assert.match(msg('نسخة الآن'),/example.test/);
assert.match(ctx.pdfHtml_(db(),'2027'),/40,000/);
const parsed=ctx.parseAI_({items:[{amount:-3000,currency:'IQD',reason:'تكسي'},{amount:-2000,currency:'IQD',reason:'غداء'}]},state,true);
assert.throws(()=>ctx.parseAI_({items:[{amount:2,currency:'USD',reason:'جهاز'}]},state,true));
assert.throws(()=>ctx.parseAI_({items:[{amount:-5000,currency:'IQD',reason:'=cmd'}]},state,false));
state.GEMINI_MODEL='test';state.GEMINI_API_KEY='test';
let reads=0;
ctx.extract_=()=>{reads++;return parsed};
const media=update('');media.message.voice={file_id:'test',duration:20};
ctx.deliver_(state,media);assert.equal(reads,0);msg('تحليل الملف');assert.equal(reads,1);assert.equal(balances().total,800000);
msg('تأكيد');assert.equal(balances().total,795000);
const last=ledger.data.at(-1)[3];msg('حذف '+last);assert.equal(balances().total,797000);
msg('استرجاع '+last);assert.equal(balances().total,795000);
msg('لوحة التحكم');
const key=state.ticket;assert.equal(key.length,64);
ctx.HtmlService.createHtmlOutput=text=>({text,addMetaTag(){return this},setTitle(){return this}});
assert.equal(typeof ctx.doGet({parameter:{view:'X'.repeat(64)}}),'string');
const out=ctx.doGet({parameter:{view:key}});assert.ok(out.text.includes('795000'));
assert.equal(typeof ctx.doGet({parameter:{view:key}}),'string');
msg('لوحة التحكم');state.ticketUntil='0';assert.equal(typeof ctx.doGet({parameter:{view:state.ticket}}),'string');
const demo={stamp:'2026-12-13 13:45:00',balances:{total:965000,w:{'كاش':265000,'كي كارد':450000,'زين كاش':100000,'دولار':100}},daily:42500,limit:650000,goal:{name:'لابتوب',saved:900000,amount:3000000},rows:[]};
const cats=['طعام','بنزين','ملابس','فواتير','نقل'],notes=['غداء','وقود السيارة','جاكيت','اشتراك الإنترنت','تكسي'];
for(let n=0;n<6;n++){
 const m=ctx.shift_('2026-12',-n);
 demo.rows.push([m+'-01','09:00:00',950000,'راتب','إيداع','كي كارد']);
 for(let j=1;j<=(n===0?13:24);j++){
  if(j%4===0)continue;
  const k=j%5;demo.rows.push([m+'-'+String(j).padStart(2,'0'),'11:30:00',-(3000+(j+3*n)*1350),notes[k],cats[k],j%2?'كاش':'زين كاش']);
 }
}
if(process.env.DEMO)fs.writeFileSync(__dirname+'/Masarefi-Demo.html',ctx.render_(demo).replace(' · بغداد',' · بغداد · مثال افتراضي'));
assert.ok(!ctx.render_({a:'</script><b>unsafe'}).includes('</script><b>unsafe'));
console.log('V3 simulations passed');
msg('تحديث الرصيد');
rangeReads=opens=0;
msg('-500');assert.match(sent.at(-1).text,/سبب الصرف/);
assert.equal(opens,0);assert.equal(rangeReads,0);
msg('قهوة');assert.equal(rangeReads,0);
assert.equal(opens,1);
msg('رصيد');assert.equal(rangeReads,0);
const speed=msg('سرعة');assert.match(speed,/فحص دوري/);assert.equal(opens,1);
const previous=ledger.data.length;
const clone=update('-500');
ctx.deliver_(state,clone);ctx.deliver_(state,clone);
const reason=update('مخبز');
ctx.deliver_(state,reason);ctx.deliver_(state,reason);
assert.equal(ledger.data.length,previous+1);
const ledgerTotal=()=>ctx.wallets_(ctx.open_(state),state).total;
assert.equal(JSON.parse(state.quick).view.total,ledgerTotal());
msg('تعديل '+mid+' -800 قهوة');
assert.equal(state.quick,'');
msg('رصيد');
assert.equal(JSON.parse(state.quick).view.total,ledgerTotal());
msg('تراجع');msg('رصيد');
assert.equal(JSON.parse(state.quick).view.total,ledgerTotal());
msg('تحويل 1000 من كاش إلى زين كاش');
assert.equal(state.quick,'');
msg('رصيد');assert.equal(JSON.parse(state.quick).view.total,ledgerTotal());
msg('سعر 1300');msg('-1$');msg('كوفي');
assert.equal(JSON.parse(state.quick).view.total,ledgerTotal());
msg('-100');msg('الشهر');assert.ok(state.pending);msg('إلغاء');
msg('ميزانية 100000');msg('رصيد');
const many=ledger.data.length;
rangeReads=opens=0;
for(let k=0;k<100;k++){msg('-500');msg('طعام');}
assert.equal(ledger.data.length,many+100);
assert.equal(rangeReads,0);
console.log('100 warm two-step expenses: sheet opens',opens,'range rangeReads',rangeReads);
assert.equal(JSON.parse(state.quick).view.total,ledgerTotal());
assert.equal(JSON.parse(state.quick).spent,ctx.totals_(db().rows,'2027-01').spent);
assert.equal(JSON.parse(state.quick).net,ctx.totals_(db().rows,'2027').net);
const q=JSON.parse(state.quick);q.until=0;state.quick=JSON.stringify(q);
rangeReads=0;msg('-500 شاي');assert.ok(rangeReads>0);
const r=ledger.data.length;
ledger.data.push(['2027-01-01',-3000,'شاي',99001,'']);
msg('-500 خبز');
assert.equal(ledger.data.length,r+2);
assert.equal(JSON.parse(state.quick).view.total,ledgerTotal());
ctx.enableFast();assert.match(msg('سرعة'),/استقبال مباشر/);
console.log('All fast-mode tests passed');
