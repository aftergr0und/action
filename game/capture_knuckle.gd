extends "res://capture_combo.gd"
# Gauntlets: punches, weaves, counters and frenzy.

func weave(a):
	a.advance_frame({"dodge":true})
	run(a,3)
	a.f.receive(a.f.boss.cfg.beats.cut)

func parry(a):
	a.advance_frame({"parry":true})
	run(a,1)
	a.f.receive(a.f.boss.cfg.beats.cut)

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/N3/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	var a = await start(6,38)
	for i in 4:
		press(a,{"light":true})
		await film(a,"p"+str(i+1),[2,5,8])
		idle(a)
	press(a,{"heavy":true})
	await film(a,"finish",[5,9,13])
	a = await start(6,38)
	press(a,{"heavy":true},{"held":true})
	run(a,18,{"held":true})
	await shot("iron_0")
	run(a,22,{"held":true})
	await shot("iron_1")
	run(a,7)
	await shot("iron_2")
	for row in [["light","cjab"],["heavy","cblow"]]:
		a = await start(6,60)
		weave(a)
		a.f.b.x = a.f.p.x+38
		run(a,3)
		await shot(row[1]+"_0")
		press(a,{row[0]:true})
		run(a,5)
		await shot(row[1]+"_1")
		run(a,4)
		await shot(row[1]+"_2")
	idle(a)
	press(a,{"light":true})
	await film(a,"flow",[5,12,20])
	a = await start(6,38)
	parry(a)
	press(a,{"light":true})
	await film(a,"rush",[4,12,21])
	a = await start(6,38)
	parry(a)
	press(a,{"heavy":true})
	await film(a,"ascend",[5,9,15])
	while a.f.weapon.move=="ascend": a.advance_frame({})
	press(a,{"light":true})
	await film(a,"barrage",[5,12,18])
	a = await start(6,38)
	press(a,{"jump":true})
	run(a,12)
	press(a,{"heavy":true})
	await film(a,"dunk",[3,9,14])
	a = await start(6,38)
	a.f.weapon.energy = 99
	press(a,{"light":true})
	await film(a,"frenzy",[5,20,40])
	await go("hub")
	current_scene.menu = current_scene.Menus.new(current_scene,"dojo")
	current_scene.menu.tab = 6
	await shot("dojo")
	quit()
