from pathlib import Path
t=Path('Masarefi-V3-test.cjs').read_text().replace('Masarefi-V3.txt','Masarefi-Fast.txt')
t=t.replace('const sheets={};','let rangeReads=0,opens=0,failProbe=false;\nconst sheets={};').replace('getValues:()=>Array.from','getValues:()=>(rangeReads++,Array.from').replace("??'')),","??''))),").replace("openById:id=>{assert","openById:id=>{opens++;assert")
t=t.replace("vm.createContext(ctx);","""ctx.UrlFetchApp={fetch:(url,params)=>{
 const key=new URL(url).searchParams.get('check');
 assert.equal(params.method,'post');
 return {getResponseCode:()=>failProbe?302:200,getContentText:()=>{const r=ctx.doPost({parameter:{check:key}});return r.text||r}};
}};
vm.createContext(ctx);""")
t=t.replace("ctx.enableFast();assert.ok(hook", """failProbe=true;
assert.throws(()=>ctx.enableFast(),/النشر/);
assert.equal(hook,'');assert.equal(state.mode,'poll');
failProbe=false;
ctx.enableFast();assert.ok(hook""")
Path('Masarefi-Fast-test.cjs').write_text(t+Path('fast/add.cjs').read_text())
