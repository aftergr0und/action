extends SceneTree

const L = preload("res://loadout.gd")
const Arena = preload("res://arena.gd")
var path = ProjectSettings.globalize_path("res://../docs/reports/media/M2/")
var a
var frames = []

func _init():
	call_deferred("capture")

func setup(slot,distance=112):
	if a:
		a.free()
	a = Arena.new()
	root.add_child(a)
	a.set_physics_process(false)
	L.slot = slot
	a.f = Arena.Fight.new(L.equipped())
	var f = a.f
	f.boss.intro = 0
	f.boss.gap = 9999
	f.p.x = 165
	f.b.x = 165+distance
	f.aim = f.b

func snap():
	a.queue_redraw()
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	assert(img.get_size()==Vector2i(480,270))
	img.convert(Image.FORMAT_RGB8)
	frames.append(img)

func save(id):
	var sheet = Image.create(480,270*frames.size(),false,Image.FORMAT_RGB8)
	for i in frames.size():
		sheet.blit_rect(frames[i],Rect2i(0,0,480,270),Vector2i(0,i*270))
	var err = sheet.save_png(path+id+".png")
	print(id," ",frames.size()," ",err)
	assert(err==OK)
	frames.clear()

func ticks(n,keys={}):
	for i in n:
		a.advance_frame(keys)

func finish():
	for i in 180:
		if not a.f.weapon.move and not a.freeze:
			return
		ticks(1)
	assert(false)

func attack(key,id):
	var w = a.f.weapon
	a.pending[key] = true
	ticks(1)
	assert(w.move==id,w.move+" expected "+id)
	ticks(maxi(0,w.stats.wind-1))
	await snap()
	ticks(maxi(1,roundi(w.stats.active*0.65)))
	await snap()
	ticks(w.stats.active+3 if id=="quake" else w.stats.active)
	await snap()
	finish()

func capture():
	DirAccess.make_dir_recursive_absolute(path)
	a = load("res://arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	await snap()
	save("select")
	for slot in range(1,4):
		L.slot = slot
		await snap()
	save("choices")
	setup(1)
	for id in ["h1","h2"]:
		await attack("light",id)
	save("hammer_j")
	for i in 4:
		setup(1,77)
		a.pending.heavy = true
		ticks(1 if i==0 else int(a.f.weapon.config.charge[i-1])+1,{"held":true})
		await snap()
		ticks(1)
		var w = a.f.weapon
		assert(w.level==i)
		ticks(w.stats.wind+1)
		await snap()
		ticks(5)
		await snap()
		ticks(10)
		await snap()
		save("hammer_k"+str(i))
	setup(1,147)
	a.pending.dodge = true
	ticks(5)
	a.f.receive(a.f.boss.cfg.beats.cut)
	a.pending.heavy = true
	ticks(15,{"held":true})
	await snap()
	ticks(5)
	await snap()
	ticks(9)
	await snap()
	save("evade_k")
	setup(1,72)
	a.f.weapon.energy = 100
	await snap()
	await attack("heavy","collapse")
	save("collapse")
	setup(1,54)
	a.pending.jump = true
	ticks(19)
	a.pending.heavy = true
	ticks(2)
	await snap()
	ticks(6)
	await snap()
	ticks(8)
	await snap()
	save("drop")
	setup(1,123)
	await attack("skill","quake")
	save("quake")
	setup(2)
	for i in 5:
		await attack("light","d"+str(i+1))
		save("dual_j"+str(i+1))
	setup(2)
	a.pending.jump = true
	ticks(6)
	a.pending.jump = true
	ticks(3)
	for i in 4:
		await attack("light","a"+str(i+1))
		save("air_j"+str(i+1))
	setup(2,65)
	await attack("heavy","spin")
	save("spin")
	setup(2,105)
	for i in 3:
		a.pending.light = true
		ticks(1)
		finish()
	await attack("heavy","spin")
	save("spin_chain")
	setup(2)
	a.pending.jump = true
	ticks(18)
	await attack("heavy","spin")
	save("spin_air")
	for high in [false,true]:
		setup(2,148)
		a.f.weapon.energy = 100 if high else 0
		await attack("skill","flurry")
		save("flurry10" if high else "flurry6")
	setup(2,80)
	a.pending.dodge = true
	ticks(5)
	a.f.receive(a.f.boss.cfg.beats.cut)
	await attack("light","shadow")
	save("shadow")
	setup(3,190)
	for i in 2:
		await attack("light","shot"+str(i+1))
	save("rapid")
	for air in [false,true]:
		setup(3,180)
		if air:
			a.pending.jump = true
			ticks(10)
			a.pending.jump = true
			ticks(4)
		a.pending.heavy = true
		ticks(28 if air else 45,{"held":true})
		await snap()
		ticks(7,{"held":true})
		await snap()
		ticks(6)
		await snap()
		ticks(6)
		await snap()
		save("sky" if air else "pierce")
	setup(3,168)
	a.f.weapon.energy = 3
	await snap()
	a.pending.heavy = true
	ticks(4)
	await snap()
	ticks(10)
	await snap()
	save("focus")
	setup(3,160)
	a.pending.dodge = true
	ticks(3,{"left":true})
	a.pending.light = true
	for i in 3:
		ticks(3)
		await snap()
	save("retreat")
	setup(3,150)
	a.pending.skill = true
	for n in [6,4,9,24,50]:
		ticks(n)
		await snap()
	save("rain")
	setup(3,52)
	a.f.boss.gap = 0
	a.f.boss.pattern = a.f.boss.cfg.patterns[0]
	ticks(32)
	a.pending.parry = true
	ticks(3)
	await snap()
	ticks(6)
	await snap()
	a.pending.heavy = true
	ticks(10)
	await snap()
	save("kick")
	a.free()
	a = load("res://training.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	ticks(300,{"repeat_light":true})
	await snap()
	save("training")
	a.free()
	quit()
