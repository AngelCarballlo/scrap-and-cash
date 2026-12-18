"""Instrument the hash-pinned stock preview, preserving scene and timing."""
from pathlib import Path
import hashlib
import sys

source,destination=map(Path,sys.argv[1:])
raw=source.read_bytes()
expected='263f0fe463ea15326bfdb0197e8450c3ed1c7bd2f3ff2826308aa7eee12e6218'
if hashlib.sha256(raw).hexdigest()!=expected:
    raise SystemExit('Stock chest preview bytes differ from exact Test #103')
s=raw.decode()
def change(old,new):
    global s
    if s.count(old)!=1:
        raise SystemExit('Stock preview provision mismatch')
    s=s.replace(old,new,1)
change('var failed := false','''var failed := false
var sim_tick := 0
var grant_tick := 0
var active_cache := -1
var mask_before := -1
var cash_before := -1
var records := {}
var arm := ""
var layout := ""

func number_list(v: Vector3) -> Array:
	return [snappedf(v.x,.0001),snappedf(v.y,.0001),snappedf(v.z,.0001)]

func png_or_state(name_: String) -> void:
	var chest: Node3D = w.crates[active_cache]
	var prize: Node3D = w.crate_contents[active_cache]
	var cam: Camera3D = w.cam
	var pose := number_list(cam.global_position)+number_list(cam.global_transform.basis.x)+number_list(cam.global_transform.basis.y)+number_list(cam.global_transform.basis.z)
	var img_hash := ""
	var pixels := root.size
	var active_icon := game.status_panel.get_node_or_null("InstalledPart") as TextureRect
	var active_name := game.status_panel.get_node_or_null("InstalledName") as Label
	var used_badge: bool = active_name!=null and game.reward_badge.is_visible_in_tree()
	var serialized: Dictionary = y.snapshot()
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		if frame==null or frame.get_size()!=pixels or frame.save_png(out.path_join(name_+".png"))!=OK:
			failed=true
			return
		img_hash=FileAccess.get_sha256(out.path_join(name_+".png"))
	records[name_] = {
		"cache":active_cache, "size":[pixels.x,pixels.y], "sim_tick":sim_tick, "phase_ticks":sim_tick-grant_tick,
		"mask_before":mask_before, "mask":y.salvage, "saved_mask":serialized.get("salvage",-1),
		"cash_before":cash_before, "cash":y.cash, "camera":pose, "fov":cam.fov,
		"robot":[snappedf(y.position.x,.0001),snappedf(y.position.y,.0001)],
		"chest":number_list(chest.global_position), "prize":number_list(prize.global_position),
		"shown":game.status_panel.is_visible_in_tree(), "chest_visible":chest.visible, "prize_visible":prize.visible,
		"effect":game.status_label.text, "title":active_name.text if active_name!=null else "",
		"icon":active_icon!=null and active_icon.is_visible_in_tree(), "badge":game.reward_badge.text if used_badge else "",
		"sha256":img_hash,
	}
''')
change('''	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame==null or frame.save_jpg(out.path_join(name_+".jpg"),.92)!=OK:
		failed = true''','''	# Keep stock timeline; capture only the two requested instants.
	if name_ in ["06-core","08-field-core"]:
		await png_or_state(name_)''')
change('		w.update_yard(y,1./60.,-1,Vector2.ZERO)','		w.update_yard(y,1./60.,-1,Vector2.ZERO)\n		sim_tick+=1')
change('''	var portrait := args[1]!="wide"
	root.size = Vector2i(1056,594) if not portrait else (Vector2i(320,568) if args[1]=="small" else Vector2i(390,844))''','''	if args.size()!=3 or args[1] not in ["compact","low-wide"] or args[2] not in ["A","B"]:
		quit(1)
		return
	layout=args[1]
	arm=args[2]
	root.size=Vector2i(320,568) if layout=="compact" else Vector2i(568,320)
	seed(68131)''')
for expr in ('cache','4'):
    change('	if y.recover()!='+expr+':','	active_cache='+expr+'\n	mask_before=y.salvage\n	cash_before=y.cash\n	grant_tick=sim_tick\n	if y.recover()!='+expr+':')
change('	quit(int(failed))','''	if failed or records.size()!=2:
		quit(1)
		return
	var f := FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE)
	if f==null:
		quit(1)
		return
	var mode_ := "state-only" if DisplayServer.get_name()=="headless" else "native-post-draw"
	f.store_string(JSON.stringify({"arm":arm,"layout":layout,"mode":mode_,"fixture":"stock-post-ore-minigame","frames":records}))
	f.close()
	print("CHEST_QA_OK ",arm," ",layout," ",mode_)
	quit(0)''')
destination.write_text(s)
