from pathlib import Path as P
s=P('../v4/ui.html').read_text()
def rep(a,b):
 global s
 assert a in s,a
 s=s.replace(a,b)
rep("  if(a.op==='delete')pop", """  if((a.op==='add'&&a.sign===1)||a.op==='feePay'){showSplit5(M.rows.length);return}
  if(a.op==='delete')pop""")
rep(" if(tab==='home'){",""" if(tab==='available')return available5();
 if(tab==='alerts')return alerts5();
 if(tab==='split')return splitPanel5();
 if(tab==='calendar')return calendar5();
 if(tab==='insights')return insights5();
 if(tab==='home'){""")
rep("   title('آخر العمليات'" if "   title('آخر العمليات'" in s else "  title('آخر العمليات'", "  title('آخر العمليات'")
rep("  ((dueLoans||dueSubs)?", """  button('<span>المتاح للصرف · 30 يوم</span><b>'+moneyVal(M.plan.available)+'</b>'+icon('left'),"go('available')",'planLink')+
  '<div class="chips quick5">'+goBtn('التقويم','calendar')+goBtn('التحليل','insights')+goBtn('التنبيهات · '+M.alerts.length,'alerts')+'</div>'+
  ((dueLoans||dueSubs)?""")
rep("title('المزيد')+grid([[", """title('المزيد')+grid([['المتاح للصرف','available'],['التقويم المالي','calendar'],['توزيع الدخل','split'],['تحليل الصرف','insights'],['التنبيهات','alerts'],[""")
rep("title('الإعدادات')+box","title('الإعدادات')+grid(goBtn('توزيع الدخل','split')+goBtn('التنبيهات','alerts'))+box")
rep("مثل سابقاً، التوفير سجل مستقل. ما يغيّر رصيد محافظك.","التوفير ما يغيّر رصيد محافظك. المدّخر الحالي ينحجز من المتاح للصرف إلا إذا اخترت مبلغ حجز ثابت.")
rep("function setWallet(i){draft.w=wallets[i];review()}","function setWallet(i){draft.w=i===3?'دولار':wallets[i];review()}")
rep("let html=receipt(r);", """let html=receipt(r);
 if(!r.deleted&&r.n>0&&(!r.ref||r.ref.startsWith('fee:')))html+=button('توزيع الدخل المقترح','showSplit5('+i+')','wide');
 if(r.rate)html+=help5('سعر الصرف عند التسجيل · '+money(r.rate));""")
rep("+box(head)+tabs(sub?", "+(sub?subHead5():box(head))+tabs(sub?")
rep("const summary=f.closed?", "const summary=sub&&!f.stopped?next5(f)+' · '+day(f.next):f.closed?")
rep("money(sub||!f.left||f.closed?f.n:f.left)", "(sub?amount5(f):money(!f.left||f.closed?f.n:f.left))")
rep("'قيمة العمل',money(f.n)", "'قيمة العمل',sub?amount5(f):money(f.n)")
rep("  if(sub){\n   if(!f.paid)", """  if(!sub&&!loan&&f.left)body+=button(f.due?'تغيير موعد الأجر':'تحديد موعد الأجر','editFee5('+i+')','wide');
  if(sub){
   body+=help5(next5(f)+' · '+day(f.next));
   if(!f.paid)""")
rep("body+=button('إيقاف الاشتراك'", "body+=subSaving5(f)+button('إيقاف الاشتراك'")
rep("(sub?'<label>التكرار", """(sub?'<label>عملة الاشتراك<select id="cur"><option value="IQD">دينار عراقي</option><option value="USD" '+(!M.fx?'disabled':'')+'>دولار أمريكي'+(!M.fx?' · حدّد سعره أولاً':'')+'</option></select></label>':'')+
 (sub?'<label>التكرار""")
rep("(loan||sub?'<label>'+(sub?'تاريخ أول دفعة غير مسدّدة':'موعد التسديد (اختياري)')", "(true?'<label>'+(sub?'تاريخ أول دفعة غير مسدّدة':loan?'موعد التسديد (اختياري)':'موعد استلام الأجر (اختياري)')")
rep(" if(tab==='subs')draft.months=Number($('#months').value);",""" if(tab==='subs'){
  draft.months=Number($('#months').value);
  if($('#cur').value==='USD'){dollarPad5();return}
 }""")
rep("box(line(esc(a.name),money(a.n))", "box(line(esc(a.name),amount5(a))")
rep("button('تغيير المبلغ','pad()','wide')", "button('تغيير المبلغ','returnPad5()','wide')")
rep(" const after=M.total+n-", """ const usdSub=a.op==='subPay'&&getRecord(a.id).cents;
 const walletChoices=usdSub?[...wallets,'دولار']:wallets;
 const after=M.total+n-""")
rep("tabs(wallets,'setWallet',wallets.indexOf(a.w))","tabs(walletChoices,'setWallet',walletChoices.indexOf(a.w))")
rep("(a.op==='subPay'?'<small>عن '", """(usdSub?'<p>'+dollars5(usdSub)+' · بسعر '+money(M.fx)+'</p>':'')+(a.op==='subPay'?'<small>عن '""")
rep("amount=full?String(draft.max):'';full?review():pad()", """amount=full?String(draft.max):'';full?review():pad()""")
rep("const label", "const label") if "const label" in s else None
P('ui.html').write_text(s)
