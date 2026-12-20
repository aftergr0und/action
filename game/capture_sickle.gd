extends "res://capture_combo.gd"
# Kusarigama: whips, hook, flight, tie and swing.

func hooked(a):
	press(a,{"heavy":true})
	for i in 40:
		if a.f.weapon.hook=="boss" and not a.f.weapon.move: return
		a.advance_frame({})

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/N2/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	var a = await start(5,125)
	for i in 3:
		press(a,{"light":true})
		await film(a,"w"+str(i+1),[6,10,15])
		idle(a)
	a = await start(5,40)
	for i in 2:
		press(a,{"light":true})
		await film(a,"s"+str(i+1),[3,6,9])
		idle(a)
	a = await start(5,150)
	press(a,{"heavy":true})
	await film(a,"throw",[4,7,12])
	hooked(a)
	run(a,4)
	await shot("fly_0")
	press(a,{"heavy":true})
	run(a,4)
	await shot("fly_1")
	for i in 30:
		if a.f.weapon.move=="reap": break
		a.advance_frame({})
	run(a,4)
	await shot("fly_2")
	idle(a)
	press(a,{"light":true})
	await film(a,"wheel",[4,11,18])
	a = await start(5,120)
	hooked(a)
	press(a,{"heavy":true},{"held":true})
	run(a,14,{"held":true})
	await shot("bind_0")
	press(a,{"light":true})
	run(a,12)
	await shot("bind_1")
	while a.f.weapon.hook=="bind": a.advance_frame({})
	run(a,3)
	await shot("bind_2")
	a = await start(5,320)
	a.f.p.x = 70
	press(a,{"jump":true})
	run(a,16)
	press(a,{"heavy":true})
	run(a,8)
	for i in 3:
		run(a,[4,16,16][i])
		await shot("swing_%d" % i)
	a = await start(5,70)
	press(a,{"jump":true})
	run(a,10)
	for i in 3:
		press(a,{"light":true})
		run(a,8)
		await shot("air_%d" % i)
		while a.f.weapon.move: a.advance_frame({})
	press(a,{"heavy":true})
	await film(a,"plumb",[3,9,14])
	a = await start(5,190)
	rolled(a)
	press(a,{"light":true})
	await film(a,"recoil",[3,7,12])
	await go("hub")
	current_scene.menu = current_scene.Menus.new(current_scene,"dojo")
	current_scene.menu.tab = 5
	await shot("dojo")
	quit()
