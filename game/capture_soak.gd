extends SceneTree
# Whole fights with every tick drawn, so drawing errors show up in the log.

const Loadout = preload("res://loadout.gd")
const Pilot = preload("res://pilot.gd")

func _init():
	call_deferred("soak")

func soak():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var only = int(OS.get_environment("BOSS"))
	for slot in range(int(OS.get_environment("FROM")),4):
		Loadout.slot = slot
		Loadout.boss = only
		Loadout.level = 2
		var a = load("res://arena.tscn").instantiate()
		a.f = a.Fight.new(Loadout.equipped(),Loadout.enemy())
		# Long enough to see most strings of all three phases.
		a.f.boss.hp *= 2
		a.f.boss.cfg.hp *= 2
		root.add_child(a)
		a.set_physics_process(false)
		var pilot = Pilot.new(slot,0.2)
		for i in 9000:
			if a.result:
				break
			a.f.hp = maxf(a.f.hp,60)
			a.advance_frame(pilot.drive(a,slot))
			a.queue_redraw()
			await process_frame
		print("soak boss %d weapon %d ended %.0fs %s" % [only,slot,a.elapsed/60.0,a.result])
		a.free()
	quit()
