"""C-057: the SDK examples in kernel.rompack.EXTRAS are built but not in the ROM.

* the ROM holds every program with a build recipe except the examples; the
  archive takes 69 programs, the number of file IDs, and refuses a 70th with
  a message that states the limit;
* every example still has a valid GBX in apps/, has no file in /usr/bin or
  /rom/usr/bin, and opens again once its GBX is installed;
* on the real joypad, both cartridge profiles: a removed name, its full path
  and a name that never existed all print `Command not found` (status 2);
  a script kept in an old save fails the same way for a removed and for an
  unknown command; `restore` refuses the path; an example installed in
  /usr/local/bin runs; `ls -l /usr/bin` lists exactly the ROM programs.
"""
import json
from pathlib import Path
from tempfile import TemporaryDirectory
from pyboy import PyBoy
from c_sdk import gbx,segmented
from kernel.rompack import EXTRAS,FACTORY_MAX,plan
from kernel.state import CURRENT_PID,INIT_READY,TERMINAL_PID
from tests.test import CPU,sym
from tests.test_slice import abi
from tools.capture_screenshots import shell_has,tiles,type_command,wait
from tools.memory_inventory import check_names,gbx_names,recipe_names
from tools.save_tool import FACTORY_END,N,ROMRECS,import_file,import_local_bin,inspect
from tools.version import VERSION

ROOT=Path(__file__).resolve().parents[1]
packed=[f['name'] for f in json.loads((ROOT/'dist/ROM-MANIFEST.json').read_text())['files']]
recipes=recipe_names()
assert EXTRAS and EXTRAS<=set(recipes),EXTRAS-set(recipes)
check_names(recipes,apps=gbx_names(ROOT/'apps'))
check_names(set(recipes)-EXTRAS,manifest=packed)
assert N+len(ROMRECS)+len(packed)==FACTORY_END
# 9 /rom aliases follow the programs; IDs stay below ROOT (255).
free=FACTORY_MAX-len(packed)
assert FACTORY_MAX==69 and 254-(FACTORY_END+9)==free>=0
with TemporaryDirectory() as td:
    for i in range(FACTORY_MAX+1):
        if i==FACTORY_MAX:assert len(plan(td)[2]['files'])==FACTORY_MAX
        (Path(td)/('p%02d'%i)).write_bytes((ROOT/'apps/true').read_bytes())
    try:plan(td)
    except AssertionError as e:assert '70 factory programs, at most 69' in str(e),e
    else:raise AssertionError('70 programs must be refused')

c=CPU().boot();save=c.sram
unknown=c.command('nosuchcmd')
for name in sorted(EXTRAS):
    data=(ROOT/'apps'/name).read_bytes()
    (segmented if data[:4]==segmented.MAGIC else gbx).parse(data)
    for folder in ('/usr/bin/','/rom/usr/bin/'):assert abi(c,0,path=folder+name)==(255,1),folder+name
    assert c.command(name)==unknown,(name,c.text())
    d=CPU(import_file(save,name,data,117)).boot()
    assert abi(d,0,path='/usr/bin/'+name)==(0,0),name
print(f'PASS: {len(packed)} programs in ROM, {free} IDs free, limit {FACTORY_MAX} enforced; {len(EXTRAS)} examples built, absent and installable',flush=True)

for suffix in ('','-32k'):
    with TemporaryDirectory() as td:
        f=Path(td)/'extras.gbc'
        f.write_bytes((ROOT/'dist'/('gbunix-'+VERSION+suffix+'.gbc')).read_bytes())
        ram=Path(str(f)+'.ram')
        def start():
            g=PyBoy(str(f),window='null',cgb=True,sound_emulated=False)
            g.set_emulation_speed(0)
            wait(g,lambda:shell_has(g,'G-Shell ready.') and g.memory[INIT_READY],'G-Shell')
            return g
        g=start();g.stop(save=True)
        s=import_file(ram.read_bytes(),'old.sh',b'sddata\n')
        s=import_file(s,'bad.sh',b'nosuch\n')
        ram.write_bytes(import_local_bin(s,'sdfmt',(ROOT/'apps/sdfmt').read_bytes()))
        g=start();state={'done':False}
        def poll(_):
            if g.memory[CURRENT_PID]==1:state['done']=True
        addr=sym['stdin_poll'];g.hook_register(addr//16384,addr,poll,None)
        try:
            def shown(cmd):
                """Run cmd; return the screen rows below its own line."""
                g.tick(20,False);type_command(g,cmd);state['done']=False
                wait(g,lambda:state['done'],'return '+cmd,frames=20000);g.tick(20,False)
                assert g.memory[CURRENT_PID]==g.memory[TERMINAL_PID]==1
                t=tiles(g);rows=[t[20*y:20*y+20].rstrip(b' ').decode('latin1') for y in range(2,9)]
                while rows and not rows[-1]:rows.pop()
                line='> '+cmd;last=line[(len(line)-1)//20*20:]     # its last screen row
                return rows[max(i for i,r in enumerate(rows) if r==last)+1:]
            for cmd in ('nosuch','sddata','/usr/bin/cbank','termdemo'):
                assert shown(cmd)==['Command not found'],(cmd,tiles(g))
                assert shown('status')==['2'],cmd
            old=shown('sh old.sh');code=shown('status')
            assert old==shown('sh bad.sh') and old and code==shown('status')!=['0'],(old,code,tiles(g))
            assert shown('restore /usr/bin/sddata')==['restore failed'],tiles(g)
            assert shown('sdfmt')==['C -32768 65535 BEEF','% !'],tiles(g)
            shown('ls -l /usr/bin >l')
        finally:g.stop(save=True)
        files,_,errors=inspect(ram.read_bytes());assert not errors,errors
        listing=next(bytes(b) for n,p,b in files.values() if n=='l' and p==4).decode().split()
        assert listing==packed,(listing,packed)
        print('PASS: removed commands are not found, old script fails normally, installed example runs',suffix or '128K',old,code,flush=True)
