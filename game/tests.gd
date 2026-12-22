extends SceneTree

const Fight = preload("res://fight.gd")
const T = preload("res://telegraph.gd")
var failures := 0
var checks := 0

func check(condition, description):
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ", description)

func fresh():
	var f = Fight.new()
	f.boss.intro = 0
	f.boss.gap = 9999
	return f

func advance(f, count):
	for i in range(count):
		f.step()

func defense():
	var f = fresh()
	f.step({"parry":true})
	advance(f,10)
	check(f.parry_grade() == 2, "katana tick 10")
	f.weapon.config.bonus = 0
	check(f.parry_grade() == 1, "base tick 10")
	f.weapon.config.bonus = 0.02
	advance(f,5)
	check(f.parry_grade() == 1, "normal tick 15")
	var hit = f.boss.cfg.beats.cut.damage * f.boss.mod.damage
	var start = f.p.x
	f.receive(f.boss.cfg.beats.cut)
	check(f.p.x < start and is_equal_approx(f.hp,100-hit*0.3) and f.boss.meter == 4, "block")
	f.step({"parry":true})
	advance(f,17)
	check(f.locked - f.time == 21 and not f.parry_grade(), "whiff")
	f.receive(f.boss.cfg.beats.cut)
	check(is_equal_approx(f.hp,100-hit*(0.3+1.25)), "whiff damage")
	f = fresh()
	f.step({"parry":true})
	f.receive(f.boss.cfg.beats.rush)
	check(is_equal_approx(f.hp,100-18*f.boss.mod.damage) and f.locked-f.time == 21, "purple")
	f.receive(f.boss.cfg.beats.cut)
	check(is_equal_approx(f.hp,100-18*f.boss.mod.damage), "hurt immunity")
	f = fresh()
	f.step({"dodge":true})
	check(not f.dodge_grade(), "startup")
	advance(f,8)
	check(f.dodge_grade() == 2,"perfect roll")
	f.receive(f.boss.cfg.beats.rush)
	check(f.dodges == 1 and f.hp == 100,"evade")
	advance(f,1)
	check(f.dodge_grade() == 1,"late roll")
	advance(f,6)
	check(not f.dodge_grade(), "roll end")
	advance(f,13)
	f.step({"dodge":true})
	advance(f,28)
	f.step({"dodge":true})
	advance(f,8)
	check(not f.dodge_grade() and is_equal_approx(f.inv_end,0.13),"fatigue")
	advance(f,72)
	f.step({"dodge":true})
	check(is_equal_approx(f.inv_end,0.24),"fatigue reset")

func combat():
	var f = fresh()
	for i in range(5):
		f.step({"parry":true})
		f.receive(f.boss.cfg.beats.duel)
		check(f.boss.meter == f.boss.limit / 2,"duel half")
		f.boss.buildup(f,f.boss.limit / 2)
		check(f.boss.stun == 180,"stun")
		f.strike(10,0)
		advance(f,180)
		check(f.boss.meter == 0 and f.boss.limit == mini(125+25*i,200),"growth")
	check(f.boss.hp == f.boss.cfg.hp-65,"stun damage")
	check(f.weapon.energy == 3,"capacity")
	# Not mid-assault, where the guard would take its share.
	f.boss.reset_attack(f)
	f.boss.collect()
	f.boss.gap = 9999
	f.b.x = f.p.x + 37.5
	f.step({"skill":true})
	advance(f,6)
	check(f.boss.hp == f.boss.cfg.hp-145 and f.weapon.energy == 0 and f.boss.meter == 30,"flash")
	f = fresh()
	f.step({"held":true,"parry":true})
	f.receive(f.boss.cfg.beats.cut)
	check(f.weapon.move == "counter" and f.weapon.energy == 1,"stance")
	advance(f,6)
	check(f.boss.hp == f.boss.cfg.hp-32,"counter connects")
	f = fresh()
	f.hp = 40
	f.step({"potion":true})
	advance(f,60)
	check(f.hp == 70 and f.potions == 2,"heal")
	f.step({"potion":true})
	f.receive(f.boss.cfg.beats.cut)
	advance(f,60)
	check(is_equal_approx(f.hp,70-12*f.boss.mod.damage) and f.potions == 1,"interrupted")
	f = fresh()
	f.cfg.speed = 120
	f.step({"right":true})
	check(f.p.x == f.cfg.spawn + 2, "data speed override")

