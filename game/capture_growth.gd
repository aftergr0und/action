extends "res://capture_m4.gd"
# The practice hall, the mage and every element in a fight.

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/B2/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	P.win("garon","easy",80.0,2,9,30)
	P.give({"steel":60,"garon1":20})
	for i in 5: P.train("katana","normal",true,"A",1.0)
	for i in [0,0,4,4,5,1]: P.learn("katana",i)
	P.data.elements = {"fire":2,"bolt":1,"water":3,"holy":1}
	P.data.worn = ["fire","bolt"]
	await go("hub")
	current_scene.f.p.x = 270
	for i in 30: current_scene.walk({})
	await shot("hub")
	for x in [150,300]:
		current_scene.f.p.x = x+14
		current_scene.f.face = -1
		for i in 10: current_scene.walk({})
		await shot("hub_%d" % x)
	for kind in ["dojo","mage"]:
		current_scene.menu = current_scene.Menus.new(current_scene,kind)
		await shot(kind)
		if kind=="dojo":
			current_scene.menu.row = 4
			await shot("dojo_attack")
	var m = current_scene.menu
	for i in 4:
		m.gift = {"id":["water","wind","bolt","holy"][i],"level":[1,2,1,1][i]}
		for age in ([18,60] if i==0 else [60]):
			m.gift_at = current_scene.f.time-age
			await shot("grant_%d_%d" % [i,age])
	m.gift = {}
	m.tab = 1
	await shot("mage_worn")
	L.boss = 0
	L.level = 1
	L.go = true
	for id in P.E.kinds:
		P.data.worn = [id,""]
		await go("arena")
		var a = current_scene
		a.f.boss.intro = 0
		a.f.boss.gap = 300
		a.f.p.x = a.f.b.x-110
		for i in 12: a.advance_frame({})
		a.pending = {"element1":true}
		for i in 26:
			a.advance_frame({})
			if i in [3,9,18]: await shot("cast_%s_%d" % [id,i])
	a_result()

func a_result():
	var a = current_scene
	a.f.boss.hp = 0
	a.elapsed = 5200
	a.advance_frame()
	for i in 160: a._physics_process(0)
	await shot("result")
	quit()
