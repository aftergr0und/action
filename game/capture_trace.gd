extends "res://capture_t1.gd"
# The pressed keys and their attacks in the corner: boss fight, first fight, training ground, settings.

func string(a,list,held={}):
	for key in list:
		press(a,{key:true}.merged(held),held)
		var left = 80
		while a.f.weapon.move and left:
			left -= 1
			run(a,1,held)

func fight(slot,boss):
	P.equip(P.G.weapons.keys()[slot])
	L.boss = boss
	L.level = 1
	L.go = true
	await go("arena")
	var a = current_scene
	a.set_physics_process(false)
	a.f.boss.intro = 0
	a.f.boss.gap = 400
	a.f.p.x = a.f.b.x-50
	run(a,20)
	return a

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/U4/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	var a = await fight(0,0)
	string(a,["light","light"])
	press(a,{"heavy":true})
	run(a,8)
	await shot("first_fight")
	P.win("garon","normal",95.0,4,9,30)
	for boss in 10:
		a = await fight([0,1,2,3,4,5,6,7,8,0][boss],boss)
		string(a,["light","light","light"])
		press(a,{"dodge":true})
		run(a,int(a.f.cfg.roll)+2)
		press(a,{"light":true})
		run(a,26)
		press(a,{"heavy":true},{"held":true})
		run(a,34,{"held":true})
		press(a,{},{})
		run(a,6)
		await shot("boss_%d" % boss)
	a = await ground(7,1180)
	string(a,["light"],{"down":true})
	a.trace.clicked = {"light":true}
	press(a,{"light":true})
	run(a,8)
	await shot("ground")
	a.menu = a.Menus.new(a,"settings")
	a.menu.row = 5
	await shot("settings")
	quit()
