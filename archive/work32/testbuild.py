from pathlib import Path
t=Path('../Masarefi-Fast-test.cjs').read_text().replace('Masarefi-Fast.txt','Masarefi-3.2.txt').replace('نسخة قبل تحديث V3','نسخة قبل تحديث V3.2')
t=t.replace("assert.equal(ctx.safe_(db(),state,'2027-01-01').daily,53333);","assert.match(msg('شكد تكفيني'),/معدل اليوم/);")
t=t.replace("assert.equal(ctx.safe_(db(),state,'2027-01-01').reserved,0);","assert.equal(ctx.bills_(db(),'2027-01-01')[0].paid,true);")
t=t[:t.index("const demo=")]+t[t.index("assert.ok(!ctx.render_"):]
Path('../Masarefi-3.2-test.cjs').write_text(t+Path('worktest.cjs').read_text())
