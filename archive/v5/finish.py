from pathlib import Path as P
p=P('ui.html')
s=p.read_text().replace(' if(busy)return;\n tab=t;',""" if(busy)return;
 clearTimeout(timer);$('#toast').textContent='';
 tab=t;""")
s=s.replace("(true?'<label>'+(sub?", "('<label>'+(sub?").replace("M.day:'')+'\"></label>':'')+", "M.day:'')+'\"></label>')+")
s=s.replace("const after=M.total+n-(a.op==='edit'?find(a.id).n:0);", """const old=a.op==='edit'?find(a.id):null;
 const availableInWallet=M.balances[a.w]-(old&&old.w===a.w?old.n:0);
 const debit=a.w==='دولار'?usdSub/100:Math.abs(n);
 const short=!transfer&&n<0&&debit>availableInWallet;
 const after=a.w==='دولار'?M.total-Math.round(M.balances[a.w]*M.fx)+Math.round((M.balances[a.w]-debit)*M.fx):M.total+n-(old?old.n:0);""")
s=s.replace("(cash?'<label>تاريخ الحركة", """(short?'<div class="hot">رصيد '+esc(a.w)+' أقل من الدفعة. إذا تأكّد الحفظ يصير رصيد هالمحفظة سالب.</div>':'')+
 (cash?'<label>تاريخ الحركة""")
s=s.replace("item(r){return","item(r){return")
s=s.replace("moneyVal(M.total-r.value)","moneyVal(r.usd?M.total-Math.round(M.balances['دولار']*M.fx)+Math.round((M.balances['دولار']-r.usd)*M.fx):M.total-r.value)")
p.write_text(s)
p=P('verify.py')
s=p.read_text().replace("click('المتاح للصرف · 30 يوم 57,000 د.ع') if False else ","").replace("if w==375:t.screenshot(path='v5/'+s+'.png')","if w==375:t.screenshot(path='v5/'+s+'.png')")
s=s.replace("  bal(190000);snap('home')","""  bal(190000);snap('home')
  if w==375:
   for btn in ['available','calendar','subs','insights','alerts','split']:
    t.evaluate("go('"+btn+"')");snap('doc-'+btn)
   t.evaluate("go('home')")
""")
p.write_text(s)
