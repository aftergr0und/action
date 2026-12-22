extends SceneTree
# Boss pattern strips for the M3 report: the bot plays, each strip follows one pattern.

const Loadout = preload("res://loadout.gd")
const Pilot = preload("res://pilot.gd")

func _init():
	call_deferred("capture")

func capture():
	var path = ProjectSettings.globalize_path("res://../docs/reports/media/M3/")
	DirAccess.make_dir_recursive_absolute(path)
	for boss in 3:
		Loadout.boss = boss
		Loadout.level = 2
		var names = Loadout.enemy().cfg.patterns.map(func(p): return p.name)
		for n in names.size():
			if boss==0 and names[n]!="맹세의 칼날":
				continue
			seed(50+n)
			Loadout.slot = n%4
			var a = load("res://arena.tscn").instantiate()
			a.f = a.Fight.new(Loadout.equipped(),Loadout.enemy())
			root.add_child(a)
			a.set_physics_process(false)
			var g = a.f.boss
			g.intro = 0
			g.phase = 3
			g.roar = 0
			g.gap = 0
			g.pattern = g.cfg.patterns[n]
			a.f.p.x = 150
			a.f.b.x = 250
			var pilot = Pilot.new(n,0.0)
			var sheet = Image.create(1440,540,false,Image.FORMAT_RGB8)
			var shots = [20,38,52,74,100,135]
			for i in range(1,136):
				a.advance_frame(pilot.drive(a,Loadout.slot))
				a.queue_redraw()
				if i in shots:
					await RenderingServer.frame_post_draw
					var img = root.get_texture().get_image()
					img.convert(Image.FORMAT_RGB8)
					var k = shots.find(i)
					sheet.blit_rect(img,Rect2i(0,0,480,270),Vector2i(480*(k%3),270*(k/3)))
			sheet.save_png(path+"%d_%d.png" % [boss,n])
			a.free()
	quit()
