"""Derive a disposable native fixture from the hash-pinned stock preview."""
import hashlib
from pathlib import Path
import sys

source, destination = map(Path, sys.argv[1:])
raw = source.read_bytes()
assert hashlib.sha256(raw).hexdigest() == '263f0fe463ea15326bfdb0197e8450c3ed1c7bd2f3ff2826308aa7eee12e6218'
s = raw.decode()

def change(old, new):
    global s
    assert s.count(old) == 1, 'Stock chest script differs'
    s = s.replace(old, new, 1)

change('var failed := false', 'var failed := false\n' + Path(__file__).with_name('frame.gd.inc').read_text())
lo, hi = s.index('func shot('), s.index('func step(')
s = s[:lo] + '''func shot(name_: String) -> void:
	if name_=="06-core":
		await native_frame(name_)

''' + s[hi:]
change('\t\tw.update_yard(y,1./60.,-1,Vector2.ZERO)', '\t\tw.update_yard(y,1./60.,-1,Vector2.ZERO)\n\t\tsim_tick+=1')
lo, hi = s.index('\tout = args[0]'), s.index('\tgame = load')
s = s[:lo] + '''	if args.size()!=3 or not args[0].is_absolute_path() or not DirAccess.dir_exists_absolute(args[0]) or args[1] not in ["compact","wide"] or args[2] not in ["A","B"] or DisplayServer.get_name().to_lower()!="x11":
		quit(1)
		return
	out=args[0]
	layout=args[1]
	arm=args[2]
	root.size=Vector2i(1056,594) if layout=="wide" else Vector2i(320,568)
	seed(68131)
''' + s[hi:]
change('\tif y.recover()!=cache:', '\tactive_cache=cache\n\tmask_before=y.salvage\n\tcash_before=y.cash\n\tgrant_tick=sim_tick\n\tif y.recover()!=cache:')
last='\tawait stamp("06-core",.27)\n'
assert s.count(last) == 1
s = s.split(last, 1)[0] + last + '''	if layout=="wide" and not failed:
		await north_road()
	if failed or records.size()!=(2 if layout=="wide" else 1):
		quit(1)
		return
	var f := FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE)
	if f==null:
		quit(1)
		return
	f.store_string(JSON.stringify({"arm":arm,"layout":layout,"mode":"native-post-draw","fixture":"iron-ridge-stock-06-core","frames":records}))
	f.close()
	print("IRON_QA_OK ",arm," ",layout)
	quit(0)
'''
with destination.open('x') as out:
    out.write(s)
