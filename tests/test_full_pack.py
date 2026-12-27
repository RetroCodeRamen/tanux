"""The kernel with every file ID in use: a test-only ROM that packs 69 programs.

The shipped ROM may leave IDs free, so its overlay flags need not reach the
spill bytes BDD6 onward, and it does not hold the SDK examples (C-057). This
test builds a copy of the tree whose ROM is always exactly full, however many
programs the shipped ROM has: its programs, then as many EXTRAS as fit, then
copies of `true` under test-only names for IDs that are still free. First one
program too many must stop the build. Then these modules run there, unchanged:

* test_durability: boot probe writes with a live flag in spill byte BDDB;
* test_overlay_lifecycle: the last program's flag in BDDB, and every power cut
  while a program whose flag is the first spill byte is removed;
* test_romfs: every file read from ROM and loaded by the native loader;
* test_compact: the historical order of the programs.

The copy is temporary; dist/ and apps/ of this tree are only read. The
modules are independent, so they run side by side, one thread each.
"""
import json,os,re,shutil,subprocess,sys
from pathlib import Path
from tempfile import TemporaryDirectory
from kernel.rompack import EXTRAS,FACTORY_MAX
from tools.memory_inventory import check_names,gbx_names
from tools.save_tool import N,ROMRECS,flag_offset
from tools.version import VERSION

ROOT=Path(__file__).resolve().parents[1]
MODULES=('test_durability','test_overlay_lifecycle','test_romfs','test_compact')

def fixture(shipped,extras,limit):
    """(examples to pack, test-only names) that fill the ROM exactly."""
    room=limit-len(shipped)
    assert room>=0,'the shipped ROM is over the limit'
    chosen=sorted(extras)[:room]
    return chosen,['zpad%02d'%i for i in range(room-len(chosen))]

# The fixture is full for every possible size of the shipped ROM.
for size in range(FACTORY_MAX+1):
    chosen,pads=fixture(range(size),EXTRAS,FACTORY_MAX)
    assert size+len(chosen)+len(pads)==FACTORY_MAX and (not pads or set(chosen)==EXTRAS)
# Full means spilled: the last flag is the sixth spill byte.
assert flag_offset(N+len(ROMRECS)+FACTORY_MAX-1)==0x1ddb

with TemporaryDirectory() as td:
    tree=Path(td)/'tree';tree.mkdir()
    for name in ('kernel','c_sdk','tools','tests','apps'):
        shutil.copytree(ROOT/name,tree/name,ignore=shutil.ignore_patterns('__pycache__'))
    shutil.copyfile(ROOT/'VERSION',tree/'VERSION')
    (tree/'dist').mkdir()
    for old in ('0.6.5.8.2.6','0.6.5.9'):       # references of test_compact
        shutil.copyfile(ROOT/f'dist/gbunix-{old}.gbc',tree/f'dist/gbunix-{old}.gbc')
    shipped=set(gbx_names(ROOT/'apps'))-EXTRAS
    chosen,pads=fixture(shipped,EXTRAS,FACTORY_MAX)
    pack=tree/'kernel/rompack.py'
    left=sorted(EXTRAS-set(chosen))
    text,n=re.subn(r'^EXTRAS=frozenset\(.*\)$',f'EXTRAS=frozenset({left!r})',pack.read_text(),flags=re.M)
    assert n==1,'EXTRAS line not found in kernel/rompack.py'
    pack.write_text(text)
    for name in pads:shutil.copyfile(ROOT/'apps/true',tree/'apps'/name)
    env=dict(os.environ,PYTHONPATH=str(tree),OPENBLAS_NUM_THREADS='1',OMP_NUM_THREADS='1')

    def start(label,args):
        log=open(Path(td)/(label+'.log'),'w+')
        return label,log,subprocess.Popen([sys.executable,*args],cwd=tree,env=env,stdout=log,stderr=subprocess.STDOUT)

    def finish(job):
        label,log,process=job
        code=process.wait();log.seek(0);output=log.read();log.close()
        print(f'--- {label}: exit {code}\n{output}',flush=True)
        return code,output

    # One program too many: no ROM, and a message that states the limit.
    over=tree/'apps/zover';shutil.copyfile(ROOT/'apps/true',over)
    code,output=finish(start('overflow (must fail)',['-m','kernel.build']))
    assert code and f'{FACTORY_MAX+1} factory programs, at most {FACTORY_MAX} have an ID' in output
    assert not (tree/f'dist/gbunix-{VERSION}.gbc').exists()
    over.unlink()

    assert finish(start('build',['-m','kernel.build']))[0]==0
    files=[f['name'] for f in json.loads((tree/'dist/ROM-MANIFEST.json').read_text())['files']]
    check_names(shipped|set(chosen)|set(pads),manifest=files)
    assert len(files)==FACTORY_MAX
    # Still the shipped ROM size.
    assert (tree/f'dist/gbunix-{VERSION}.gbc').stat().st_size==(ROOT/f'dist/gbunix-{VERSION}.gbc').stat().st_size
    codes=[finish(job)[0] for job in [start(m,['-m','tests.'+m]) for m in MODULES]]
    assert not any(codes),dict(zip(MODULES,codes))
print(f'PASS: all {FACTORY_MAX} file IDs in use ({len(shipped)} shipped, {len(chosen)} examples, {len(pads)} test-only), one more refused:',', '.join(MODULES))
