extends SceneTree
# Real fight footage as contact sheets: a person-like pilot plays, and frames around chosen moments are kept in a row.
# WANT=<event> picks the moment (perfect, evade, hurt, stun, strike, kill, roar, landing, jump); BOSS, SLOT, LEVEL, SKIP, EVERY, COUNT, OUT.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const Pilot = preload("res://pilot.gd")

func _init():
	call_deferred("roll")

func env(key,fallback):
	var v = OS.get_environment(key)
	return v if v else str(fallback)

func roll():
	L.boss = int(env("BOSS",0))
	L.slot = int(env("SLOT",0))
	L.level = int(env("LEVEL",1))
	seed(int(env("SEED",5)))
	var want = env("WANT","strike")
	var skip = int(env("SKIP",0))
	var every = int(env("EVERY",2))
	var count = int(env("COUNT",12))
	var a = load("res://arena.tscn").instantiate()
	a.f = a.Fight.new(L.equipped(),L.enemy())
	a.f.outfit(P.recommended(P.G.levels[L.level],P.G.weapons.keys()[L.slot]))
	L.trained().apply(a.f)
	root.add_child(a)
	a.set_physics_process(false)
	var pilot = Pilot.new(1,0.02)
	var frames = []
	var on = false
	if want!="open": a.f.boss.intro = 1
	if want=="kill": a.f.boss.hp = a.f.boss.cfg.hp*0.02
	# Nothing is drawn until the moment comes, so long fights pass quickly.
	a.visible = false
	for i in 9000:
		if not a.result: a.f.hp = 0.0 if want=="loss" and i>150 else maxf(a.f.hp,60)
		var was = a.f.vy
		if a.result: a._physics_process(0)
		else: a.advance_frame(pilot.drive(a,L.slot))
		if not on and (i>30 or want=="open"):
			var hit = want in a.f.events
			match want:
				"kill": hit = a.result!=""
				"landing": hit = a.f.time==a.f.landing
				"jump": hit = a.f.vy<-200 and was>=0
				"any": hit = i>200
				"open": hit = true
				"loss": hit = a.result!=""
			if want=="strike" and a.struck!=env("MOVE",a.struck): hit = false
			if hit:
				if skip<=0:
					on = true
					a.visible = true
					print(want," at ",i," move ",a.f.weapon.move," freeze ",a.freeze," slow ",a.slow)
				skip -= 1
		if on:
			a.queue_redraw()
			if frames.size()<count*every and frames.size()%every==0:
				await RenderingServer.frame_post_draw
				var img = root.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				if img.get_width()!=480: img.resize(480,270,Image.INTERPOLATE_NEAREST)
				frames.append(img)
			else: frames.append(null)
			if frames.size()>=count*every: break
	var kept = frames.filter(func(x): return x!=null)
	var cols = int(env("COLS",3))
	var sheet = Image.create(480*cols,270*ceili(kept.size()/float(cols)),false,Image.FORMAT_RGB8)
	for i in kept.size(): sheet.blit_rect(kept[i],Rect2i(0,0,480,270),Vector2i(480*(i%cols),270*(i/cols)))
	if kept: sheet.save_png(env("OUT","/tmp/film.png"))
	quit()
