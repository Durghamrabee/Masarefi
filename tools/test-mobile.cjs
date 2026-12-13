const assert=require("node:assert/strict");
const vm=require('node:vm'),fs=require('node:fs');
const props={BOT_TOKEN:"123:fake",bot:"123",book:"book",code:"pair",expires:String(Date.now()+60000)};
const rows=[],sent=[];
const sheet={getLastRow:()=>1+rows.length,getMaxRows:()=>1000,getRange:(index,col)=>({
  getValues:()=>rows.map(r=>r.slice()),
  setNumberFormats(){return this},
  setValues:([row])=>rows.push(row.slice()),
  setValue:(v)=>{rows[index-2][col-1]=v;}
})};
const ctx={
 PropertiesService:{getScriptProperties:()=>({getProperties:()=>({...props}),setProperties:x=>Object.assign(props,x)})},
 LockService:{getScriptLock:()=>({tryLock:()=>true,releaseLock:()=>{}})},
 SpreadsheetApp:{flush:()=>{},openById:()=>({getSheetByName:()=>sheet})},
 Utilities:{formatDate:d=>new Date(+d+3*3600000).toISOString().slice(0,10)}
};
vm.createContext(ctx);
vm.runInContext(fs.readFileSync(__dirname+'/../archive/Floosi-Mobile.txt','utf8'),ctx);
let queue=[];
ctx.telegram_=(_,method,args)=>method==='getUpdates'?queue:sent.push(args.text);
function msg(n,text,uid=7,date=Date.UTC(2026,11,31,21)/1000){
 queue=[{update_id:n,message:{from:{id:uid},chat:{type:'private',id:uid},message_id:n,text,date}}];
 ctx.pollFloosi();
}
msg(1,'/start pair');assert.equal(props.owner,'7');
msg(2,'+100000');
assert.match(sent.at(-1),/سبب الإيداع/);
msg(3,'رصيد');assert.equal(rows.length,0);
msg(4,'راتب',8);assert.equal(rows.length,0);
msg(5,'راتب');assert.equal(rows[0][2],'راتب');
msg(6,'-٥٬٠٠٠');assert.match(sent.at(-1),/سبب الصرف/);
msg(7,'+2000');assert.match(sent.at(-1),/المبلغ السابق/);
assert.equal(rows.length,1);
msg(8,'غداء');assert.equal(rows[0][0],'2027-01-01');
assert.equal(rows[1][1],-5000);assert.equal(rows[1][2],'غداء');
assert.ok(sent.at(-1).includes('95,000'));
msg(8,'غداء');msg(9,'5000');msg(10,'+0');msg(11,'-5 آلاف');msg(12,'+100 -500');
assert.equal(rows.length,2);
msg(13,'− ۲۰۰۰ تكسي');assert.equal(rows[2][2],'تكسي');
msg(14,'تراجع');msg(14,'تراجع');msg(15,'رصيد');
assert.ok(sent.at(-1).includes('95,000'));
msg(16,'-600');msg(17,'إلغاء');msg(18,'عشاء');
assert.equal(rows.length,3);
msg(19,'+100');msg(20,'تراجع');msg(20,'تراجع');
assert.equal(rows[1][4],'');
msg(21,'-100',7,Date.UTC(2027,11,31,20,59)/1000);
msg(22,'شاي',7,Date.UTC(2027,11,31,21)/1000);
assert.equal(rows[3][0],'2027-12-31');
assert.ok(sent.at(-1).includes('94,900'));
msg(23,'سنة 2027');assert.ok(sent.at(-1).includes('94,900'));
assert.ok(!props.pending);
console.log("Floosi Mobile simulation passed");
