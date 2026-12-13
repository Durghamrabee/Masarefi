from pathlib import Path
s=Path('../Masarefi-test.cjs').read_text().replace('Masarefi-V2.txt','Masarefi-V3.txt').replace('setupV2','setupV3').replace('تحديث V2','تحديث V3').replace('getMaxRows(){','getMaxColumns(){return 26}\n  getMaxRows(){').replace("ledger.data[0].length,8","ledger.data[0].length,13").replace('d[i+a-1]=r.slice()','d[i+a-1]=r.slice()').replace('const ctx={','''const user=()=>({getEmail:()=>'owner@example.test'});
const ctx={
  Session:{getEffectiveUser:user,getActiveUser:user},''').replace("const book={","const book={copy:n=>({getUrl:()=>'https://example.test/copy'}),").replace('vm.runInContext','vm.runInContext').replace('console.log(\'All integration simulations passed.\');','')
Path('../Masarefi-V3-test.cjs').write_text(s+Path("extra.cjs").read_text())
