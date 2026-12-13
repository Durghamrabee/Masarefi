from pathlib import Path
import json
s,ui=Path('../Masarefi-Fast.txt').read_text().split('const PAGE=',1)
ui=json.loads(ui.strip().rstrip(';'))
def rep(a,b):
 global s
 assert a in s,a
 s=s.replace(a,b)
def block(a,b,repl):
 global s
 i=s.index(a);j=s.index(b,i)
 s=s[:i]+repl+s[j:]
rep('مصاريفي V3.1','مصاريفي V3.2')
rep('نسخة قبل تحديث V3','نسخة قبل تحديث V3.2')
rep("const MAIN=[[","const MAIN=[['💼 شغلي','📊 أرباحي','📁 مشاريعي'],['🧾 مستحقاتي','📈 متوسط دخلي'],[")
rep('🗓 المتاح اليوم','⏳ شكد تكفيني')
rep("['💼 راتب','🛠 عمل','🎁 هدية']","['💻 برمجة','🛠 صيانة','✏️ تصميم'],['🎁 هدية','💼 عمل']")
rep('«راتبي يوم 25» يحدد موعد الراتب.','«شغلي» للقبض والمشاريع. «شكد تكفيني» لتقدير المدة.')
rep("'🟢 شنو سبب الإيداع؟'", "'🟢 شنو سبب الإيداع؟ اكتب نوع الشغل أو نوع الشغل / اسم المشروع.'")
rep('  if(!pending){\n    const special=v3_', '''  if(pending && /^(تصنيف|قبض|إلغاء مستحق|الغاء مستحق|تكلفة \\d|مستحق |مشروع |شغلي|أرباحي|مشاريعي|مستحقاتي|متوسط دخلي|شكد تكفيني)/.test(s))
    return message_('كمّل المبلغ السابق أو دز إلغاء أولاً.\\n'+ask_(pending));
  if(!pending){
    const job=jobs_(db,c,s,raw,stamp,mid);
    if(job) return job;
    const special=v3_''')
rep('mid===pending.id || !valid_(s)','mid===pending.id || !workName_(s)')
rep("  return {amount:amount,note:note};","  if(note.includes('/')&&!workName_(note)) return null;\n  return {amount:amount,note:note};")
rep("if(action==='استرجاع' && r[12] && db.rows.some", """if(link_(r)){
    if(action==='تعديل') return 'حتى تصحّح دفعة مستحق، احذف الحركة ثم استخدم قبض من جديد.';
    if(action==='استرجاع'){
      const f=fees_(db).find(x=>x.id===r[12].slice(4));
      if(!f||f.left<Number(r[1])) return 'الاسترجاع يتجاوز الباقي من المستحق أو المستحق مغلق.';
    }
  }
  if(action==='استرجاع' && r[12] && !link_(r) && db.rows.some""")
rep('function category_(note,n){',"""function category_(note,n){
  if(n<0 && (note.includes('/')||note.startsWith('تكلفة '))) return 'تكاليف الشغل';""")
block('function safe_(', 'function billsText_','')
block('  if((m=/^راتبي يوم', "  if(s==='الالتزامات')", '')
rep("مستبعدة.</small></body></html>';", "مستبعدة.</small>'+workPdf_(db,year)+'</body></html>';")
rep('daily:safe_(db,c,day).daily,goal:g','runway:runway_(db,c,day),work:jobStats_(db.rows,"").types,fees:fees_(db).filter(f=>f.left>0),avgs:averages_(db.rows,day),goal:g')
rep("  const lines=['📊 '+month", "  const lines=['📊 '+month")
rep("  if(before.spent){","  lines.push(runway_(db,c,day).label);\\n  if(before.spent){".replace('\\n','\n'))
rep("const marker=''","") if "const marker=''" in s else None
rep("  if(!job", "  if(!job") if "  if(!job" in s else None
ui=ui.replace("'المقترح اليومي حتى الراتب '+num(D.daily)+' د.ع'", "D.runway.label+' · متوسط الصرف '+num(D.runway.avg)+' د.ع باليوم'")
ui=ui.replace('<div class="tools"><h2>حركة الشهر', '''<section class="jobs"><h2>شغلي من البداية</h2><div id="jobTotals"></div><div id="jobs"></div><div id="openFees"></div></section>
<div class="tools"><h2>حركة الشهر''')
ui=ui.replace('function draw(){', '''const jobList=$('jobs'), jobTotals=$('jobTotals'), feeBox=$('openFees');
jobTotals.append(pair('متوسط الدخل اليومي',num(D.avgs.daily)),pair('متوسط الدخل الشهري',num(D.avgs.monthly)));
const detail=el('details');detail.append(el('summary','صافي الشغل حسب النوع'));
for(const j of D.work){const r=pair(j.name,num(j.net));r.firstChild.append(el('small','دخل '+num(j.income)+' · كلفة '+num(j.cost)));detail.append(r)}
if(D.work.length)jobList.append(detail);else jobList.append(el('small','سجّل أول أجر حتى تظهر الأرباح.'));
let feeDetail=el('details');feeDetail.append(el('summary','أجور بانتظار القبض · '+num(D.fees.reduce((x,f)=>x+f.left,0))));
for(const f of D.fees)feeDetail.append(pair('#'+f.id+' · '+f.name,num(f.left)));
feeBox.append(feeDetail);
function draw(){''')
ui=ui.replace('</style>','.jobs{margin-top:14px}.jobs small{display:block}summary{padding:7px 0;color:var(--mint);font-weight:bold;cursor:pointer}</style>')
assert 'D.runway.label' in ui and 'jobTotals' in ui
Path('../Masarefi-3.2.txt').write_text(s+Path('work.js').read_text()+'\nconst PAGE='+json.dumps(ui,ensure_ascii=False)+';\n')
