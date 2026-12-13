// A single ledger row is both the wallet movement and its payment receipt.
// Never store a second paid flag. Deleted movements do not count.
function books4_(db,day){
  const subs=[],loans=[],old=new Map(),payments=new Map(),byRef=new Map();
  for(const r of db.rows){
    if(r[4]||!r[12])continue;
    const k=String(r[12]);byRef.set(k,true);
    payments.set(k,(payments.get(k)||0)+Math.abs(Number(r[1])));
  }
  db.log.forEach((r,i)=>{
    const [date,time,type,label,amount,ref]=r,name=String(label),n=Number(amount),due=String(ref||''),id=i+1;
    if(type==='اشتراك شهري'||type==='اشتراك سنوي')
      subs.push({id,name,n,date,start:due.slice(0,10),cents:Number(due.split('|')[1]||0),months:type==='اشتراك شهري'?1:12,stopped:false});
    if(type==='وقف اشتراك'){
      const s=subs.find(a=>a.id===Number(ref));if(s)s.stopped=true;
    }
    if(type==='دين لي'||type==='دين علي')loans.push({id,name,n,date,due,side:type.slice(4),past:0,history:[]});
    if(['لي','علي','تسديد لي','تسديد علي'].includes(type)){
      const side=type.replace('تسديد ',''),k=side+' '+name;
      let d=old.get(k);
      if(!d){d={id,name,n:0,date,side,due:'',past:0,legacy:true,history:[]};old.set(k,d);loans.push(d)}
      if(type.startsWith('تسديد'))d.past+=n;else{d.n+=n;if(due)d.due=due}
      d.history.push({type,date,n});
    }
  });
  for(const d of loans){
    d.key='debt:'+d.id;d.paid=d.past+(payments.get(d.key)||0);d.left=Math.max(0,d.n-d.paid);
    d.closed=db.log.some(x=>x[2]==='إلغاء دين'&&Number(x[5])===d.id);
  }
  for(const s of subs){
    let count=0;
    do{
      s.due=when_(shift_(s.start.slice(0,7),count*s.months),Number(s.start.slice(8)));
      s.key='sub:'+s.id+':'+s.due;count++;
    }while(byRef.has(s.key));
    s.paid=s.due>day;
  }
  const legacy=new Map();
  db.log.forEach((r,i)=>{
    if(r[0]>day)return;
    if(r[2]==='التزام')legacy.set(r[3],{id:i+1,date:r[0],name:String(r[3]),n:Number(r[4]),months:1,legacy:true,anchor:Number(r[5]),stopped:false,due:when_(day.slice(0,7),Number(r[5]))});
    if(r[2]==='إيقاف التزام'&&legacy.has(r[3]))legacy.get(r[3]).stopped=true;
  });
  for(const s of legacy.values()){
    s.key=day.slice(0,7)+'|'+s.name;s.paid=byRef.has(s.key);subs.push(s);
  }
  return {loans,subs};
}
function model4_(db,c,day){
  const books=books4_(db,day),view=wallets_(db,c);
  for(const s of books.subs){
    if(s.cents&&Number(c.fx)>0)s.n=Math.round(s.cents*Number(c.fx)/100);
    if(s.legacy&&s.paid)s.next=when_(shift_(day.slice(0,7),1),s.anchor);else s.next=s.due;
    s.remaining=distance5_(day,s.next);
  }
  const rows=db.rows.map((r,i)=>({id:i+1,day:String(r[0]),n:Number(r[1]),name:String(r[2]),category:String(r[6]||category_(String(r[2]),Number(r[1]))),rate:Number(r[11]||0),time:String(r[5]||'').slice(0,5),
    w:String(r[8]||'كاش'),deleted:!!r[4],ref:String(r[12]||''),usd:r[9]==='USD'?Number(r[10]):0,
    value:r[9]==='USD'?Math.round(Number(r[10])*Number(c.fx||0)):Number(r[1])}));
  const fees=fees_(db).map((f,i)=>({...f,key:'fee:'+f.id,id:i+1,n:f.total}));
  return enrich5_({day,rows,fees,...books,total:view.total,balances:view.w,defaultWallet:c.wallet||'كاش',budget:budget_(db,day.slice(0,7)),daily:c.daily==='on',goal:goal_(db),backups:c.backups!=='off',fx:Number(c.fx||0)},db,c);
}
function need4_(ok,msg){if(!ok)throw Error(msg||'راجع البيانات وحاول من جديد.')}
function date4_(s){
  if(typeof s!=='string'||!/^20\d\d-\d\d-\d\d$/.test(s))return false;
  const d=new Date(s+'T00:00:00Z');
  return Number.isFinite(d.getTime())&&d.toISOString().slice(0,10)===s;
}
function action4_(db,c,a,stamp,mid){
  need4_(a && typeof a==='object'&&!Array.isArray(a));
  const day=stamp.slice(0,10),state=model4_(db,c,day);
  const {op,id,n,w,due,side}=a;
  const amount=()=>need4_(Number.isSafeInteger(n)&&n>0&&n<=1e12,'راجع المبلغ بالدينار.');
  const wallet=()=>need4_(W.slice(0,3).includes(w),'اختار محفظة بالدينار.');
  const name=typeof a.name==='string'?title_(a.name):'';
  const entry=()=>need4_(name&&workName_(name)&&name.length<=60,'اكتب اسماً يبدأ بحرف، لحد 60 حرف.');
  const event=(type,label,value,ref)=>({event:[stamp,mid,type,label,value,ref||'']});
  const cash=(v,label,ref,date=day)=>{
    wallet();
    const r=cashRow_({amount:v,note:label,wallet:w,bill:ref||''},date+stamp.slice(10),mid);
    if(ref&&ref.startsWith('debt:'))r[6]='تسديد ديون';
    if(ref&&ref.startsWith('sub:'))r[6]='اشتراكات';
    return {index:db.rows.length,row:r};
  };
  if(op==='plan5'){
    need4_(validSplit5_(a.percent),'مجموع النسب لازم يكون 100%.');
    need4_(a.reserve===null||(Number.isSafeInteger(a.reserve)&&a.reserve>=0&&a.reserve<=1e12));
    need4_(typeof a.undated==='boolean'&&typeof a.alerts==='boolean');
    return {plan5:JSON.stringify({percent:a.percent,reserve:a.reserve,undated:a.undated,alerts:a.alerts})};
  }
  if(op==='setFeeDate'){
    const f=state.fees.find(x=>x.id===id);
    need4_(f&&!f.closed&&f.left>0&&(due===''||date4_(due)));
    return event('موعد أجر',f.name,0,f.key.slice(4)+'|'+due);
  }
  if(op==='add'){
    entry();amount();need4_(a.sign===1||a.sign===-1);
    need4_(date4_(a.day)&&a.day<=day,'تاريخ الحركة لازم يكون اليوم أو قبله.');
    return cash(n*a.sign,name,'',a.day);
  }
  if(op==='newGoal'){
    amount();entry();
    need4_(!state.goal||state.goal.saved>=state.goal.amount,'عندك هدف مفتوح.');
    return event('هدف',name,n);
  }
  if(op==='saveGoal'||op==='withdraw'){
    amount();const g=state.goal;
    need4_(g&&n<=(op==='withdraw'?g.saved:g.amount-g.saved),'المبلغ يتجاوز المتاح للهدف.');
    return event(op==='withdraw'?'سحب':'ادخار',g.name,n);
  }
  if(op==='fx'){amount();need4_(n<=100000,'راجع سعر الدولار.');return {fx:String(n)}}
  if(op==='backupSetting'){
    need4_(typeof a.on==='boolean');return {backups:a.on?'on':'off'};
  }
  if(op==='setting'){
    need4_(typeof a.on==='boolean');return {setting:a.on?'on':'off'};
  }
  if(op==='wallet'){wallet();return {wallet:w}}
  if(op==='budget'){if(n!==0)amount();return event('ميزانية','الحد',n,day.slice(0,7))}
  if(op==='transfer'){
    wallet();amount();need4_(W.slice(0,3).includes(a.to)&&a.to!==w&&n<=state.balances[w],'راجع المحافظ والمبلغ المتوفر.');
    return event('تحويل',w,n,a.to);
  }
  if(op==='newLoan'||op==='newSub'||op==='newFee'){
    amount();entry();
    if(op==='newFee'){
      need4_(!personal_(name),'اكتب اسم الشغل.');
      need4_(!due||date4_(due));return event('أجر مستحق',name,n,due);
    }
    if(op==='newLoan'){
      need4_(['لي','علي'].includes(side)&&(!due||date4_(due)),'راجع جهة الدين والتاريخ.');
      return event('دين '+side,name,n,due);
    }
    need4_((a.months===1||a.months===12)&&date4_(due),'اختار تاريخ أول دفعة.');
    need4_(!state.subs.some(s=>s.name===name&&!s.stopped),'هذا الاشتراك مسجّل بالفعل.');
    if(a.cents!==undefined){
      need4_(Number.isSafeInteger(a.cents)&&a.cents>0&&a.cents<=1000000000&&state.fx>0&&Math.round(a.cents*state.fx/100)===n,'راجع قيمة الدولار وسعر الصرف.');
    }
    return event(a.months===1?'اشتراك شهري':'اشتراك سنوي',name,n,due+(a.cents?'|'+a.cents:''));
  }
  need4_(Number.isSafeInteger(id)&&id>0);
  if(op==='subPay'||op==='stopSub'){
    const s=state.subs.find(x=>x.id===id);
    need4_(s&&!s.stopped,'الاشتراك متوقف.');
    if(op==='stopSub')return s.legacy?event('إيقاف التزام',s.name,0):event('وقف اشتراك',s.name,0,String(id));
    need4_(s.key===a.key&&!s.paid&&s.n===n,'الدفعة مسددة أو موعدها بعده ما وصل.');amount();
    if(s.cents){
      need4_(state.fx>0,'اضبط سعر الدولار أولاً.');
      const r=cashRow_({amount:-s.n,note:'اشتراك '+s.name,wallet:w,bill:s.key,rate:state.fx},stamp,mid);
      if(w==='دولار'){r[9]='USD';r[10]=-s.cents/100}else wallet();
      r[6]='اشتراكات';
      return {index:db.rows.length,row:r};
    }
    return cash(-s.n,'اشتراك '+s.name,s.key);
  }
  if(op==='loanPay'||op==='feePay'||op==='cancelLoan'||op==='cancelFee'){
    const loan=op==='loanPay'||op==='cancelLoan',f=(loan?state.loans:state.fees).find(x=>x.id===id);
    need4_(f&&!f.closed&&f.left>0,'ماكو مبلغ متبقّي.');
    if(op.startsWith('cancel')){
      need4_(!f.paid&&!f.legacy,'السجل عنده تسديدات أو قديم.');
      return event(loan?'إلغاء دين':'إغلاق مستحق',f.name,0,loan?String(id):f.key.slice(4));
    }
    amount();need4_(n<=f.left,'المبلغ أكبر من المتبقّي.');
    return cash(loan&&f.side==='علي'?-n:n,loan?'تسديد '+f.side+' '+f.name:f.name,f.key);
  }
  const old=db.rows[id-1];need4_(old,'ما لكيت العملية.');
  const row=old.slice(),ref=String(row[12]||'');
  if(op==='edit'){
    need4_(!row[4]&&!ref&&row[9]!=='USD','احذف الحركة المرتبطة وسجّلها من سجلّها الصحيح.');
    amount();entry();wallet();need4_(date4_(a.day)&&a.day<=day);
    row[0]=a.day;row[1]=row[10]=Math.sign(old[1])*n;row[2]=name;row[8]=w;row[6]=category_(name,row[1]);
  }else{
    need4_((op==='delete'&&!row[4])||(op==='restore'&&row[4]),'حالة الحركة تغيّرت.');
    if(op==='restore'&&ref){
      if(/^(fee|debt):/.test(ref)){
        const f=[...state.fees,...state.loans].find(x=>x.key===ref);
        need4_(f&&!f.closed&&f.left>=Math.abs(row[1]),'المبلغ يتجاوز الباقي أو السجل مغلق.');
      }else need4_(!state.rows.some(x=>!x.deleted&&x.ref===ref),'هاي الدفعة مسددة.');
    }
    row[4]=op==='delete'?mid:'';
  }
  row[7]=mid;
  return {index:id-1,row};
}
