extends SceneTree

func _init():
	call_deferred("capture")

func snap(scene, label):
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	var path = ProjectSettings.globalize_path("res://../docs/reports/media/") + label + ".png"
	if image.save_png(path) != OK:
		quit(1)
	print(label," ",image.get_size())

func capture():
	var a = load("res://arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	await process_frame
	await snap(a,"opening")
	for kind in ["perfect_parry","perfect_dodge","stagger","phase_transition"]:
		a.f = a.Fight.new()
		var f = a.f
		f.boss.intro = 0
		f.p.x = 130
		f.b.x = 164
		a.effects.clear()
		a.ghosts.clear()
		a.freeze = 0
		a.slow = 0
		a.shake = 0
		a.pulse = 0
		if kind == "phase_transition":
			f.boss.hp = f.boss.cfg.hp * f.boss.cfg.phase
			for i in range(11):
				a.advance_frame()
		else:
			var dodge = kind == "perfect_dodge"
			f.boss.pattern = f.boss.cfg.patterns[1 if dodge else 0]
			if kind == "stagger":
				f.boss.meter = f.boss.limit-f.cfg.perfect_break
			for i in range(65):
				if f.boss.warn == 6:
					a.pending["dodge" if dodge else "parry"] = true
				a.advance_frame()
				if f.parries or f.dodges:
					break
			assert(f.dodges if dodge else f.parries)
			for i in range(14 if dodge else (27 if kind == "stagger" else 5)):
				a.advance_frame({"right":true} if dodge else {})
		await snap(a,kind)
	a.free()
	for win in [true,false]:
		a = load("res://arena.tscn").instantiate()
		root.add_child(a)
		a.set_physics_process(false)
		var f = a.f
		f.boss.intro = 0
		f.p.x = 130
		f.b.x = 158
		f.boss.phase = 2
		f.boss.pattern = f.boss.cfg.patterns[0]
		# Sample counters exercise the result panel with multi-digit values.
		a.elapsed = 5400
		f.hits = 10
		f.parries = 23
		f.dodges = 12
		if win:
			f.boss.hp = 1
			a.pending.light = true
		else:
			f.hp = 1
		for i in range(50):
			if a.result == "":
				a.advance_frame()
			else:
				a._physics_process(0)
		assert(a.result == ("승리" if win else "패배"))
		await snap(a,"victory" if win else "defeat")
		a.free()
	var w = load("res://warnings.tscn").instantiate()
	root.add_child(w)
	await snap(w,"warnings")
	quit()
