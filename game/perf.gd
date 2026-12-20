extends SceneTree
# Frame cost of the busiest scenes: a phase-three pattern while the dual blades keep hitting. -- [boss] [pattern] [weapon]

const Loadout = preload("res://loadout.gd")

func _init():
	call_deferred("measure")

func measure():
	var args = OS.get_cmdline_user_args()
	Loadout.boss = int(args[0]) if args else 1
	Loadout.level = 2
	Loadout.slot = int(args[2]) if args.size()>2 else 2
	seed(3)
	var a = load("res://arena.tscn").instantiate()
	a.f = a.Fight.new(Loadout.equipped(),Loadout.enemy())
	root.add_child(a)
	a.set_physics_process(false)
	var g = a.f.boss
	g.intro = 0
	g.phase = 3
	for item in g.cfg.patterns:
		if item.name==(args[1] if args.size()>1 else "등불 축제"):
			g.pattern = item
	var cpu = []
	var gpu = []
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	for i in 240:
		a.f.hp = 100
		g.hp = g.cfg.hp*0.2
		a.f.p.x = clampf(a.f.b.x-40,20,460)
		var from = Time.get_ticks_usec()
		a.advance_frame({"light":true})
		a.queue_redraw()
		await RenderingServer.frame_post_draw
		if i>60:
			cpu.append((Time.get_ticks_usec()-from)/1000.0)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	cpu.sort()
	gpu.sort()
	var out = FileAccess.open("res://.godot/perf.txt",FileAccess.WRITE)
	out.store_line("frame median %.2f ms, 95%% %.2f ms; gpu median %.2f ms" % [cpu[cpu.size()/2],cpu[int(cpu.size()*0.95)],gpu[gpu.size()/2]])
	out.close()
	quit()
