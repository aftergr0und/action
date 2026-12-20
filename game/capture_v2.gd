extends SceneTree
# Frame strips for the V2 report: three columns, left to right.

const Loadout = preload("res://loadout.gd")

func _init():
	call_deferred("capture")

func capture():
	var path = ProjectSettings.globalize_path("res://../docs/reports/media/V2/")
	DirAccess.make_dir_recursive_absolute(path)
	var cases = {
		"light3":[0,[6,7,9,27,29,52,54,57,60]],
		"heavy":[1,[100,103,106,109,114,120]],
		"flash":[0,[2,5,9,14,18,24]],
		"parry":[0,[41,43,46,50,56,62]],
		"combo25":[2,[2,5,9,14,20,30]],
		"hurt_big":[0,[62,64,66,69,73,80]],
		"stagger":[1,[8,14,20,26,36,50]],
		"run_left":[0,[4,8,12,16,20,24]],
		"pause":[2,[2]], "select":[0,[2]]
	}
	for kind in cases:
		Loadout.slot = cases[kind][0]
		var frames = cases[kind][1]
		var a = load("res://arena.tscn").instantiate()
		a.f = a.Fight.new(Loadout.equipped())
		root.add_child(a)
		a.set_physics_process(false)
		if kind!="select":
			a.selecting = false
			a.f.boss.intro = 0
		var f = a.f
		var g = f.boss
		g.gap = 999
		f.p.x = 190
		f.b.x = 232
		if kind=="flash":
			f.weapon.energy = 3
			f.weapon.decay_at = 999
			a.pending.skill = true
		if kind in ["parry","hurt_big"]:
			g.gap = 0
			g.pattern = g.cfg.patterns[0 if kind=="parry" else 3]
		if kind=="combo25":
			f.combo = 23
			f.combo_until = 999
		if kind=="stagger":
			g.meter = g.limit-2
			f.weapon.chain = 1
			f.weapon.chain_until = 99
			a.pending.light = true
		if kind=="pause":
			a.paused = true
		if kind=="heavy":
			a.pending.heavy = true
		var columns = mini(3,frames.size())
		var sheet = Image.create(480*columns,270*ceili(frames.size()/3.0),false,Image.FORMAT_RGB8)
		for i in range(1,frames.back()+1):
			if kind in ["light3","combo25"] and not f.weapon.move and not a.freeze:
				a.pending.light = true
			if kind=="parry" and g.warn==6:
				a.pending.parry = true
			if kind=="run_left":
				a.pending.left = true
			if kind!="pause" and kind!="select":
				a.advance_frame({"held":true} if kind=="heavy" and i<93 else {})
			a.queue_redraw()
			if i in frames:
				await RenderingServer.frame_post_draw
				var img = root.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				var n = frames.find(i)
				sheet.blit_rect(img,Rect2i(0,0,480,270),Vector2i(480*(n%3),270*(n/3)))
		sheet.save_png(path+kind+".png")
		a.free()
	quit()
