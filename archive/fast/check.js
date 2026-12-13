// Verify a public POST reaches this exact project before switching Telegram.
function checkDeployment_(url){
  const nonce=Utilities.getUuid().replace(/-/g,'');
  const p=props_();
  p.setProperty('fastCheck',nonce);
  let ok=false;
  try{
    const r=UrlFetchApp.fetch(url+'?check='+nonce,{method:'post',contentType:'application/json',
      payload:'{}',muteHttpExceptions:true,followRedirects:false});
    ok=r.getResponseCode()===200 && r.getContentText().includes('MasarefiFastReady');
  }catch(e){}finally{p.setProperty('fastCheck','');}
  if(!ok) throw Error('فحص رابط النشر ما نجح. تأكد من New version وAnyone ومن رابط /exec في WEB_APP_URL. ما تغيّر وضع الاستقبال.');
}
function checkSpeed(){admin_();
  const c=config_(), info=api_(c,'getWebhookInfo',{});
  const direct=!!(info.url && c.hookKey && info.url.endsWith('?k='+c.hookKey) && c.mode==='fast');
  console.log(direct?'الاستقبال المباشر مضبوط. أرسل سرعة للبوت للتأكد.':'الاستقبال المباشر غير مفعّل لهذا الإصدار.');
  console.log('رسائل تنتظر التسليم '+Number(info.pending_update_count||0));
  if(info.last_error_date) console.log('آخر خطأ في التسليم بتوقيت بغداد '+stamp_(new Date(info.last_error_date*1000)));
}
