from pathlib import Path
def edit(file,changes):
 p=Path(file)
 t=p.read_text()
 for a,b in changes:
  assert a in t,a
  t=t.replace(a,b)
 p.write_text(t)
edit('core.js',[("daily:c.daily==='on'", "daily:c.daily==='on',goal:goal_(db),backups:c.backups!=='off',fx:Number(c.fx||0)"),
("  if(op==='setting'){","""  if(op==='newGoal'){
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
  if(op==='setting'){"""),
("s.paid=s.due>day;","s.paid=s.due>day;"),
])
edit('server.js', [('day,c.wallet,c.fx,c.daily,','day,c.wallet,c.fx,c.daily,c.backups,'),('      else if(plan.setting)',"""      else if(plan.backups){p.setProperty('backups',plan.backups);c.backups=plan.backups}
      else if(plan.fx){p.setProperties({fx:plan.fx,quick:''});c.fx=plan.fx}
      else if(plan.setting)"""),("home:'افتح مصاريفي'","saving:'التوفير',home:'افتح مصاريفي'"),("const map={'مصاريفي'","const map={'التوفير':'saving','النسخ':'settings','مصاريفي'")])
edit('demo.js',[(' if(x.setting)',""" if(x.backups)prefs.backups=x.backups;
 if(x.fx)prefs.fx=x.fx;
 if(x.setting)""")])
edit('build.py',[("'category_','budget_'","'category_','budget_','goal_'"),("['⚡ سرعة','📖 مساعدة']","['🏦 التوفير','🗄 نسخة الآن'],['⚡ سرعة','📖 مساعدة']")])
edit('ui.html',[
(" }else if(tab==='settings'", """ }else if(tab==='saving'){
  const g=M.goal;
  main.innerHTML=title('التوفير')+(g?box('<b>'+esc(g.name)+'</b>'+line('الهدف',money(g.amount))+line('المدّخر',money(g.saved))+line('الباقي',money(g.amount-g.saved))+'<div class="chart"><div style="width:'+Math.min(100,g.saved*100/g.amount)+'%"></div></div>'):'')+
   (!g||g.saved>=g.amount?primary('هدف جديد','newGoal()'):'')+
   (g?grid((g.saved<g.amount?button('ادّخر','goalChange(1)'):'')+(g.saved?button('اسحب من التوفير','goalChange(-1)'):'')):'')+'<p class="quiet">مثل سابقاً، التوفير سجل مستقل. ما يغيّر رصيد محافظك.</p>';
 }else if(tab==='settings'"""),
("['المحذوفات','trash'],","['التوفير','saving'],['المحذوفات','trash'],"),
("+'<p class=\"quiet\">التسجيل", "+'<p class=\"quiet\">التسجيل"),
("function setDefault(i)", """function newGoal(){pop('هدف ادّخار','<label>اسم الهدف<input id="goal" maxlength="60"></label>'+primary('اختيار المبلغ','goalAmount()'))}
function goalAmount(){if(!$('#goal').value.trim())return;draft={op:'newGoal',name:$('#goal').value.trim()};amount='';pad()}
function goalChange(sign){draft={op:sign===1?'saveGoal':'withdraw',name:M.goal.name,max:sign===1?M.goal.amount-M.goal.saved:M.goal.saved};amount='';pad()}
function backupSetting(){draft={op:'backupSetting',on:!M.backups};confirmAction(M.backups?'توقف النسخ الأسبوعي؟':'تفعّل النسخ الأسبوعي؟','النسخ القديمة تبقى بحساب Google.')}
function fxStart(){draft={op:'fx',name:'قيمة دولار واحد بالدينار'};amount='';pad()}
function setDefault(i)"""),
("goBtn('المحافظ','wallets','wide');","button(M.backups?'إيقاف النسخ الأسبوعي':'تشغيل النسخ الأسبوعي','backupSetting()','wide')+button('سعر الدولار · '+(M.fx||'تحديد'),'fxStart()','wide')+goBtn('المحافظ','wallets','wide');"),
("if(a.op==='budget'){confirmAction","""if(['saveGoal','withdraw','fx'].includes(a.op)){confirmAction(a.op==='fx'?'تحديد سعر الدولار':a.op==='withdraw'?'سحب من التوفير':'إضافة للتوفير',box(money(a.n)));return}
 if(a.op==='budget'){confirmAction"""),
("day=d=>d===M.day?'اليوم':esc(d)","day=d=>d===M.day?'اليوم':'<bdi dir=\"ltr\">'+esc(d)+'</bdi>'")])