func links():
	var f = fresh()
	f.b.x = f.p.x + 36
	for i in range(3):
		f.step({"light":true})
		check(f.weapon.move == "j"+str(i+1),"combo")
		advance(f,15)
	check(f.boss.hp == f.boss.cfg.hp-30 and f.p.x == 135,"finisher")
	f = fresh()
	for i in range(2):
		f.step({"light":true})
		advance(f,15)
	f.step({"heavy":true})
	check(f.weapon.move == "upper","upper")
	f = fresh()
	f.step({"parry":true})
	f.receive(f.boss.cfg.beats.cut)
	f.step({"light":true})
	check(f.weapon.move == "counter","riposte")
	f = fresh()
	f.step({"held":true,"parry":true})
	advance(f,36)
	check(f.locked-f.time == 30 and f.weapon.ready_at-f.time == 204,"failed stance")
	for remaining in [1,100]:
		f = fresh()
		f.weapon.energy = 1
		f.weapon.decay_at = 31+remaining
		f.step({"heavy":true,"held":true})
		for i in range(29):
			f.step({"held":true})
		f.step({"skill":true})
		check(f.weapon.move == "charged","charge")
		advance(f,6)
		if remaining == 1:
			check(f.weapon.move != "flash","expired energy")
		else:
			check(f.weapon.move == "flash" and f.weapon.stats.travel == 135,"extended flash")
	f = fresh()
	f.p = Vector2(30,195)
	f.step({"jump":true,"down":true})
	check(f.p.y > 195,"drop")
	advance(f,20)
	f.step({"jump":true})
	advance(f,18)
	check(absf(f.p.y-171)<1,"jump height")
	f.step({"jump":true})
	advance(f,16)
	check(absf(f.p.y-123)<1,"double height")

func rhythm():
	var f = fresh()
	f.b.x = f.p.x+54
	f.boss.gap = 0
	f.boss.pattern = f.boss.cfg.patterns[0]
	for i in range(220):
		f.step({"parry":true} if f.boss.warn == 6 else {})
		if f.boss.gap:
			break
	check(f.parries == 3 and f.weapon.energy == 3 and f.hp == 100 and f.boss.meter == 54,"three timed parries")
	f = fresh()
	f.b.x = f.p.x+54
	f.boss.gap = 0
	f.boss.pattern = f.boss.cfg.patterns[1]
	for i in range(60):
		f.step({"dodge":true} if f.boss.warn == 6 else {})
	check(f.hp == 100 and f.dodges == 1,"rush through")

func patterns():
	var f = fresh()
	var boss = f.boss
	for i in range(100):
		boss.choose()
		check(boss.repeats <= 2 and boss.pattern.phase == 1,"phase pool")
	boss.hp = boss.cfg.hp * 0.5
	f.step()
	f.strike(10,0)
	check(boss.phase == 2 and boss.hp == boss.cfg.hp * 0.5,"transition")
	advance(f,59)
	check(not boss.roar,"roar length")
	var seen := {}
	for i in range(100):
		boss.choose()
		seen[boss.pattern.name] = true
	check(seen.has("녹 파편") and seen.has("분노 연격"),"phase two unlocks")
	for item in boss.cfg.patterns:
		f = fresh()
		boss = f.boss
		boss.pattern = item
		boss.mod.trick = 0
		boss.mod.hold = 0
		boss.gap = 0
		# The assault ends with this pattern.
		boss.mod.bout = item.beats.size()
		f.b.x = f.p.x + 48
		f.immune_until = 999
		f.step()
		for beat in item.beats:
			if boss.id=="": f.step()
			check(boss.id == beat,"beat " + beat)
			advance(f,boss.warn-9)
			check(T.flash(boss.warn) and T.flash(boss.warn-1) and not T.flash(boss.warn-2),"flash %s %s %d %d" % [item.name,beat,boss.warn,boss.duration])
			advance(f,9)
			check(beat in f.events,"impact " + beat)
			boss.provoked = beat=="stance"
			for i in range(200):
				if boss.warn or boss.gap:
					break
				f.step()
		check(boss.spent and boss.gap >= 120,"opening")

