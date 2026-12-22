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
	P.data.tower.best = 12
	P.data.hunter = {"level":14,"xp":60,"ranks":[5,2,4,0]}
	P.temper("katana_orgon",0,0)
	P.temper("katana_orgon",1,1)
	P.temper("orgon_helm",0,0)
	P.data.relics = {"flask":2,"giant":3,"boots":1,"grail":1,"eye":2,"hourglass":1}
	P.data.charmed = ["giant","eye"]
	P.data.tally = {"wins":23,"parries":120,"dodges":88,"gimmicks":4,"flawless":1}
	seed(5)

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/X3/")
	DirAccess.make_dir_recursive_absolute(path)
	rich()
	var part = OS.get_cmdline_user_args()
	for one in ["menus","result","bosses","buffs","schools"]:
		if not part or one in part: await call(one)
	quit()

func menus():
	await go("hub")
	current_scene.set_physics_process(false)
	current_scene.f.p.x = 268
	for i in 30: current_scene.walk({})
	await shot("hub")
	current_scene.f.p.x = 540
	for i in 30: current_scene.walk({})
	await shot("hub_east")
	for s in [["door",6,4],["door",2,3],["forge",0,3],["anvil",0,0],["altar",4,0],["rack",1,0],["dojo",0,0],["mage",1,0],["bag",0,0],["pause",0,1],["tower",0,11],["tower",0,29],["board",0,0],["board",1,0],["rack",5,0],["door",9,4],["door",2,1],["anvil",2,1],["anvil",1,0],["altar",2,0],["altar",3,3],["mage",2,4],["dojo",9,0],["dojo",9,2]]:
		open(s[0],s[1],s[2])
		await shot("%s_%d_%d" % s)
	open("anvil",1,0).confirm()
	await shot("socket")

func schools():
	P.follow("katana",0)
	await go("hub")
	current_scene.set_physics_process(false)
	for tab in 9:
		open("dojo",tab,tab%3)
		current_scene.menu.schooling = true
		await shot("school_%d" % tab)
	open("dojo",0,3)
	current_scene.menu.schooling = false
	await shot("tree")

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

# Everything that can burn on the hero's side at once.
func buffs():
	P.follow("katana",0)
	L.boss = 0
	L.level = 3
	L.go = true
	await go("arena")
	var a = current_scene
	a.set_physics_process(false)
	a.f.boss.intro = 0
	for i in 20: a.advance_frame({})
	a.f.gear.merge({"streak":0.03,"aegis":1},true)
	a.f.surge_until = a.f.time+200
	a.f.feast_until = a.f.time+400
	a.f.flawless = 3
	a.f.school.event(a.f,"perfect")
	a.f.school.event(a.f,"perfect")
	await shot("buffs")

# One moment of a beat: ticks before the blow, or after it when negative.
func moment(boss,beat,when,name_,x=170.0,phase=1):
	L.boss = boss
	L.level = 2
	L.go = true
	await go("arena")
	var a = current_scene
	a.set_physics_process(false)
	var g = a.f.boss
	g.intro = 0
	g.phase = phase
	g.phases = []
	a.f.p.x = x
	if when==null:
		for i in 50: a.advance_frame({})
	else:
		g.pattern = {"name":"?","phase":1,"weight":1,"gap":40,"beats":[beat]}
		for i in 400:
			a.f.hp = a.f.max_hp
			if when>=0 and g.id==beat and g.warn==when or when<0 and g.id==beat and not g.warn and g.active>=-when: break
			a.advance_frame({})
	await shot(name_)

func bosses():
	for m in [[7,"claw",null],[7,"dive",10],[7,"breath",-6],[7,"blizzard",30],[7,"icicles",-30],
			[8,"staff",null],[8,"chart",24],[8,"well",10],[8,"planets",-30],[8,"meteor",12],
			[9,"cut",null],[9,"echo",-60],[9,"garon",14],[9,"orgon",20],[9,"iella",12],[9,"serin",10],[9,"volkar",-24],[9,"draw",-3],[9,"cleave",-2]]:
		await moment(m[0],m[1],m[2],"%s_%s" % [P.G.bosses[m[0]],m[1] if m[2]!=null else "stage"])
