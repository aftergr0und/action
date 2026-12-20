extends "res://capture_m4.gd"
# The sixteen chains at their strongest frames. Three frames each: early, hit, after.

func start(slot,dist):
	L.boss = 0
	L.level = 1
	L.go = true
	P.equip(["katana","hammer","dual","bow"][slot])
	await go("arena")
	var a = current_scene
	a.f.boss.intro = 0
	a.f.boss.gap = 9999
	a.f.b.x = a.f.p.x+dist
	a.f.boss.cfg.hp = 99999
	a.f.boss.hp = 99999
	a.f.weapon.energy = 0
	for i in 3: a.advance_frame({})
	return a

func run(a,n,keys={}):
	var goal = a.f.time+n
	while a.f.time<goal: a.advance_frame(keys.duplicate())

func press(a,keys,held={}):
	var now = a.f.time
	a.pending = keys
	while a.f.time==now: a.advance_frame(held.duplicate())

func idle(a):
	for i in 200:
		if not a.f.weapon.move and a.f.grounded: return
		a.advance_frame({})

func rolled(a,n=1):
	for i in n:
		press(a,{"dodge":true})
		run(a,a.f.cfg.roll-1)
		if i<n-1: run(a,a.f.cfg.recovery+2)

func parried(a):
	press(a,{"parry":true})
	run(a,3)
	a.f.receive(a.f.boss.cfg.beats.cut)
	run(a,1)

func film(a,id,frames=[4,8,14]):
	for i in 40:
		if a.f.weapon.move==id: break
		a.advance_frame({})
	if a.f.weapon.move!=id: push_error("no "+id+" but "+a.f.weapon.move)
	var began = a.f.time
	for n in frames.size():
		while a.f.time<began+frames[n]: a.advance_frame({})
		await shot("%s_%d" % [id,n])

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/B4/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	var a = await start(0,150)
	rolled(a)
	press(a,{"light":true})
	await film(a,"step",[3,6,12])
	a = await start(0,60)
	press(a,{"jump":true})
	run(a,18)
	press(a,{"heavy":true})
	await film(a,"fall",[4,7,10])
	a = await start(0,50)
	for i in 3:
		press(a,{"light":true})
		idle(a)
	press(a,{"heavy":true})
	await film(a,"still",[6,9,20])
	a = await start(0,45)
	parried(a)
	press(a,{"heavy":true})
	await film(a,"scale",[5,7,12])
	a = await start(1,130)
	rolled(a)
	press(a,{"light":true})
	await film(a,"uplift",[6,9,14])
	a = await start(1,55)
	press(a,{"light":true})
	idle(a)
	press(a,{"heavy":true})
	run(a,2)
	run(a,a.f.weapon.stats.wind+a.f.weapon.stats.active+a.f.weapon.stats.end-3)
	press(a,{"heavy":true})
	await film(a,"crush",[8,12,18])
	a = await start(1,190)
	press(a,{"heavy":true},{"held":true})
	run(a,40,{"held":true})
	press(a,{"dodge":true},{"held":true})
	for n in 3:
		run(a,[4,6,5][n],{"held":true})
		await shot("chargeroll_%d" % n)
	a = await start(1,55)
	parried(a)
	press(a,{"light":true})
	await film(a,"bulwark",[5,8,14])
	a = await start(2,45)
	press(a,{"light":true})
	press(a,{"jump":true})
	await film(a,"soar",[3,6,9])
	press(a,{"light":true})
	run(a,12)
	press(a,{"heavy":true})
	await film(a,"plunge",[3,6,12])
	a = await start(2,225)
	rolled(a,2)
	press(a,{"light":true})
	await film(a,"cross",[4,8,12])
	a = await start(2,45)
	parried(a)
	press(a,{"light":true})
	await film(a,"flow",[8,16,25])
	a = await start(3,200)
	rolled(a)
	press(a,{"heavy":true})
	await film(a,"snap",[1,4,8])
	a = await start(3,130)
	for i in 3:
		press(a,{"light":true})
		idle(a)
	press(a,{"heavy":true})
	await film(a,"scatter",[3,6,9])
	a = await start(3,100)
	press(a,{"jump":true})
	run(a,16)
	press(a,{"light":true})
	await film(a,"strafe",[4,9,14])
	a = await start(3,60)
	parried(a)
	press(a,{"light":true})
	await film(a,"boom",[5,9,13])
	a = await start(0,90)
	a.paused = true
	await shot("pause")
	await go("hub")
	current_scene.f.p.x = 100
	for i in 30: current_scene.walk({})
	await shot("hub")
	current_scene.menu = current_scene.Menus.new(current_scene,"rack")
	await shot("rack")
	current_scene.menu = current_scene.Menus.new(current_scene,"forge")
	await shot("forge")
	quit()
