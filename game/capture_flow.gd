extends SceneTree
# One strip per boss, left to right: calm, frenzy, roar, spent opening, tired between blows, awakened (some).

const L = preload("res://loadout.gd")
var path = ProjectSettings.globalize_path("res://../docs/reports/media/F1/")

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
		seed(5)
		var sheet = Image.create(1440,540,false,Image.FORMAT_RGB8)
		for j in 6:
			if j==5 and not g.cfg.has("awaken"): break
			var share = [0.95,0.6,0.6,0.6,0.25,0.05][j]
			match j:
				1,2: g.phase = 2
				3: g.open_up(200)
				4,5:
					g.reset_attack(f)
					g.collect()
					g.gap = 40
					if j==5: g.phase = 3
			# Run until the moment worth showing.
			for k in 600:
				f.hp = 100
				f.immune_until = f.time+9
				g.hp = g.cfg.hp*share
				g.meter = 0
				if j==2:
					g.roar = int(g.cfg.roar*0.5)
				a.advance_frame({})
				a.queue_redraw()
				await process_frame
				if j==2 or j==3 and g.winded and g.gap<120 or j==4 and k>30 and g.gap and not g.winded: break
				if j in [0,1,5] and k>60 and g.id and g.warn==0: break
			g.roar = g.roar if j==2 else 0
			await RenderingServer.frame_post_draw
			var img = root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			if img.get_width()!=480: img.resize(480,270,Image.INTERPOLATE_NEAREST)
			sheet.blit_rect(img,Rect2i(0,0,480,270),Vector2i(480*(j%3),270*(j/3)))
			g.roar = 0
		sheet.save_png(path+L.boss_id()+".png")
		a.free()
	quit()
