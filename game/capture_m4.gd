extends SceneTree
# Screens of the growth loop for the M4 report.

const P = preload("res://profile.gd")
const L = preload("res://loadout.gd")
const S = preload("res://settings.gd")
var path := ""

func _init():
	call_deferred("capture")

func shot(name_):
	current_scene.queue_redraw()
	current_scene.overlay.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path+name_+".png")

func go(scene):
	change_scene_to_file("res://"+scene+".tscn")
	await scene_changed
	current_scene.set_physics_process(false)
	for i in 3:
		await process_frame

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/M4/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	await go("title")
	await shot("title")
	P.data = P.fresh()
	P.win("garon","easy",80.0,2,9,30)
	P.win("garon","normal",95.0,4,9,30)
	P.give({"steel":60,"garon1":60,"garon2":9,"iella1":5,"iella2":2})
	for id in ["garon_helm","garon_armor","iella_charm"]:
		P.craft(id)
	for i in 4:
		P.upgrade("garon_helm")
	P.equip("garon_helm")
	P.equip("garon_armor")
	P.carve("counter1")
	P.carve("life1")
	P.attach("garon_helm","counter1")
	await go("hub")
	for i in 40:
		current_scene.walk({"right":true} if i<12 else {})
	await shot("hub")
	current_scene.f.p.x = 92
	current_scene.f.face = -1
	for i in 30:
		current_scene.pending = {"light":true}
		current_scene.walk({})
	await shot("dummy")
	for id in ["hammer","dual","bow"]:
		P.equip(id)
		current_scene.refit()
		current_scene.f.p.x = 362
		current_scene.f.weapon.energy = 2 if id=="bow" else 60
		await shot("camp_"+id)
	P.equip("katana")
	current_scene.refit()
	for kind in ["door","forge","anvil","altar","rack","settings","pause"]:
		current_scene.menu = current_scene.Menus.new(current_scene,kind)
		var m = current_scene.menu
		if kind=="door":
			m.tab = 0
			m.row = 2
		if kind=="forge":
			m.tab = 1
			m.row = 5
		if kind=="rack":
			m.tab = 3
		await shot(kind)
		if kind=="anvil":
			m.tab = 1
			m.row = 1
			m.confirm()
			await shot("socket")
	for kind in [0,1,2,3]:
		L.boss = [0,1,2,2][kind]
		L.level = [1,0,2,1][kind]
		L.go = true
		await go("arena")
		var a = current_scene
		a.f.boss.intro = 0
		a.elapsed = 5200
		a.f.parries = 12
		a.f.best_combo = 34
		a.f.hits = [0,3,8,9][kind]
		if kind==3:
			a.f.hp = 0
			a.f.boss.hp *= 0.3
		else:
			a.f.boss.hp = 0
		a.advance_frame()
		for i in 120:
			a._physics_process(0)
			if i==34:
				await shot("loot_%d" % kind)
		await shot("result_%d" % kind)
	quit()
