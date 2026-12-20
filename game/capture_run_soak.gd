extends SceneTree
# Whole runs, map to boss, with every tick drawn, so drawing errors show up in the log.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const Pilot = preload("res://pilot.gd")

func _init():
	call_deferred("soak")

func soak():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var stage = int(OS.get_environment("BOSS"))
	var out = ProjectSettings.globalize_path("res://.godot/")
	for slot in range(int(OS.get_environment("FROM")),4):
		P.data = P.fresh()
		P.path = ""
		P.data.equipped.weapon = P.G.weapons.keys()[slot]
		L.go = true
		L.boss = stage
		L.slot = slot
		L.level = 1
		seed(40+stage*4+slot)
		var a = load("res://arena.tscn").instantiate()
		root.add_child(a)
		a.set_physics_process(false)
		var r = a.run
		r.slot = slot
		r.points = 90
		for i in 3:
			for node in 8: r.learn(node)
		for e in [(stage*2+slot)%5,(stage*2+slot+2)%5]:
			r.offer = [e,4]
			r.accept(0)
			for i in 8: r.invest(e,i,r.elements.size()-1)
		var pilot = Pilot.new(slot,0.2)
		var frames = 0
		var held_time = 0
		while not a.result and frames<60000:
			frames += 1
			if a.transition:
				a._physics_process(0)
			elif a.panel=="chest":
				a.choose_offer(a.options()[0])
			elif a.panel:
				a.panel = "map"
				r.active = (r.active+1)%4
				var next = r.route.filter(func(i): return i not in r.cleared)
				a.travel(next.front())
			else:
				a.f.hp = maxf(a.f.hp,70)
				var held = pilot.drive(a,slot)
				if frames%240==0: held.element1 = true
				if frames%240==120: held.element2 = true
				a.advance_frame(held)
				held_time += 1
				if held_time%2400==700:
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png(out+"soak_%d_%d_%d.png" % [stage,slot,held_time/2400])
			a.queue_redraw()
			await process_frame
		print("soak stage %d weapon %d rooms %d frames %d result %s level %d" % [stage,slot,r.cleared.size(),frames,a.result,r.level])
		a.free()
	quit()
