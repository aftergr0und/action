extends SceneTree
# Frame-by-frame strips of every weapon move and every boss attack string.

const Loadout = preload("res://loadout.gd")
const Pilot = preload("res://pilot.gd")
var path = ProjectSettings.globalize_path("res://../docs/reports/media/V3/")

func _init():
	call_deferred("capture")

func grab(rect):
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img.get_region(rect)

func stage(slot,boss):
	Loadout.slot = slot
	Loadout.boss = boss
	Loadout.level = 1
	var a = load("res://arena.tscn").instantiate()
	a.f = a.Fight.new(Loadout.equipped(),Loadout.enemy())
	root.add_child(a)
	a.set_physics_process(false)
	a.f.boss.intro = 0
	return a

func weapons():
	const SIZE = Vector2i(170,120)
	for slot in 4:
		var ids = Loadout.TYPES[slot].new().config.moves.keys()
		var sheet = Image.create(SIZE.x*8,SIZE.y*ids.size(),false,Image.FORMAT_RGB8)
		for row in ids.size():
			var a = stage(slot,0)
			var f = a.f
			var w = f.weapon
			f.boss.gap = 9999
			f.p.x = 190
			f.b.x = 250
			for i in 4:
				a.advance_frame()
			if slot==0 and ids[row]=="flash":
				w.energy = 3
			if ids[row].begins_with("a") and slot==2 or ids[row] in ["sky","drop"]:
				f.p.y = 196
				f.grounded = false
				f.vy = -120
			if slot==1:
				w.level = {"smash1":1,"smash2":2,"smash3":3,"collapse":3}.get(ids[row],0)
			if slot==3:
				w.aim = Vector2(250,231)
			w.start(f,ids[row])
			var wind = int(w.stats.wind)
			var active = int(w.stats.active)
			var when = [wind/2,wind+1,wind+1+maxi(1,active/3),wind+1+maxi(2,active*2/3),wind+active+1,wind+active+4,wind+active+8,wind+active+14]
			var tick = 0
			var col = 0
			for n in 200:
				if col==8:
					break
				if a.freeze:
					a.advance_frame()
					a.queue_redraw()
					continue
				if tick>=when[col]:
					a.queue_redraw()
					sheet.blit_rect(await grab(Rect2i(Vector2i(130,125),SIZE)),Rect2i(Vector2i.ZERO,SIZE),Vector2i(SIZE.x*col,SIZE.y*row))
					col += 1
				a.advance_frame()
				tick += 1
			a.free()
		sheet.save_png(path+"weapon_%s.png" % ["katana","hammer","dual","bow"][slot])

func bosses(only):
	for boss in 3:
		if only>=0 and boss!=only:
			continue
		var items = Loadout.BOSSES[boss].new("normal").cfg.patterns
		for n in items.size():
			seed(80+n)
			var a = stage(n%4,boss)
			var g = a.f.boss
			g.phase = 2
			g.phases = []
			g.pattern = items[n].duplicate()
			a.f.p.x = 170
			a.f.b.x = 250 if boss!=2 else 290
			var pilot = Pilot.new(n,0.0)
			# Ten moments spread over warning, blow and follow-through of each beat.
			var sheet = Image.create(480*4,234*3,false,Image.FORMAT_RGB8)
			var col = 0
			var since = 0
			var before = ""
			for i in 700:
				if col==12 or (g.pattern.is_empty() and g.gap and g.gap<20):
					break
				var held = pilot.drive(a,n%4)
				for key in ["light","heavy","skill"]:
					a.pending.erase(key)
				held.erase("repeat_light")
				held.erase("held")
				a.advance_frame(held)
				a.queue_redraw()
				var now = "%s%d%s" % [g.id,g.index,"w" if g.warn else "a"]
				since = 0 if now!=before else since+1
				before = now
				var late = since==(g.duration*2/3) if g.warn else (since in [1,4,24,60])
				if late or (g.id=="" and f_since(a)==6):
					sheet.blit_rect(await grab(Rect2i(0,36,480,234)),Rect2i(0,0,480,234),Vector2i(480*(col%4),234*(col/4)))
					col += 1
			sheet.save_png(path+"%d_%02d.png" % [boss,n])
			a.free()

func f_since(a):
	return a.f.time-a.f.boss.finish

func capture():
	DirAccess.make_dir_recursive_absolute(path)
	var only = int(OS.get_environment("BOSS")) if OS.has_environment("BOSS") else -2
	if only==-2:
		await weapons()
	else:
		await bosses(only)
	quit()
