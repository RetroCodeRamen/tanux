"""A save works only with the ROM IDs it was made with (GBUFS header 07-08).

On both cartridge profiles, from the real joypad:
* fresh: a blank cartridge boots and gets this ROM's stamp; a factory program
  is removed and a user file written;
* matching: the save boots again, the same program is still missing and the
  file is still there;
* mismatched: a save with no stamp (every build before the stamp), with the
  stamp of the 69-program ROM, or with either byte wrong stops at the refusal
  screen. No byte of the save changes, and save_tool refuses it with a message;
* recovery: the same save with its own stamp boots with all its data.
"""
import json,subprocess,sys
from pathlib import Path
from tempfile import TemporaryDirectory
from pyboy import PyBoy
from kernel.rompack import EXTRAS,layout_stamp
from kernel.state import INIT_READY
from tools.capture_screenshots import shell_has,tiles,type_command,wait
from tools.save_tool import ROMRECS,STAMP,inspect
from tools.version import VERSION

ROOT=Path(__file__).resolve().parents[1]
packed=[f['name'] for f in json.loads((ROOT/'dist/ROM-MANIFEST.json').read_text())['files']]
nodes=[(r[:12].rstrip(b'\0').decode(),r[62],r[63]) for r in ROMRECS]
def stamp(programs):return layout_stamp(nodes,programs).to_bytes(2,'little')
# The kernel's value and the one save_tool reads from the ROM image agree.
assert stamp(packed)==STAMP!=bytes(2)
# Any change of ID changes it: a program added, or two swapped.
full=stamp(sorted(EXTRAS)+packed)
assert STAMP not in (full,stamp(packed[1:]),stamp([packed[1],packed[0]]+packed[2:]))
REFUSED=[b'Save/RAM mismatch.',b'Use a fresh save.',b'Old data unchanged.']

for suffix in ('','-32k'):
    with TemporaryDirectory() as td:
        f=Path(td)/'stamp.gbc'
        f.write_bytes((ROOT/'dist'/('gbunix-'+VERSION+suffix+'.gbc')).read_bytes())
        ram=Path(str(f)+'.ram')
        def cart():
            g=PyBoy(str(f),window='null',cgb=True,sound_emulated=False)
            g.set_emulation_speed(0);return g
        def session(*steps):
            g=cart()
            try:
                wait(g,lambda:shell_has(g,'G-Shell ready.') and g.memory[INIT_READY],'G-Shell')
                for cmd,expected in steps:
                    g.tick(30,False);type_command(g,cmd)
                    wait(g,lambda:shell_has(g,expected),cmd)
                g.tick(30,False)
            finally:g.stop(save=True)
            return ram.read_bytes()
        kept=(('hello','Command not found'),('cat n','kept'))
        s=session(('hello','Hello from GBX!'),('rm /usr/bin/hello',''),('echo kept >n',''),*kept)
        assert s[:4]==b'GBU\x0a' and s[7:9]==STAMP and not inspect(s)[2]
        print('PASS: fresh save is stamped',suffix or '128K',STAMP.hex(),flush=True)
        good=session(*kept)
        assert good[7:9]==STAMP and not inspect(good)[2]
        print('PASS: matching save boots with its data',suffix or '128K',flush=True)
        for wrong in (bytes(2),full,bytes((STAMP[0]^1,STAMP[1])),bytes((STAMP[0],STAMP[1]^1))):
            bad=good[:7]+wrong+good[9:]
            ram.write_bytes(bad);g=cart()
            try:
                wait(g,lambda:REFUSED[0] in tiles(g),'refusal',splash=False)
                g.tick(300,False);t=tiles(g)
                # The kernel copies each string with its NUL, a blank cell.
                assert [t[20*y:20*y+20].rstrip(b' \0') for y in (2,3,4)]==REFUSED,t
                assert not g.memory[INIT_READY]
            finally:g.stop(save=True)
            assert ram.read_bytes()==bad,('refused save changed',wrong)
            r=subprocess.run([sys.executable,'-m','tools.save_tool','check',str(ram)],cwd=ROOT,capture_output=True,text=True)
            assert r.returncode==1 and 'other program IDs; use a fresh save' in r.stdout,(r.stdout,r.stderr)
        print('PASS: 4 mismatched saves refused, unchanged',suffix or '128K',flush=True)
        ram.write_bytes(good);session(*kept)
        print('PASS: the original save still boots with its data',suffix or '128K',flush=True)