func fonts():
	var boss = Fight.new().boss
	var glyphs = "일섬약승리패배일시정지피격패링회피계속다시도전종료×0123456789" + boss.cfg.name + "".join(range(9).map(func(i): return "".join(preload("res://loadout.gd").controls(i).map(func(y): return "".join(y)))+preload("res://loadout.gd").GAUGE[i]+preload("res://loadout.gd").INFO[i])) + preload("res://loadout.gd").COMMON + "완벽회피그로기방어최대콤보피해무기선택으로메뉴초기화올려베기반격발도낙하강타대지붕괴그림자공중난무후퇴사격회피차지연계확장회전차기속사!+%"
	for pattern in boss.cfg.patterns:
		glyphs += pattern.name
	for font in [preload("res://arena.gd").TEXT, preload("res://arena.gd").SMALL]:
		check(font is FontFile and not font.get_font_name().is_empty(),"bundled font loaded")
		check(not font.allow_system_fallback and font.antialiasing == TextServer.FONT_ANTIALIASING_NONE
			and font.hinting == TextServer.HINTING_NONE
			and font.subpixel_positioning == TextServer.SUBPIXEL_POSITIONING_DISABLED,"pixel font settings")
		for character in glyphs:
			check(font.has_char(character.unicode_at(0)),font.resource_path+" "+character)

func bindings():
	var actions = {"left":KEY_A,"right":KEY_D,"down":KEY_S,"jump":KEY_SPACE,
		"dodge":KEY_SHIFT,"parry":KEY_F,"light":KEY_J,"heavy":KEY_K,"skill":KEY_R,
		"element1":KEY_Q,"element2":KEY_E,"potion":KEY_C,"pause":KEY_ESCAPE,"interact":KEY_E,"debug_view":KEY_F1}
	for action in actions:
		check(InputMap.action_get_events(action)[0].physical_keycode == actions[action],action)
	check(InputMap.action_get_events("parry")[1].button_index == MOUSE_BUTTON_RIGHT,"right click")
	check(InputMap.action_get_events("light")[1].button_index == MOUSE_BUTTON_LEFT,"left click")

func arena_actions():
	var a = preload("res://arena.tscn").instantiate()
	var f = a.f
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://title.tscn","F5 title")
	while f.boss.intro:
		a.pending.light = true
		a.advance_frame()
	check(not f.boss.intro and f.time == 0 and f.weapon.move == "","salute before combat")
	f.b.x = f.p.x+54
	f.boss.pattern = f.boss.cfg.patterns[0]
	for i in range(50):
		if f.boss.warn == 6:
			a.pending.parry = true
		a.advance_frame()
		if a.freeze:
			break
	check(a.freeze == 10 and a.effects.back().kind == "perfect" and f.boss.reel == 24,"parry feedback")
	var separation = absf(f.b.x-f.p.x)
	a.pending.light = true
	for i in range(16):
		a.advance_frame()
	check(f.weapon.move == "counter" and absf(f.b.x-f.p.x)<separation and f.boss.hp < f.boss.cfg.hp,"buffered J closes distance")
	a.free()
	a = preload("res://arena.tscn").instantiate()
	f = a.f
	f.boss.intro = 0
	f.b.x = f.p.x+54
	f.boss.pattern = f.boss.cfg.patterns[1]
	for i in range(60):
		if f.boss.warn == 6:
			a.pending.dodge = true
		a.advance_frame()
		if a.slow:
			break
	var before = f.time
	check(a.slow == 15 and not a.ghosts.is_empty(),"dodge trail")
	for i in range(15):
		a.advance_frame()
	check(f.time-before == 6 and a.slow == 0,"0.4 speed")
	a.free()

func results():
	for win in [true,false]:
		var arena = current_scene
		arena.set_physics_process(false)
		var f = arena.f
		f.boss.intro = 0
		f.b.x = f.p.x+42
		if win:
			f.boss.phase = 2
			f.boss.hp = 1
			arena.pending.light = true
		else:
			f.hp = 1
		f.boss.pattern = f.boss.cfg.patterns[0]
		for i in range(50):
			arena.advance_frame()
			if arena.result != "":
				break
		check(arena.result == ("승리" if win else "패배"),"result")
		arena.finale = 0
		arena.dead = 60
		Input.action_press("potion")
		arena._physics_process(0)
		Input.action_release("potion")
		await process_frame
		await process_frame
		check(current_scene != arena and current_scene.f.hp == 100 and current_scene.f.boss.intro > 0,"R reload")
	current_scene.result = "패배"
	current_scene.dead = 60
	Input.action_press("pause")
	current_scene._physics_process(0)
	Input.action_release("pause")
	await process_frame
	await process_frame
	check(current_scene.scene_file_path == "res://hub.tscn","Esc returns to the camp")
	print("M1 + V1 checks = ",checks," failures = ", failures)
	quit(1 if failures else 0)

