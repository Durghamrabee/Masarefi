function random4_(){return (Utilities.getUuid()+Utilities.getUuid()).replace(/-/g,'')}
function rev4_(db,c,day){
  const digest=Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256,JSON.stringify([day,c.wallet,c.fx,c.daily,c.backups,c.plan5,db.rows,db.log]),Utilities.Charset.UTF_8);
  return Utilities.base64EncodeWebSafe(digest);
}
function screen4_(c,route){
  const db=open_(c),today=day_(new Date()),key=random4_();
  props_().setProperties({access4:key,until4:String(Date.now()+20*60*1000)});
  const data={model:model4_(db,c,today),revision:rev4_(db,c,today),key,route};
  const html=APP4.replace('__BOOT__',()=>JSON.stringify(data).replace(/</g,'\\u003c').replace(/>/g,'\\u003e').replace(/&/g,'\\u0026'));
  return HtmlService.createHtmlOutput(html).addMetaTag('viewport','width=device-width, initial-scale=1').setTitle('مصاريفي');
}
function applyMasarefi(key,revision,action){
  // google.script.run is public. Only a current one-use write key, issued to
  // the private chat through a single-use launch link, may modify a record.
  const p=props_();
  const valid=()=>typeof key==='string'&&key.length===64&&p.getProperty('access4')===key&&Date.now()<Number(p.getProperty('until4'));
  if(!valid())throw Error('انتهت الجلسة. افتح الأزرار مرّة ثانية من البوت.');
  return locked_(()=>{
    need4_(valid(),'تم استخدام هذا الطلب أو انتهت الجلسة. افتح البوت من جديد.');
    const c=config_(),stamp=stamp_(new Date()),day=stamp.slice(0,10),db=open_(c);
    const conflict=rev4_(db,c,day)!==revision;
    if(!conflict&&action&&action.op!=='refresh'){
      need4_(!c.pending,'كمّل الطلب المعلّق بتليغرام أو الغِه أولاً.');
      const mid=4000000000000+db.log.length+db.rows.length;
      let plan;
      try{plan=action4_(db,c,action,stamp,mid)}catch(err){return {error:err.message}}
      // Invalidate before writing. Even after an interrupted response, a retry cannot debit twice.
      p.setProperty('access4','');
      if(plan.row)ledgerWrite_(db,plan.index,plan.row);
      else if(plan.event)event_(db,...plan.event);
      else if(plan.plan5){p.setProperty('plan5',plan.plan5);c.plan5=plan.plan5}
      else if(plan.backups){p.setProperty('backups',plan.backups);c.backups=plan.backups}
      else if(plan.fx){p.setProperties({fx:plan.fx,quick:''});c.fx=plan.fx}
      else if(plan.setting){p.setProperty('daily',plan.setting);c.daily=plan.setting}
      else if(plan.wallet){p.setProperty('wallet',plan.wallet);c.wallet=plan.wallet}
      SpreadsheetApp.flush();
    }
    const next=random4_();
    p.setProperty('access4',next);
    return {model:model4_(db,c,day),revision:rev4_(db,c,day),key:next,conflict};
  });
}
function launch4_(c,route){
  const url=(c.WEB_APP_URL||ScriptApp.getService().getUrl()||'').trim();
  if(!/^https:\/\/script\.google\.com\/macros\/s\/[\w-]+\/exec$/.test(url))return send_(c,'تأكد من رابط النشر في WEB_APP_URL.');
  const ticket=random4_();
  props_().setProperties({ticket,ticketUntil:String(Date.now()+120000),route4:route});
  const label={available:'المتاح للصرف',insights:'تحليل الصرف',calendar:'التقويم المالي',split:'توزيع الدخل',alerts:'التنبيهات',saving:'التوفير',home:'افتح مصاريفي',list:'العمليات',in:'إيداع',out:'صرف',loans:'سجل الديون',subs:'سجل الاشتراكات',fees:'المستحقات',wallets:'المحافظ',reports:'التقارير',settings:'الإعدادات',trash:'المحذوفات',budget:'الميزانية',work:'شغلي'}[route]||'افتح مصاريفي';
  return api_(c,'sendMessage',{chat_id:c.owner,text:'زر خاص إلك، يفتح مرّة وحدة خلال دقيقتين. لا تشارك الرابط.',protect_content:true,reply_markup:{inline_keyboard:[[{text:label,web_app:{url:url+'?view='+ticket}}]]}});
}
function route4_(s){
  const map={'المتاح للصرف':'available','التحليل':'insights','تحليل الصرف':'insights','التقويم':'calendar','التقويم المالي':'calendar','توزيع الدخل':'split','التنبيهات':'alerts','التوفير':'saving','النسخ':'settings','مصاريفي':'home','الرئيسية':'home','السجل':'list','العمليات':'list','آخر العمليات':'list','صرف':'out','إيداع':'in','ايداع':'in','الديون':'loans','الاشتراكات':'subs','الالتزامات':'subs','مستحقاتي':'fees','المستحقات':'fees','المحافظ':'wallets','التقارير':'reports','الإعدادات':'settings','المحذوفات':'trash','الميزانية':'budget','شغلي':'work','بحث':'list','تراجع':'list'};
  if(Object.prototype.hasOwnProperty.call(map,s))return map[s];
  if(/^(حذف|تعديل|استرجاع|تصنيف)( |$)/.test(s))return 'list';
  if(/^(قبض|إلغاء مستحق|الغاء مستحق)( |$)/.test(s))return 'fees';
  if(/^تسديد( |$)/.test(s))return 'loans';
  return '';
}
