extends "res://capture_run.gd"

func capture():
	path += "R6/"
	DirAccess.make_dir_recursive_absolute(path)
	seed(612)
	P.data = P.fresh()
	P.path = ""
	L.go = true
	L.level = 1
	a = load("res://arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.transition = 0
	for i in 4:
		a.run = a.Run.new()
		a.run.cleared = a.run.route.slice(0,-1)
		a.panel = "map"
		await save("map%d" % i)
	var r = a.run
	r.level = 14
	r.points = 32
	for i in [0,0,1,4,4,5,7]: r.learn(i)
	a.panel = "tree"
	a.cursor = 4
	await save("tree")
	a.overlay.visible = false
	var contact = Image.create(640,1680,false,Image.FORMAT_RGB8)
	for i in 15:
		L.boss = i/5
		r.waves = [i%5]
		a.next_wave()
		var f = a.f
		var g = f.group[0]
		f.group = [g]
		f.boss = g
		a.transition = 0
		f.p.x = 30
		f.time = 20
		g.pos.x = 240
		g.choose(f)
		g.begin(f)
		g.pos.x = 240
		g.origin = 240
		g.target = 240
		var sheet = Image.create(640,224,false,Image.FORMAT_RGB8)
		for j in 5:
			g.warn = int(g.duration*0.18) if j==1 else 0
			g.active = int(j==2)
			if i==11: g.pos.y = f.cfg.floor-(g.M.flight if j<2 else 0)
			if j==3: g.hurt_at = f.time-1
			if j==4:
				g.hp = 0
				g.died = f.time-9
			for side in 2:
				g.face = 1 if not side else -1
				var img = await grab()
				var rect = Rect2i(176,roundi(g.pos.y)-96,128,112)
				sheet.blit_rect(img,rect,Vector2i(j*128,side*112))
				if not side: contact.blit_rect(img,rect,Vector2i(j*128,i*112))
		sheet.resize(2560,896,Image.INTERPOLATE_NEAREST)
		assert(sheet.save_png(path+"mob%02d.png"%i)==OK)
	contact.save_png(path+"roster.png")
	a.overlay.visible = true
	for stage in 3:
		L.boss = stage
		r.waves = [0]
		a.next_wave()
		while a.f.group.size()<3: a.next_wave()
		a.transition = 0
		a.f.p.x = 185
		for tick in 26: a.advance_frame({"light":true} if tick==18 else {})
		await save("wave%d"%stage)
	if "art" in OS.get_cmdline_user_args():
		quit()
		return
	L.boss = 0
	for i in 26:
		L.slot = i/4 if i<16 else 0
		r.slot = L.slot
		r.waves = [-1]
		r.active = i%4 if i<16 else -1
		r.ranks = [1,1,1,1,0,0,0,0]
		r.equipped = [null,null]
		r.elements.clear()
		if i>=16:
			var e = (i-16)/2
			r.offer = [e,3]
			r.accept(0)
			r.points = 10
			r.invest(e,1+i%2,0)
		a.next_wave()
		a.transition = 0
		a.shake = 0
		a.punch = 0
		a.invert = 0
		var f = a.f
		f.boss.intro = 0
		f.boss.gap = 200
		f.p.x = 172
		f.b.x = 268 if i!=8 else 219
		f.aim = f.b
		f.weapon.energy = int(f.weapon.config.capacity)
		if i==2:
			f.grounded = false
			f.p.y -= 72
		await grab()
		var frames = [7,10,10,9,18,10,40,11,13,12,9,10,34,18,18,14]
		var peak = frames[i] if i<16 else 9
		for tick in peak:
			a.freeze = 0
			a.advance_frame(({"skill":true} if i<16 else {"element1":true}) if not tick else {})
		await save("skill%02d"%i)
	quit()
