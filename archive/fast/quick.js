// Summary only. No transaction reasons or full history in this short-lived snapshot.
function resetQuick_(){props_().setProperty('quick','');}
function snapshot_(db,c,month){
  const view=wallets_(db,c);
  const maxId=db.rows.reduce((n,r)=>Math.max(n,Number(String(r[3]).split('-')[0])||0,Number(r[4])||0,Number(r[7])||0),0);
  return {book:c.book,month,until:Date.now()+900000,rows:db.rows.length,fx:c.fx||'',
    maxId:db.log.reduce((n,r)=>Math.max(n,Number(r[6])||0),maxId),view,
    net:totals_(db.rows,month.slice(0,4)).net,spent:totals_(db.rows,month).spent,
    cap:budget_(db,month)};
}
function cached_(c,month){
  if(!c.quick) return null;
  try{
    const q=JSON.parse(c.quick);
    if(q.book===c.book && q.month===month && q.until>Date.now() && q.fx===(c.fx||'')) return q;
  }catch(e){}
  return null;
}
function quickReply_(c,m,stamp,start){
  if(!m.text) return null;
  const raw=normalize_(m.text),s=plain_(raw),pending=c.pending?JSON.parse(c.pending):null;
  if(s==='سرعة'||s==='السرعة'||s==='/ping'){
    const delay=Math.max(0,Math.round((start-m.date*1000)/1000));
    return message_('⚡ '+(c.mode==='fast'?'استقبال مباشر عبر Webhook':'فحص دوري كل دقيقة تقريباً')+
      '\nالوقت التقريبي من إرسال الرسالة لبدء المعالجة '+delay+' ثانية. ما يشمل توصيل الرد.');
  }
  if(['/start','/help','مساعدة','القائمة'].includes(s)) return message_(HELP+(pending?'\n'+ask_(pending):''));
  if(['إلغاء','الغاء','إلغاء العملية','/cancel'].includes(s)||(pending&&s==='تراجع')){
    props_().setProperty('pending','');
    return message_(pending?'ألغيت الطلب. الرصيد ما تغيّر.':'ما عندك مبلغ معلّق.');
  }
  if(s==='تحديث الرصيد') {
    resetQuick_();
    const db=open_(c);
    const q=snapshot_(db,c,stamp.slice(0,7));
    props_().setProperty('quick',JSON.stringify(q));
    return message_(balance_(db,c));
  }
  if(['رصيد','رصيدي','/balance'].includes(s)){
    const q=cached_(c,stamp.slice(0,7));
    if(q) return message_(formatBalance_(q.view,c));
    const db=open_(c);
    props_().setProperty('quick',JSON.stringify(snapshot_(db,c,stamp.slice(0,7))));
    return message_(balance_(db,c));
  }
  if(raw.length>220 || pending && pending.stage) return null;
  if(!pending && /^[+-]/.test(raw)){
    const entry=parseCash_(raw,c);
    if(entry && !entry.note){
      const request={id:m.message_id,...entry,day:stamp.slice(0,10),time:stamp.slice(11)};
      props_().setProperty('pending',JSON.stringify(request));
      return message_(ask_(request));
    }
  }
  return null;
}
function saveCash_(db,c,row){
  const month=row[0].slice(0,7),n=row[1],q=db.quick||snapshot_(db,c,month);
  if(db.quick) write_(db.ledger,q.rows+2,row,FMT);
  else ledgerWrite_(db,db.rows.length,row);
  SpreadsheetApp.flush();
  const before=q.spent;
  q.rows++; q.maxId=Math.max(q.maxId,Number(row[3]));
  q.net+=n;
  if(n<0) q.spent-=n;
  const usd=row[9]==='USD';
  q.view.w[row[8]]+=usd?row[10]:n;
  q.view.total+=usd?row[10]*Number(c.fx):n;
  props_().setProperties({pending:'',quick:JSON.stringify(q)});
  const budget=n<0?budgetNote_(month,q.cap,q.spent,before):'';
  return message_((n>0?'🟢 إيداع':'🔴 صرف')+' · '+rowText_(row)+'\nرصيد المحافظ '+money_(q.view.total)+'\nصافي '+month.slice(0,4)+'  '+money_(q.net)+(budget?'\n'+budget:''));
}
function cashDb_(c,m,stamp){
  // Only an ordinary signed payment with its reason can use the append shortcut.
  const pending=c.pending?JSON.parse(c.pending):null;
  if(!m.text || pending && pending.stage) return null;
  const raw=normalize_(m.text), s=plain_(raw);
  if(pending){
    if(!valid_(s)||m.message_id===pending.id||/^[\/=+@-]/.test(raw)||
      MAIN.flat().some(b=>plain_(b)===s)||['سبب آخر','السجل','الاعدادات','السنه','الديون','رسم','ميزانية','رصيد','رصيدي','سرعة'].includes(s)||
      /^(بحث|شكد|تعديل|حذف|سنة|شهر|استرجاع|ميزانية|لي|علي|تسديد|هدف|ادخار|تقرير|سحب)\s/.test(s))return null;
  }else if(!/^[+-]/.test(raw)||!parseCash_(raw,c)) return null;
  const q=cached_(c,(pending?pending.day:stamp).slice(0,7));
  if(!q||m.message_id<=q.maxId) return null;
  const ledger=SpreadsheetApp.openById(c.book).getSheetByName(BOOK);
  if(!ledger || ledger.getLastRow()!==q.rows+1) return null;
  return {quick:q,ledger,rows:[],log:[]};
}
