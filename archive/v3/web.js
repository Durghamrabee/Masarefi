function panelLink_(c){
  const url=(c.WEB_APP_URL||ScriptApp.getService().getUrl()||'').trim();
  if(!/^https:\/\/script\.google\.com\/macros\/s\/[\w-]+\/exec$/.test(url)){
    send_(c,'لإظهار اللوحة انشر نفس المشروع كـ Web app وأضف رابط /exec إلى WEB_APP_URL. راجع الدليل.');
    return;
  }
  const secret=Utilities.getUuid().replace(/-/g,'')+Utilities.getUuid().replace(/-/g,'');
  props_().setProperties({ticket:secret,ticketUntil:String(Date.now()+120000)});
  api_(c,'sendMessage',{chat_id:c.owner,text:'الرابط خاص ومؤقت، يفتح مرة واحدة خلال دقيقتين.',
    protect_content:true,reply_markup:{inline_keyboard:[[{text:'افتح مصاريفي',web_app:{url:url+'?view='+secret}}]]}});
}
function doGet(e){
  const v=e && e.parameter && e.parameter.view;
  const denied=()=>ContentService.createTextOutput('الرابط غير متاح. اطلب رابطاً جديداً من بوتك.');
  if(!v||v.length!==64) return denied();
  return locked_(()=>{
    const c=config_();
    if(v!==c.ticket || !(Date.now()<Number(c.ticketUntil))) return denied();
    props_().setProperties({ticket:'',ticketUntil:'0'});
    const model=dashboard_(open_(c),c,stamp_(new Date()));
    return HtmlService.createHtmlOutput(render_(model)).addMetaTag('viewport','width=device-width, initial-scale=1').setTitle('مصاريفي');
  });
}
function dashboard_(db,c,stamp){
  const rows=db.rows.filter(r=>!r[4]).map(r=>[r[0],r[5]||'',Number(r[1]),String(r[2]),r[6]||category_(String(r[2]),r[1]),r[8]||'كاش']);
  const day=stamp.slice(0,10),g=goal_(db);
  return {stamp,rows,balances:wallets_(db,c),limit:budget_(db,day.slice(0,7)),daily:safe_(db,c,day).daily,goal:g};
}
function render_(model){
  return PAGE.replace('__MODEL__',()=>JSON.stringify(model).replace(/</g,'\\u003c').replace(/>/g,'\\u003e').replace(/&/g,'\\u0026'));
}
