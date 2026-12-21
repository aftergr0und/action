extends SceneTree
const L = preload("res://loadout.gd")
var path = ProjectSettings.globalize_path("res://../docs/reports/media/G1/")

func _init():
	call_deferred("capture")

func capture():
	DirAccess.make_dir_recursive_absolute(path)
	for i in L.BOSSES.size():
		L.boss = i
		var a = load("res://arena.tscn").instantiate()
		a.f = a.Fight.new(L.equipped(),L.enemy())
		root.add_child(a)
		a.set_physics_process(false)
		var f = a.f
		var g = f.boss
		g.intro = 0
		f.time = 60
		f.b.x = 278
		f.p.x = 199
		var sheet = Image.create(480,810,false,Image.FORMAT_RGB8)
		for j in 3:
			if j:
				g.phase = 2
				f.time += 300 if j==1 else 10
				demo(f,i,j)
			a.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var img = root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img,Rect2i(0,0,480,270),Vector2i(0,270*j))
		if sheet.save_png(path+L.boss_id()+".png")!=OK: quit(1)
		if i==0:
			g.hp = 0
			a.elapsed = f.time
			a.result = "승리"
			a.dead = 60
			a.shown = 90
			assert(not L.Profile.path)
			a.concluded()
			a.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(path+"result.png")
		a.free()
	quit()

func demo(f,i,j):
	var g = f.boss
	match i:
		0:
			if j==1:
				f.p.x = 237
				f.strike(g.rule.durability,0)
				g.raise(f,"bash")
				g.warn = 14
			else:
				f.guard = f.time
				f.receive(g.beat)

		1:
			f.p = Vector2(213,153)
			f.grounded = false
			if j==1:
				g.extinguish(f,0)
				g.extinguish(f,2)
			else: g.contact(f,Rect2(235,120,12,20))
		2:
			f.p.x = g.rule.rods[0]
			if j==1:
				g.raise(f,"dive")
				g.windup(f,0.7)
				g.warn = 17
			else:
				g.ground_dive(f)
				f.p.x += 51
		3:
			if j==1:
				g.raise(f,"smash")
				for n in 30:
					g.warn -= 1
					g.clockwork(f)
				g.minute = 74
				f.p = Vector2(g.blade(f).get_center().x,g.blade(f).position.y)
				g.turns = 2
			else:
				g.contact(f,Rect2(g.key_at(),Vector2.ONE))
				g.minute = -1
		4:
			if j==1:
				f.receive(g.cfg.beats.jaws)
				g.blows = 5
				g.belly -= 60
			else:
				while g.belly: f.step({"light":true})
		5:
			g.scene = j
			for n in 3: g.puppets[n].x = g.rule.marks[j][n]
			f.b.x = g.puppets[g.lead].x
			f.p.x = g.rule.trees[0] if j==1 else g.spot_x(f)
			if j==1: g.sheltered(f,g.cfg.beats.tie)
			else: g.armor(f,10)
		6:
			f.p.x = 223
			g.raise(f,"moon1")
			g.warn = 18
			g.moon = j
			if j==2:
				f.guard = f.time
				f.receive(g.beat)
