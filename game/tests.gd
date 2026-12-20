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
	advance(f,8)
	check(f.parry_grade() == 2, "katana tick 8")
	f.weapon.config.bonus = 0
	check(f.parry_grade() == 1, "base tick 8")
	f.weapon.config.bonus = 0.02
	advance(f,5)
	check(f.parry_grade() == 1, "normal tick 13")
	var hit = f.boss.cfg.beats.cut.damage * f.boss.cfg.normal.damage
	var start = f.p.x
	f.receive(f.boss.cfg.beats.cut)
	check(f.p.x < start and is_equal_approx(f.hp,100-hit*0.3) and f.boss.meter == 4, "block")
	f.step({"parry":true})
	advance(f,14)
	check(f.locked - f.time == 21 and not f.parry_grade(), "whiff")
	f.receive(f.boss.cfg.beats.cut)
	check(is_equal_approx(f.hp,100-hit*(0.3+1.25)), "whiff damage")
	f = fresh()
	f.step({"parry":true})
	f.receive(f.boss.cfg.beats.rush)
	check(is_equal_approx(f.hp,100-18*f.boss.cfg.normal.damage) and f.locked-f.time == 21, "purple")
	f.receive(f.boss.cfg.beats.cut)
	check(is_equal_approx(f.hp,100-18*f.boss.cfg.normal.damage), "hurt immunity")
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
	f.b.x = f.p.x + 25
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
	check(is_equal_approx(f.hp,70-12*f.boss.cfg.normal.damage) and f.potions == 1,"interrupted")
	f = fresh()
	f.cfg.speed = 120
	f.step({"right":true})
	check(f.p.x == f.cfg.spawn + 2, "data speed override")

func links():
	var f = fresh()
	f.b.x = f.p.x + 24
	for i in range(3):
		f.step({"light":true})
		check(f.weapon.move == "j"+str(i+1),"combo")
		advance(f,15)
	check(f.boss.hp == f.boss.cfg.hp-30 and f.p.x == 90,"finisher")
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
			check(f.weapon.move == "flash" and f.weapon.stats.travel == 90,"extended flash")
	f = fresh()
	f.p = Vector2(20,130)
	f.step({"jump":true,"down":true})
	check(f.p.y > 130,"drop")
	advance(f,20)
	f.step({"jump":true})
	advance(f,18)
	check(absf(f.p.y-114)<1,"jump height")
	f.step({"jump":true})
	advance(f,16)
	check(absf(f.p.y-82)<1,"double height")

func rhythm():
	var f = fresh()
	f.b.x = f.p.x+36
	f.boss.gap = 0
	f.boss.pattern = f.boss.cfg.patterns[0]
	for i in range(220):
		f.step({"parry":true} if f.boss.warn == 6 else {})
		if f.boss.gap:
			break
	check(f.parries == 3 and f.weapon.energy == 3 and f.hp == 100 and f.boss.meter == 54,"three timed parries")
	f = fresh()
	f.b.x = f.p.x+36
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
		boss.gap = 0
		f.b.x = f.p.x + 32
		f.immune_until = 999
		f.step()
		for beat in item.beats:
			check(boss.id == beat,"beat " + beat)
			advance(f,boss.warn-9)
			check(T.flash(boss.warn) and T.flash(boss.warn-1) and not T.flash(boss.warn-2),"flash")
			advance(f,9)
			check(beat in f.events,"impact " + beat)
			for i in range(60):
				if boss.warn or boss.gap:
					break
				f.step()
		check(boss.gap >= 36,"opening")

func fonts():
	var boss = Fight.new().boss
	var glyphs = "일섬약승리패배일시정지피격패링회피계속다시도전종료×0123456789" + boss.cfg.name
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
		"dodge":KEY_SHIFT,"parry":KEY_Q,"light":KEY_J,"heavy":KEY_K,"skill":KEY_L,
		"potion":KEY_R,"pause":KEY_ESCAPE,"interact":KEY_E,"debug_view":KEY_F1}
	for action in actions:
		check(InputMap.action_get_events(action)[0].physical_keycode == actions[action],action)
	check(InputMap.action_get_events("parry")[1].button_index == MOUSE_BUTTON_RIGHT,"right click")
	check(InputMap.action_get_events("light")[1].button_index == MOUSE_BUTTON_LEFT,"left click")

func arena_actions():
	var a = preload("res://arena.tscn").instantiate()
	var f = a.f
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://arena.tscn","F5 arena")
	for i in range(int(f.boss.cfg.salute)):
		a.pending.light = true
		a.advance_frame()
	check(not f.boss.intro and f.time == 0 and f.weapon.move == "","salute before combat")
	f.b.x = f.p.x+36
	f.boss.pattern = f.boss.cfg.patterns[0]
	for i in range(50):
		if f.boss.warn == 6:
			a.pending.parry = true
		a.advance_frame()
		if a.freeze:
			break
	check(a.freeze == 8 and a.effects.back().kind == "perfect" and f.boss.reel == 24,"parry feedback")
	var separation = absf(f.b.x-f.p.x)
	a.pending.light = true
	for i in range(14):
		a.advance_frame()
	check(f.weapon.move == "counter" and absf(f.b.x-f.p.x)<separation and f.boss.hp < f.boss.cfg.hp,"buffered J closes distance")
	a.free()
	a = preload("res://arena.tscn").instantiate()
	f = a.f
	f.boss.intro = 0
	f.b.x = f.p.x+36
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
		f.b.x = f.p.x+28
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
		Input.action_press("potion")
		arena._physics_process(0)
		Input.action_release("potion")
		await process_frame
		await process_frame
		check(current_scene != arena and current_scene.f.hp == 100 and current_scene.f.boss.intro > 0,"R reload")
	current_scene.result = "패배"
	print("M1 checks = ",checks," failures = ", failures)
	if failures:
		quit(1)
		return
	Input.action_press("pause")
	current_scene._physics_process(0)
	Input.action_release("pause")
	await create_timer(0.5).timeout
	printerr("FAIL Esc did not quit")
	quit(1)

func run():
	seed(101)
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
