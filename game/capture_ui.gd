extends "res://capture_m4.gd"
# Every menu screen, with the states that are hardest to fit.

func open(kind,tab=0,row=0):
	var m = current_scene.Menus.new(current_scene,kind)
	m.tab = tab
	m.row = row
	current_scene.menu = m
	return m

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/B3/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	P.win("garon","easy",80.0,2,9,30)
	P.win("garon","normal",95.0,4,9,30)
	P.give({"steel":70,"garon1":66,"garon2":12,"iella1":9,"iella2":4})
	for id in ["garon_helm","garon_armor","iella_charm"]: P.craft(id)
	for i in 5: P.upgrade("garon_helm")
	P.equip("garon_helm")
	P.equip("garon_armor")
	P.carve("counter1")
	P.carve("life1")
	P.attach("garon_helm","counter1")
	for i in 5: P.train("katana","normal",true,"A",1.0)
	for i in [0,0,4,4,5,1]: P.learn("katana",i)
	P.data.elements = {"fire":2,"bolt":1,"water":3,"holy":1}
	P.data.worn = ["fire","bolt"]
	await go("title")
	await shot("title")
	await go("hub")
	current_scene.f.p.x = 100
	for i in 30: current_scene.walk({})
	await shot("hub")
	for s in [["door",0,2],["door",1,0],["door",2,0],["forge",0,1],["forge",1,5],["forge",1,6],["anvil",0,1],["anvil",0,0],["anvil",1,1],["altar",0,0],["altar",2,3],["rack",0,1],["rack",1,0],["rack",3,0],["dojo",0,0],["dojo",0,5],["dojo",3,7],["mage",0,0],["mage",1,4],["mage",1,0],["settings",0,0],["settings",0,14],["pause",0,0]]:
		open(s[0],s[1],s[2])
		await shot("%s_%d_%d" % s)
	var m = open("anvil",1,1)
	m.confirm()
	await shot("socket")
	m = open("dojo",0,4)
	m.flash_node = 4
	m.flash_at = current_scene.f.time-9
	await shot("unlock")
	L.boss = 0
	L.level = 1
	L.go = true
	await go("arena")
	var a = current_scene
	a.f.boss.intro = 0
	a.pending = {"element1":true}
	for i in 60: a.advance_frame({})
	await shot("fight")
	a.f.boss.hp = 0
	a.elapsed = 5200
	a.advance_frame()
	for i in 120: a._physics_process(0)
	await shot("result")
	quit()
