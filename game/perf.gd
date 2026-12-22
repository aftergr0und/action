extends SceneTree
# Script cost of whole drawn fights, played by the human bot in the late, busiest stage of each boss.
# -- [boss, -1 = all] [ticks] [weapon, -1 = one per boss] [folder for a frame every 97 ticks]
# Prints per boss: rules / drawing / total script time in ms, ticks over budget, the whole frame until it is
# on screen (late = over 16.7 ms), draw calls, and a fingerprint of the fight.
# The fingerprints (fight state, drawn bodies) and the saved frames must not change when only speed was worked on.

const Loadout = preload("res://loadout.gd")
const Profile = preload("res://profile.gd")
const Human = preload("res://pilot_human.gd")
# Ticks slower than this many ms are counted; the whole frame has 16.7.
const BUDGET := 8.0

class Stage extends "res://entry.gd":
	var drawn := 0
	func _draw():
		var from = Time.get_ticks_usec()
		super()
		drawn += Time.get_ticks_usec()-from
	func light_pass():
		var from = Time.get_ticks_usec()
		super()
		drawn += Time.get_ticks_usec()-from
	func foreground():
		var from = Time.get_ticks_usec()
		super()
		drawn += Time.get_ticks_usec()-from

func _init():
	call_deferred("measure")

func at(list,share):
	return list[mini(list.size()-1,int(list.size()*share))]

func measure():
	var args = OS.get_cmdline_user_args()
	var only = int(args[0]) if args else -1
	var ticks = int(args[1]) if args.size()>1 else 1800
	var arm = int(args[2]) if args.size()>2 else -1
	var folder = args[3] if args.size()>3 else ""
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for boss in Loadout.BOSS_NAMES.size():
		if only>=0 and boss!=only: continue
		var slot = arm if arm>=0 else boss%Loadout.TYPES.size()
		seed(500+boss)
		Loadout.boss = boss
		Loadout.level = 2
		Loadout.slot = slot
		var a = Stage.new()
		a.f = a.Fight.new(Loadout.equipped(),Loadout.enemy())
		a.f.outfit(Profile.recommended(Profile.G.levels[2],Profile.G.weapons.keys()[slot]))
		Loadout.trained().apply(a.f)
		a.fx.rng.seed = 9
		root.add_child(a)
		a.set_physics_process(false)
		# Sounds and music draw on the same random numbers as the fight, so let them be ready first.
		for i in 90: await process_frame
		seed(500+boss)
		var g = a.f.boss
		var pilot = Human.new(boss)
		var rules = []
		var draws = []
		var all = []
		var frames = []
		var calls = 0
		var print_ = 0
		var look = 0
		for i in ticks:
			# Both stay alive; the boss sits in its last third, where most things happen at once.
			a.f.hp = a.f.max_hp
			g.hp = maxf(g.hp if i<ticks/4 else minf(g.hp,g.cfg.hp*0.3),g.cfg.hp*0.12)
			a.drawn = 0
			var from = Time.get_ticks_usec()
			var held = pilot.drive(a,slot)
			var mid = Time.get_ticks_usec()
			a.advance_frame(held)
			var rule = Time.get_ticks_usec()-mid
			await RenderingServer.frame_post_draw
			var whole = Time.get_ticks_usec()-mid
			if i>60:
				frames.append(whole/1000.0)
				rules.append(rule/1000.0)
				draws.append(a.drawn/1000.0)
				all.append((rule+a.drawn)/1000.0)
				calls = maxi(calls,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			print_ = hash([print_,a.f.p,a.f.b,g.hp,a.f.hits,g.id,a.fx.bits.size()])
			look = hash([look,a.hero.page.get_data(),a.knight.page.get_data()])
			if folder and i%97==0:
				root.get_texture().get_image().save_png("%s/%d_%04d.png" % [folder,boss,i])
		for list in [rules,draws,all,frames]: list.sort()
		var slow = all.filter(func(v): return v>BUDGET).size()
		print("boss %d arm %d | rules %.2f/%.2f | draw %.2f/%.2f | sum median %.2f p95 %.2f p99 %.2f max %.1f | over %.0fms: %d/%d | frame with picture %.2f p99 %.2f max %.1f late %d | calls %d | fight %x bodies %x" % [boss,slot,at(rules,0.5),at(rules,0.99),at(draws,0.5),at(draws,0.99),at(all,0.5),at(all,0.95),at(all,0.99),all[-1],BUDGET,slow,all.size(),at(frames,0.5),at(frames,0.99),frames[-1],frames.filter(func(v): return v>1000.0/60).size(),calls,print_,look])
		a.free()
	quit()
