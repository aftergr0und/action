extends "res://capture_combo.gd"
# The greatsword's moves, three frames each.

func hold(a,n):
	press(a,{"heavy":true},{"held":true})
	run(a,n-1,{"held":true})
	a.advance_frame({})

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/N1/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	var a = await start(4,60)
	press(a,{"light":true})
	await film(a,"g1",[9,14,19])
	press(a,{"light":true})
	await film(a,"g2",[9,14,19])
	a = await start(4,110)
	press(a,{"heavy":true},{"held":true})
	for n in 3:
		run(a,[34,36,44][n],{"held":true})
		await shot("charge_%d" % n)
	for row in [[34,"slash1"],[70,"slash2"],[112,"slash3"]]:
		a = await start(4,70)
		hold(a,row[0])
		await film(a,row[1],[3,7,14])
		if row[1]=="slash3":
			while a.f.weapon.move=="slash3": press(a,{"light":true})
			await film(a,"backcut",[2,5,9])
	a = await start(4,70)
	hold(a,34)
	for n in 2:
		while a.f.weapon.move: press(a,{"heavy":true},{"held":true})
		while a.f.time-a.f.weapon.charge_at<a.f.weapon.config.charge[n+1]: run(a,1,{"held":true})
		run(a,1)
	await film(a,"apex",[4,8,16])
	a = await start(4,90)
	a.f.weapon.energy = 100
	hold(a,112)
	await film(a,"awake",[5,9,17])
	a = await start(4,170)
	press(a,{"heavy":true},{"held":true})
	run(a,40,{"held":true})
	press(a,{"dodge":true},{"held":true})
	for n in 3:
		run(a,[3,4,4][n],{"held":true})
		await shot("ram_%d" % n)
	a = await start(4,55)
	for i in 2:
		press(a,{"light":true})
		idle(a)
	press(a,{"heavy":true})
	await film(a,"rise",[6,10,18])
	while a.f.weapon.move=="rise": a.advance_frame({})
	press(a,{"heavy":true})
	await film(a,"cleave",[4,9,14])
	a = await start(4,110)
	rolled(a)
	a.f.weapon.evaded(a.f)
	press(a,{"heavy":true})
	await film(a,"quick",[3,6,10])
	await go("hub")
	current_scene.menu = current_scene.Menus.new(current_scene,"dojo")
	current_scene.menu.tab = 4
	await shot("dojo")
	current_scene.menu = current_scene.Menus.new(current_scene,"rack")
	current_scene.menu.row = 4
	await shot("rack")
	current_scene.menu = current_scene.Menus.new(current_scene,"forge")
	await shot("forge")
	quit()
