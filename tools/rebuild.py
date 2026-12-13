"""Build preserved releases in a temporary copy and compare the exact bytes."""
from pathlib import Path
from tempfile import TemporaryDirectory
import shutil,subprocess,sys
source=Path(__file__).resolve().parents[1]/'archive'
with TemporaryDirectory() as tmp:
    out=Path(tmp)/'archive'
    shutil.copytree(source,out)
    for where,script,names in [
        ('v3','build.py',['Masarefi-V3.txt']),
        ('.','fast/build.py',['Masarefi-Fast.txt']),
        ('work32','build.py',['Masarefi-3.2.txt']),
        ('v4','build.py',['Masarefi-4.txt','Masarefi-4-demo.html']),
        ('v5','build.py',['Masarefi-5.txt','Masarefi-5-demo.html'])]:
        for name in names: (out/name).unlink()
        subprocess.run([sys.executable,script],cwd=out/where,check=True)
        for name in names:
            if (out/name).read_bytes()!=(source/name).read_bytes():
                raise RuntimeError('Rebuilt file differs: '+name)
            print('PASS byte-for-byte rebuild',name)
