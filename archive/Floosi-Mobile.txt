// فلوسي | إعداد من الهاتف. افتح https://script.google.com في وضع سطح المكتب.
// أنشئ مشروعاً خاصاً والصق الملف كاملاً بدل المحتوى الافتراضي واحفظه.
// من ترس إعدادات المشروع أضف خاصية نص برمجي اسمها BOT_TOKEN وقيمتها توكن BotFather.
// ارجع للمحرر واختر setupMobile واضغط تشغيل، وراجع أذونات حسابك.
// افتح رابط تليغرام من سجل التنفيذ واضغط Start خلال عشر دقائق، بعدها انتظر التأكيد.
// لإصدار رابط جديد شغّل setupMobile من نفس المشروع. لا تشارك المشروع أو الرابط أو التوكن.
// ينشئ جدولاً جديداً بأول مرة فقط. لا ينقل السجلات من نسخة سابقة.
// لا تشغّل نفس التوكن بأي برنامج ثاني. لا تحتاج نشر أو Web App.
// التحقق من الرسائل كل دقيقة تقريباً، ضمن حدود Google Apps Script.
// دز -5000 أو +100000، وبعد السؤال دز السبب. «إلغاء» يلغي الطلب المعلّق.
// إذا كتبت السبب ويه المبلغ، راح يتسجل فوراً. تاريخ العملية هو تاريخ إرسال المبلغ.
// اكتب «رصيد» أو «الشهر» أو «اليوم» أو «تراجع».
// لا تحذف الصفوف أو ترتبها يدوياً. استخدم تراجع لإلغاء آخر قيد.
// إذا أردت التوقف شغّل الدالة stopFloosi. تبقى البيانات محفوظة بالجدول.
const BOOK = 'سجل فلوسي';
const HEAD = ['تاريخ بغداد','الحركة بالدينار','الوصف','رقم الرسالة','رقم رسالة التراجع'];
const HELP = 'للمصروف دز ‎-5000 وللدخل ‎+5000. راح أسألك عن السبب. جاوبني أو اكتب «إلغاء». تگدر أيضاً تكتب ‎-5000 غداء برسالة وحدة.\nاكتب رصيد، اليوم، الشهر، سنة 2027 أو تراجع.';
function setupMobile() {
  const lock=LockService.getScriptLock();
  if(!lock.tryLock(5000)) throw Error('انتظر شوي وجرّب مرة ثانية.');
  try {
    const p=prefs_();
    const token=(p.getProperty('BOT_TOKEN')||'').trim();
    if(!/^\d+:[\w-]{20,}$/.test(token)) throw Error('تأكد من إضافة BOT_TOKEN إلى خصائص النص البرمجي.');
    const me=telegram_(token,'getMe',{});
    if(p.getProperty('bot') && p.getProperty('bot')!==String(me.id)) throw Error('هذا المشروع مربوط ببوت مختلف.');
    if(telegram_(token,'getWebhookInfo',{}).url) throw Error('البوت مربوط بخدمة ثانية. استخدم بوت جديد.');
    let book;
    if(p.getProperty('book')) {
      book=SpreadsheetApp.openById(p.getProperty('book'));
      const sheet=book.getSheetByName(BOOK);
      if(!sheet || sheet.getRange(1,1,1,5).getValues()[0].join('|')!==HEAD.join('|'))
        throw Error('تأكد من اسم ورقة السجل وعناوينها.');
    } else {
      book=SpreadsheetApp.create('فلوسي | سجل المصاريف والإيداعات');
      book.setSpreadsheetTimeZone('Asia/Baghdad');
      const sheet=book.getSheets()[0];
      sheet.setName(BOOK);
      sheet.setRightToLeft(true).setFrozenRows(1);
      sheet.getRange(1,1,1,5).setValues([HEAD]).setBackground('#08473b').setFontColor('#ffffff').setFontWeight('bold');
      sheet.setColumnWidths(1,5,155);
      SpreadsheetApp.flush();
    }
    const owner=p.getProperty('owner');
    const code=owner?'':Utilities.getUuid().replace(/-/g,'').slice(0,16);
    p.setProperties({book:book.getId(),bot:String(me.id),BOT_TOKEN:token,code:code,expires:String(Date.now()+600000)});
    stopFloosi();
    ScriptApp.newTrigger('pollFloosi').timeBased().everyMinutes(1).create();
    if(!owner) {
      console.log('https://t.me/'+me.username+'?start='+code);
      console.log('أو دز هذا الأمر للبوت بالخاص خلال ١٠ دقائق');
      console.log('/start '+code);
    } else console.log('تم تشغيل المتابعة للحساب المرتبط.');
    console.log(book.getUrl());
  } finally {lock.releaseLock();}
}
function prefs_() {return PropertiesService.getScriptProperties();}
function stopFloosi() {
  for (const t of ScriptApp.getProjectTriggers()) {
    if (t.getHandlerFunction()==='pollFloosi') ScriptApp.deleteTrigger(t);
  }
}
function telegram_(token, method, args) {
  let data;
  try {
    const result = UrlFetchApp.fetch('https://api.telegram.org/bot'+token+'/'+method, {
      method:'post',contentType:'application/json',payload:JSON.stringify(args),muteHttpExceptions:true
    });
    data = JSON.parse(result.getContentText());
  } catch(e) {throw Error('تعذّر الاتصال بتليغرام.');}
  if (!data.ok) throw Error('تليغرام رفض الطلب '+method+' ('+data.error_code+'). تأكد من التوكن وعدم تشغيل نسخة ثانية.');
  return data.result;
}
function normalize_(text) {
  return text.replace(/[٠-٩]/g,x=>String(x.charCodeAt(0)-1632))
    .replace(/[۰-۹]/g,x=>String(x.charCodeAt(0)-1776))
    .replace(/[−﹣－➖]/g,'-').replace(/[＋➕]/g,'+').replace(/٬/g,',')
    .replace(/[\u200e\u200f\u061c\ufe0f]/g,'').trim();
}
function readAmount_(s) {
  const m=/^([+-])[ \t]*(\d{1,3}(?:,\d{3})+|\d+)(?:[ \t]+([^\n\r]{1,70}))?$/.exec(s);
  if(!m) return null;
  const amount=Number(m[2].replace(/,/g,''))*(m[1]==='-'?-1:1);
  const note=(m[3]||'').trim();
  if(!amount || Math.abs(amount)>1e12 || (note && (!/^[A-Za-z\u0621-\u064A\u0671-\u06D3]/.test(note) ||
      /[0-9=+@\-$€]|دولار|يورو|^(?:الف|ألف|آلاف|الاف|ألاف|مليون|ملايين|[kK])(?:\s|$)/.test(note)))) return null;
  return {amount:amount,note:note};
}
function money_(n) {return '\u200e'+String(n).replace(/\B(?=(\d{3})+(?!\d))/g,',')+' د.ع';}
function summary_(rows,period,short) {
  let income=0, spent=0;
  for(const r of rows) {
    if(!String(r[0]).startsWith(period) || r[4]) continue;
    if(r[1]>0) income+=Number(r[1]); else spent-=Number(r[1]);
  }
  const net='صافي '+period+'  '+money_(income-spent);
  return short?net:'حصلت '+money_(income)+'\nصرفت '+money_(spent)+'\n'+net;
}
function askReason_(pending) {
  const question=pending.amount>0?'🟢 شنو سبب الإيداع؟':'🔴 شنو سبب الصرف؟';
  return question+'\nالمبلغ '+money_(Math.abs(pending.amount))+'\nدز السبب أو اكتب «إلغاء».';
}
function record_(sheet, msg, day) {
  const text=normalize_(msg.text), year=day.slice(0,4);
  if(text==='/start'||text==='/help'||text==='مساعدة') return HELP;
  const last=sheet.getLastRow();
  const rows=last>1?sheet.getRange(2,1,last-1,5).getValues():[];
  const p=prefs_(), state=p.getProperties();
  const pending=state.pending ? JSON.parse(state.pending) : null;
  const duplicate=rows.find(r=>r[3]===msg.message_id||r[4]===msg.message_id);
  if(duplicate) {
    // Recover if the sheet write succeeded but saving state or sending the reply failed.
    if(pending && duplicate[3]===msg.message_id && msg.message_id>pending.id) {
      p.setProperties({pending:'',closed:String(pending.id)});
    }
    return 'العملية مسجّلة سابقاً.\n'+summary_(rows,String(duplicate[0]).slice(0,4),true);
  }
  if(msg.message_id===Number(state.closed)) return 'تمت معالجة هالمبلغ سابقاً.';
  if(msg.message_id===Number(state.cancelled)) return 'ألغيت الطلب. الرصيد ما تغيّر.';
  if(['رصيد','رصيدي','السنة','/balance'].includes(text)) return summary_(rows,year);
  if(/^سنة \d{4}$/.test(text)) return summary_(rows,text.slice(-4));
  if(text==='الشهر') return summary_(rows,day.slice(0,7));
  if(text==='اليوم') return summary_(rows,day);
  if(['إلغاء','الغاء','إلغاء العملية','/cancel'].includes(text) || (pending && text==='تراجع')) {
    if(!pending) return 'ما عندك مبلغ بانتظار السبب.';
    p.setProperties({pending:'',closed:String(pending.id),cancelled:String(msg.message_id)});
    return 'ألغيت الطلب. الرصيد ما تغيّر.';
  }
  if(text==='تراجع') {
    for(let i=rows.length-1;i>=0;i--) {
      if(rows[i][4]) continue;
      rows[i][4]=msg.message_id;
      sheet.getRange(i+2,5).setValue(msg.message_id);
      SpreadsheetApp.flush();
      return 'ألغيت آخر عملية '+money_(rows[i][1])+'\n'+summary_(rows,String(rows[i][0]).slice(0,4),true);
    }
    return 'ما عندك عملية تلغيها.';
  }
  let entry;
  if(pending) {
    if(msg.message_id===pending.id) return askReason_(pending);
    if(!/^[A-Za-z\u0621-\u064A\u0671-\u06D3]/.test(text) || text.length>70 ||
       /[\n\r]|[+\-]\s*\d/.test(text)) {
      return 'ما سجّلت شي جديد. بعدني أنتظر سبب المبلغ السابق.\n'+askReason_(pending);
    }
    entry={amount:pending.amount,note:text};
    day=pending.day;
  } else {
    entry=readAmount_(text);
    if(!entry) return 'ما سجّلت شي. اكتب المبلغ كامل بالدينار برسالة وحدة.\n'+HELP;
    if(!entry.note) {
      const request={id:msg.message_id,day:day,amount:entry.amount};
      p.setProperties({pending:JSON.stringify(request)});
      return askReason_(request);
    }
  }
  const row=[day,entry.amount,entry.note,msg.message_id,''];
  if(last===sheet.getMaxRows()) sheet.insertRowsAfter(last,500);
  sheet.getRange(last+1,1,1,5).setNumberFormats([['@','+#,##0;[Red]-#,##0;0','@','0','0']]).setValues([row]);
  SpreadsheetApp.flush();
  if(pending) p.setProperties({pending:'',closed:String(pending.id)});
  rows.push(row);
  return (entry.amount>0?'🟢 حصلت ':'🔴 صرفت ')+money_(Math.abs(entry.amount))+' · '+entry.note+'\n'+summary_(rows,day.slice(0,4),true);
}
function pollFloosi() {
  const lock=LockService.getScriptLock();
  if(!lock.tryLock(500)) return;
  try {
    const p=prefs_(), config=p.getProperties();
    if(!config.BOT_TOKEN || !config.bot || !config.BOT_TOKEN.startsWith(config.bot+':')) return;
    const opts={timeout:0,limit:20,allowed_updates:['message']};
    if(config.offset && Date.now()-Number(config.seen)<6*86400000) opts.offset=Number(config.offset);
    const updates=telegram_(config.BOT_TOKEN,'getUpdates',opts);
    let sheet;
    for(const update of updates) {
      const m=update.message;
      if(m && m.chat.type==='private' && m.from && !m.from.is_bot && m.from.id===m.chat.id && m.text) {
        const uid=String(m.from.id);
        if(!config.owner && config.code && Date.now()<Number(config.expires) && m.text.trim()==='/start '+config.code) {
          config.owner=uid;
          p.setProperties({owner:uid,code:'',expires:'0'});
        }
        if(config.owner===uid) {
          let reply;
          if(m.text.startsWith('/start ')) reply='🔒 الحساب مربوط.\n'+HELP;
          else {
            if(!sheet) sheet=SpreadsheetApp.openById(config.book).getSheetByName(BOOK);
            const day=Utilities.formatDate(new Date(m.date*1000),'Asia/Baghdad','yyyy-MM-dd');
            reply=record_(sheet,m,day);
          }
          telegram_(config.BOT_TOKEN,'sendMessage',{chat_id:m.chat.id,text:reply});
        }
      }
      p.setProperties({offset:String(update.update_id+1),seen:String(Date.now())});
    }
  } finally {lock.releaseLock();}
}
