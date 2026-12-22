extends "res://capture_combo.gd"
# The training ground: every zone, the doll's verdicts, the menus; and the gauntlet and staff changes.

func ground(slot,x):
	P.equip(P.G.weapons.keys()[slot])
	await go("ground")
	var a = current_scene
	a.set_physics_process(false)
	a.f.p.x = x
	run(a,40)
	return a

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/T1/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	await go("hub")
	current_scene.set_physics_process(false)
	current_scene.f.p.x = 122
	run(current_scene,3)
	await shot("door")
	var a = await ground(0,300)
	for n in 5:
		press(a,{"light":true})
		run(a,14)
	await shot("zone1_dummies")
	a = await ground(3,800)
	for n in 6:
		press(a,{"light":true},{"repeat_light":true})
		run(a,9,{"repeat_light":true})
	await shot("zone2_moving")
	a = await ground(0,1180)
	a.f.face = 1
	var R = a.Field
	for item in [[1,"red"],[2,"purple"],[3,"yellow"],[4,"blue"],[5,"green"]]:
		R.kind = item[0]
		a.f.boss.hush()
		a.f.p.x = 1200
		while not a.f.boss.lesson: run(a,1)
		while a.f.boss.lesson.warn>14: run(a,1)
		await shot("doll_"+item[1])
		run(a,60)
	for item in [["parry",3,"perfect"],["parry",11,"normal"],["",0,"fail"]]:
		R.kind = 1
		a.f.boss.hush()
		a.f.p.x = 1200
		while not a.f.boss.lesson: run(a,1)
		while a.f.boss.lesson.warn>item[1]: run(a,1)
		if item[0]: press(a,{item[0]:true})
		run(a,item[1]+8)
		await shot("verdict_"+item[2])
		run(a,60)
	a.opts.boxes = true
	run(a,2)
	await shot("boxes")
	a.opts.boxes = false
	for kind in ["ground","weapons"]:
		a.menu = a.Menus.new(a,kind)
		await shot("menu_"+kind)
	R.kind = 0
	for slot in 9:
		a.wield(slot)
		a.menu = a.Menus.new(a,"moves")
		await shot("moves_"+P.G.weapons.keys()[slot])
	a.menu = null
	a.wield(8)
	a.f.p.x = 296
	a.f.weapon.energy = 100
	run(a,2)
	press(a,{"heavy":true},{"held":true})
	run(a,100,{"held":true})
	while a.f.time%20>=12: run(a,1,{"held":true})
	await shot("gauntlet_short")
	a.wield(7)
	a.f.weapon.energy = 100
	run(a,20)
	press(a,{"down":true,"light":true},{"down":true})
	run(a,6)
	await shot("staff_flow")
	quit()
