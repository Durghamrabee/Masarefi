"""Run offline checks in an isolated copy, keeping historical artifacts intact."""
from pathlib import Path
import os, shutil, sys, tempfile, subprocess, zipfile
root=Path(__file__).resolve().parents[1]
env={k:v for k,v in os.environ.items() if k in ('PATH','LANG','LC_ALL','SYSTEMROOT','TZ')}
env.update(PYTHONDONTWRITEBYTECODE='1',PYTHONUTF8='1')
with tempfile.TemporaryDirectory() as tmp:
    env['HOME']=tmp
    work=Path(tmp)/'archive'
    shutil.copytree(root/'archive',work)
    def run(label,args,cwd=work,stdin=None):
        print('RUN ',label,flush=True)
        p=subprocess.run(args,cwd=cwd,env=env,input=stdin,capture_output=True,text=True)
        if p.returncode:
            print(p.stdout,p.stderr);p.check_returncode()
        print('PASS',label)
    print('Python',sys.version.split()[0],'· Node',subprocess.check_output(['node','-v'],text=True).strip())
    if '--ui' in sys.argv:
        for folder in ['work32','workbuttons','v4','v5']:
            source=work/folder/('check.py' if folder=='work32' else 'verify.py')
            data=source.read_text().replace("Path('/workspace/work32')","Path(__file__).resolve().parent")
            data=data.replace("'/usr/bin/chromium'",repr(os.environ.get('CHROMIUM','/usr/bin/chromium')))
            source.write_text(data)
            run(folder+' browser checks',[sys.executable,str(source)])
    else:
        if (root/'apps-script/Code.gs').read_bytes()!=(work/'Masarefi-5.txt').read_bytes():raise RuntimeError('Unexpected V5 snapshot difference')
        for f in sorted([*work.glob('*.zip'),work/'Floosi.pyz']):
            with zipfile.ZipFile(f) as z:
                if z.testzip():raise RuntimeError(f.name)
                if f.suffix=='.zip':
                    for member in z.namelist():
                        if z.read(member)!=(work/member).read_bytes():raise RuntimeError(member)
            print('PASS',f.name,'integrity')
        run('Floosi Python · 14 tests',[sys.executable,'-m','unittest','test_floosi'],work/'floosi')
        run('Floosi PYZ · same 14 tests',[sys.executable,'Floosi.pyz','test'])
        run('Floosi Google',['node','floosi/test_google.cjs'])
        run('Floosi Mobile',['node',str(root/'tools/test-mobile.cjs')])
        sources=['Floosi-Google','Floosi-Mobile','Masarefi-V2','Masarefi-V3','Masarefi-Fast','Masarefi-3.2','Masarefi-4','Masarefi-5']
        for name in sources:
            run(name+' syntax',['node','--check'],stdin=(work/(name+'.txt')).read_text())
        for name in sources[2:]:
            run(name+' simulation',['node',('Masarefi' if name=='Masarefi-V2' else name)+'-test.cjs'])
