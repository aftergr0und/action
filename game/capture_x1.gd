extends "res://capture_ui.gd"
# The great expansion: deep difficulties, high upgrades, the new screens. "-- menus" and so on picks one group.

func rich():
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	for id in P.G.materials: P.give({id:260})
	for boss in P.G.bosses:
		for level in P.G.levels: P.win(boss,level,80.0,2,9,30)
	P.data.records.serin.erase("abyss")
	for id in ["orgon_helm","orgon_armor","orgon_charm","katana_orgon"]:
		P.craft(id)
		for i in 15: P.upgrade(id)
		P.equip(id)
	for id in ["power4","life5","crush3","thunder2","counter4"]:
		P.carve(id)
		P.attach("katana_orgon",id)
	P.data.mastery.katana.level = 33
	P.data.mastery.katana.ranks = [4,2,0,0,5,3,2,1]
	P.data.mastery.katana.active = 0
	P.data.elements = {"fire":7,"bolt":5,"water":3,"holy":1}
	P.data.worn = ["fire","bolt"]
	P.data.new.clear()

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/X1/")
	DirAccess.make_dir_recursive_absolute(path)
	rich()
	var part = OS.get_cmdline_user_args()
	for one in ["menus","result"]:
		if not part or one in part: await call(one)
	quit()

func menus():
	await go("hub")
	current_scene.set_physics_process(false)
	current_scene.f.p.x = 268
	for i in 30: current_scene.walk({})
	await shot("hub")
	for s in [["door",6,4],["door",2,3],["forge",0,3],["anvil",0,0],["altar",4,0],["rack",1,0],["dojo",0,0],["mage",1,0],["bag",0,0],["pause",0,1]]:
		open(s[0],s[1],s[2])
		await shot("%s_%d_%d" % s)
	open("anvil",1,0).confirm()
	await shot("socket")

func result():
	L.boss = 6
	L.level = 4
	L.go = true
	await go("arena")
	var a = current_scene
	a.f.boss.intro = 0
	for i in 60: a.advance_frame({})
	a.f.boss.hp = 0
	a.elapsed = 5200
	a.advance_frame()
	for i in 160: a._physics_process(0)
	await shot("result")