func run():
	seed(101)
	visuals()
	defense()
	combat()
	links()
	rhythm()
	patterns()
	fonts()
	bindings()
	arena_actions()
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	await results()

func _init():
	call_deferred("run")

func visuals():
	var pose = preload("res://poses.gd")
	var f = fresh()
	var rig = f.weapon.create_rig()
	rig.bake(pose.REST,0,0,false,false)
	var height = rig.page.get_used_rect().size.y
	check(height>=59 and height<=64,"six-head standing sprite")
	check(absf(rig.grip.distance_to(rig.tip)+10-height*0.8)<2,"katana including handle")
	for id in ["j1","j2","j3"]:
		var data = f.weapon.config.moves[id]
		rig.bake(f.weapon.poses[id][1],1,0,false,false,false,data.reach)
		check(rig.tip.x-rig.ORIGIN.x<=data.reach+1,"blade stays within "+id)
		check(data.active>=3 and data.active<=4,"trail ticks "+id)
	var g = f.boss
	g.gap = 0
	g.pattern = g.cfg.patterns[2]
	var knight = g.create_rig()
	f.step()
	var min_y = f.cfg.floor
	while g.warn:
		knight.bake(pose.knight(f,false,0),f.time,0,false,false)
		min_y = minf(min_y,knight.world(f.b,g.face,knight.tip).y)
		f.step()
	check(min_y>=36,"slam windup clears HUD")
	check(f.cfg.arena==480 and f.cfg.floor==231 and f.cfg.distance==84,"native arena")
	check(f.cfg.speed==135 and f.boss.cfg.speed==81 and f.weapon.config.moves.j1.reach==45,"movement scale")
	for action in ["idle","run","jump","flip","landing","dodge","guard","miss","hurt","death","drink"]:
		f = fresh()
		var seen = []
		for t in 60:
			f.time = t
			match action:
				"jump":
					f.grounded = false
					f.vy = 10*t-300
				"flip":
					f.grounded = false
					f.flip_at = 0
				"landing": f.landing = 0
				"dodge": f.roll_at = 0
				"guard": f.guard = 0
				"miss": f.miss_until = 21
				"drink": f.drink_until = 60
			var frame = pose.hero(f,action=="run",mini(t+1,8) if action=="death" else 0,maxi(0,12-t) if action=="hurt" else 0,false)
			if not seen.has(frame):
				seen.append(frame)
		var minimum = {"idle":6,"run":8,"jump":6,"flip":6,"landing":3,"dodge":6,"guard":4,"miss":4,"hurt":3,"death":8,"drink":8}
		check(seen.size()>=minimum[action],"poses "+action)
	for id in ["draw","charged"]:
		f = fresh()
		var w = f.weapon
		w.start(f,id)
		f.b.x = f.p.x+w.stats.travel/2
		advance(f,int(w.stats.wind)+1)
		check(f.p.x==f.cfg.spawn+w.stats.travel and w.connected,"instant sweep "+id)
		advance(f,int(w.stats.active))
		check(f.p.x==f.cfg.spawn+w.stats.travel,"single displacement "+id)
	for level in range(1,4):
		var a = preload("res://arena.gd").new()
		a.f = fresh()
		var w = a.f.weapon
		w.energy = level
		w.decay_at = 999
		a.pending.skill = true
		for tick in int(w.config.moves.flash.wind)+1:
			a.advance_frame()
		check(w.level==level and w.energy==0 and a.freeze==w.config.flash_stop[level-1],"flash tier")
		check((a.invert>0)==(level==3),"inversion")
		a.free()
	for item in f.boss.cfg.patterns:
		for beats in [item.beats]+item.get("variants",[]):
			for i in beats.size():
				check(f.boss.poses.has(pose.attack(beats[i],i)),"beat pose")
	for id in f.weapon.config.moves:
		check(f.weapon.poses.has(id) or f.weapon.links.known.has(id),"move pose "+id)
