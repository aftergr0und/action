extends "res://capture_bow.gd"
# New boss attacks: the wind-up, the turn or the held breath, and the blow. One sheet a boss.

func film_(a,name_,k):
	var f = a.f
	var g = f.boss
	g.reset_attack(f)
	g.shots.clear()
	g.zones.clear()
	g.stun = 0
	g.gap = 0
	g.phase = 2
	g.phases = []
	g.mod.trick = 1.0
	g.index = 0
	f.p.x = 200.0
	f.b.x = 290.0
	var item = g.cfg.patterns.filter(func(x): return x.name==name_)[0]
	g.pattern = item if k==0 else item.merged({"beats":item.variants[k-1],"twists":item.twists_of[k-1]},true)
	var before = [0,0]
	var shots_ = 0
	for i in 900:
		f.hp = 100.0
		f.immune_until = f.time+9
		a.advance_frame({})
		a.queue_redraw()
		await process_frame
		var trick = g.into!="" and g.warn==int(g.duration*0.5)+2 or "turn" in f.events or g.hold and g.held==8
		if shots_<5 and (trick or g.warn==5 and before[1]==6): 
			shots_ += 1
			await wide()
		before = [g.serial,g.warn]
		if g.pattern.is_empty(): break
	while frames.size()%3: frames.append(Image.create(frames[0].get_width(),frames[0].get_height(),false,frames[0].get_format()))

func wide():
	current_scene.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	frames.append(root.get_texture().get_image())

func sheet_(id):
	var size = frames[0].get_size()
	var sheet = Image.create(size.x*3,size.y*(frames.size()/3),false,frames[0].get_format())
	for i in frames.size(): sheet.blit_rect(frames[i],Rect2i(Vector2i.ZERO,size),Vector2i(size.x*(i%3),size.y*(i/3)))
	sheet.save_png(path+id+".png")
	frames.clear()

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/Q2/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	for boss in L.BOSSES.size():
		L.boss = boss
		L.level = 1
		L.go = true
		P.equip("katana")
		await go("arena")
		var a = current_scene
		a.f.boss.intro = 0
		var names = a.f.boss.cfg.patterns.filter(func(x): return x.twists or x.twists_of.any(func(y): return y)).map(func(x): return x.name)
		for name_ in names.slice(0,3): await film_(a,name_,0)
		sheet_("boss%d" % boss)
		# The new act opens.
		a.f.boss.reset_attack(a.f)
		a.f.boss.phase = 1
		a.f.boss.phases = [0.5]
		a.f.boss.hp = a.f.boss.cfg.hp*0.49
		a.f.boss.gap = 60
		a.f.boss.stun = 0
		for k in 3:
			await quiet(a,10+k*8)
			await wide()
		sheet_("act%d" % boss)
	quit()
