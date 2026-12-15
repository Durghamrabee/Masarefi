
/**
 * ألصق هذه الدالة الإضافية في مشروع Apps Script الخاص بك بجانب كود V5.
 * شغّلها من المحرر فقط. لا تنشرها كواجهة ويب.
 * تحفظ ملفاً خاصاً في Google Drive، ولا تعدل سجلات البوت.
 */
function exportMasarefiAndroidCutover(){
  admin_();
  locked_(()=>{
    const c=config_(),db=open_(c),day=day_(new Date()),m=model4_(db,c,day);
    const commitments=[];
    for(const d of m.loans.filter(x=>!x.closed&&x.left>0))
      commitments.push({kind:d.side==='علي'?'payable':'receivable',name:d.name,amount:d.left,due:d.due||null,repeat:'none'});
    for(const f of m.fees.filter(x=>!x.closed&&x.left>0))
      commitments.push({kind:'fee',name:f.name,amount:f.left,due:f.due||null,repeat:'none'});
    for(const s of m.subs.filter(x=>!x.stopped))
      commitments.push({kind:'subscription',name:s.name,amount:s.n,due:s.next,repeat:s.months===12?'yearly':'monthly'});
    const data={format:'masarefi-v5-cutover',version:1,day,balances:m.balances,total:m.total,fx:m.fx,
      commitments,reserve:m.plan.savings,goal:m.goal?m.goal.amount:0,percent:m.prefs.percent,undated:m.prefs.undated,
      archive:{ledger:db.rows,events:db.log,foreignSubscriptions:m.subs.filter(x=>x.cents).map(x=>({name:x.name,cents:x.cents})),
        goal:m.goal,expectedPlan:m.plan}};
    const file=DriveApp.createFile('Masarefi-V5-cutover-'+day+'.json',JSON.stringify(data),'application/json');
    console.log('تم إنشاء ملف الترحيل الخاص في Drive: '+file.getName());
  });
}
