extends SceneTree
const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
var path = ProjectSettings.globalize_path("res://../docs/reports/media/")
var a

func _init():
	call_deferred("capture")

func grab():
	a.queue_redraw()
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img

func save(name_):
	var img = await grab()
	assert(img.save_png(path+name_+".png")==OK)

func capture():
	for i in 5: DirAccess.make_dir_recursive_absolute(path+"R%d" % (i+1))
	seed(1)
	P.data = P.fresh()
	P.path = ""
	L.go = true
	L.level = 0
	a = load("res://arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	var r = a.run
	r.cleared = [r.here]
	a.panel = "map"
	await save("R1/start")
	r.cleared = r.route.slice(0,-1)
	r.cleared.erase(r.rooms.find_key("key"))
	await save("R1/locked")
	r.cleared.append(r.rooms.find_key("key"))
	r.here = r.cleared.back()
	r.gold = 118
	await save("R1/key")
	a.panel = "shop"
	r.here = r.rooms.find_key("shop")
	await save("R1/shop")
	a.panel = "tree"
	r.points = 35
	r.level = 15
	r.learn(0)
	r.learn(4)
	await save("R3/tree")
	a.panel = "chest"
	for grade in 4:
		r.offer = [grade,grade+1]
		await save("R4/grade%d" % (grade+1))
	r.accept(0)
	r.invest(3,1,0)
	a.page = 1
	a.panel = "tree"
	await save("R4/tree")
	var roster = Image.create(480,288,false,Image.FORMAT_RGB8)
	for i in 15:
		L.boss = i/5
		r.waves = [i%5]
		a.next_wave()
		a.transition = 0
		var f = a.f
		f.boss = f.group[0]
		f.group = [f.boss]
		f.p.x = 148
		f.b.x = 255
		var portrait = await grab()
		roster.blit_rect(portrait,Rect2i(207,145,96,96),Vector2i((i%5)*96,(i/5)*96))
		f.boss.choose(f)
		f.boss.begin(f)
		var sheet = Image.create(256,640,false,Image.FORMAT_RGB8)
		for j in 5:
			if j==3:
				for tick in 3: f.step()
			elif j==4:
				f.boss.hp = 0
				a.panel = "wave"
				a.transition = 13
			elif j:
				for tick in (int(f.boss.duration/2) if j==1 else f.boss.warn):
					f.step()
			for side in 2:
				var img = await grab()
				var crop = img.get_region(Rect2i(int(f.b.x)-64,int(f.b.y)-100,128,128))
				if side: crop.flip_x()
				sheet.blit_rect(crop,Rect2i(0,0,128,128),Vector2i(side*128,j*128))
		sheet.resize(1024,2560,Image.INTERPOLATE_NEAREST)
		sheet.save_png(path+"R2/mob%02d.png" % i)
	roster.save_png(path+"R2/roster.png")
	L.boss = 0
	r.waves = [-1]
	a.next_wave()
	a.transition = 0
	a.f.boss.hp = 0
	r.loot = {"steel":11,"garon1":2}
	a.elapsed = 3600
	a.spent = 30421
	a.result = "승리"
	a.concluded()
	a.shown = 120
	a.dead = 60
	await save("R1/result")
	a.result = "패배"
	a.f.hp = 0
	a.f.boss.hp = a.f.boss.cfg.hp*0.3
	a.concluded()
	await save("R1/failure")
	quit()
