extends SceneTree

func _init():
	call_deferred("capture")

func capture():
	var path = ProjectSettings.globalize_path("res://../docs/reports/media/V1/")
	DirAccess.make_dir_recursive_absolute(path)
	var cases = {
		"combo":[3,6,11,19,22,27,37,41,46],
		"draw":[24,34,38,43],"flash1":[2,4,11],"flash2":[2,4,13],"flash3":[2,4,9,16],
		"parry":[33,41,49],"dodge":[43,51,59],"hurt":[36,39,45],"break":[35,42,55],
		"cut":[20,37,40,62,77,80,100,117,120],"rush":[22,46,51],"slam":[27,55,59],
		"upper":[35,41,47],"counter":[31,39,50],"guard":[35,39,45],
		"duel":[30,61,69],"fan":[26,41,55],"fury":[15,25,42,52,68,81],
		"roll":[2,9,16],"tap":[6,12,20],
		"idle":[1,15,25],"drink":[1,15,26,41,58],"miss":[10,16,24,32],
		"jump":[2,15,18,21,24,27,30,47,60],"run":[1,5,9,13,17,21,25,29],"phase":[1,30,59],"defeat":[40,72,99],"victory":[6,37,67]
	}
	for kind in cases:
		var a = load("res://arena.tscn").instantiate()
		root.add_child(a)
		a.set_physics_process(false)
		var f = a.f
		var g = f.boss
		g.intro = 0
		f.p.x = 182
		f.b.x = 240
		g.gap = 999
		if kind in ["cut","rush","slam","parry","dodge","hurt","break","guard","counter","defeat"]:
			g.gap = 0
			g.pattern = g.cfg.patterns[1 if kind in ["rush","dodge"] else (2 if kind=="slam" else 0)]
		if kind in ["combo","upper","run","jump","idle","drink","miss","tap","roll"]:
			f.b.x = 310 if kind=="roll" else 278
		if kind in ["duel","fan","fury"]:
			g.phase = 2
			g.gap = 0
			g.pattern = g.cfg.patterns[3+["duel","fan","fury"].find(kind)]
		if kind=="draw":
			f.b.x = 283
		if kind=="roll":
			a.pending.dodge = true
		if kind=="tap":
			a.pending.heavy = true
		if kind=="drink":
			f.hp = 60
			a.pending.potion = true
		if kind=="miss":
			a.pending.parry = true
		if kind=="break":
			g.meter = g.limit-f.cfg.perfect_break
		if kind=="defeat":
			f.hp = 1
		if kind=="victory":
			g.phase = 2
			g.hp = 1
			a.pending.light = true
		if kind=="phase":
			g.hp *= g.cfg.phase
		if kind.begins_with("flash"):
			f.weapon.energy = int(kind.right(1))
			f.weapon.decay_at = 999
			a.pending.skill = true
		var frames = cases[kind]
		var sheet = Image.create(480,270*frames.size(),false,Image.FORMAT_RGB8)
		for i in range(1,frames.back()+1):
			if kind in ["combo","upper"] and i in [1,17,33]:
				a.pending["heavy" if kind=="upper" and i==33 else "light"] = true
			if kind=="draw" and i==1:
				a.pending.heavy = true
			if kind=="guard" and g.warn==11:
				a.pending.parry = true
			if kind in ["parry","break","counter","dodge"] and g.warn==6:
				a.pending["dodge" if kind=="dodge" else "parry"] = true
			if kind=="jump" and i in [1,15]:
				a.pending.jump = true
			if kind=="run":
				a.pending.left = true
			if a.result:
				a._physics_process(0)
			else:
				a.advance_frame({"held":true} if (kind=="draw" and i<=30) or kind=="counter" else {})
			if i in frames:
				await RenderingServer.frame_post_draw
				var img = root.get_texture().get_image()
				assert(img.get_size()==Vector2i(480,270))
				img.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(img,Rect2i(0,0,480,270),Vector2i(0,270*frames.find(i)))
		var err = sheet.save_png(path+kind+".png")
		assert(err==OK)
		print(kind," ",frames," ",err)
		a.free()
	quit()