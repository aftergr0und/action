extends "res://capture_m4.gd"
# The newer bosses: rest, phase change, third phase, opening, fall; then their gear and doors. BOSS=3|4

func capture():
	var n = int(OS.get_environment("BOSS"))
	var id = P.G.bosses[n]
	path = ProjectSettings.globalize_path("res://../docs/reports/media/N%d/" % (n+1))
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	for boss in P.G.bosses.slice(0,n+1):
		P.win(boss,"easy",80.0,2,9,30)
		P.win(boss,"normal",115.0,4,9,30)
	P.give({"steel":90,id+"1":60,id+"2":30,id+"3":9})
	for part in ["helm","armor","charm"]:
		P.craft(id+"_"+part)
		P.equip(id+"_"+part)
	P.craft("katana_"+id)
	P.equip("katana_"+id)
	await go("hub")
	current_scene.f.p.x = 100
	for i in 30: current_scene.walk({})
	await shot("hub")
	for s in [["door",n,1],["forge",0,P.G.weapons.size()*(n+1)],["forge",1,n*3],["altar",1,n*2]]:
		var m = current_scene.Menus.new(current_scene,s[0])
		m.tab = s[1]
		m.row = s[2]
		current_scene.menu = m
		await shot(s[0]+str(s[1]))
	L.boss = n
	L.level = 2
	L.go = true
	await go("arena")
	var a = current_scene
	var g = a.f.boss
	a.f.immune_until = 999999
	for i in 20: a.advance_frame({})
	await shot("salute")
	g.intro = 0
	a.f.p.x = g.pos.x-90
	g.gap = 60
	for i in 30: a.advance_frame({})
	await shot("rest")
	for p in 2:
		g.hp = g.cfg.hp*[0.6,0.25][p]
		for i in 50: a.advance_frame({})
		await shot("roar%d" % (p+2))
		while g.roar: a.advance_frame({})
	for item in g.cfg.patterns.filter(func(x): return x.phase==3):
		g.reset_attack(a.f)
		g.zones.clear()
		g.shots.clear()
		g.gap = 0
		g.index = 0
		g.pattern = item.duplicate()
		var was = ""
		var k = 0
		for i in 900:
			if g.pattern.is_empty(): break
			a.advance_frame({})
			var key = g.id+str(g.warn>0)
			if g.id and (g.warn==g.duration/2 or g.active==2) and key!=was:
				was = key
				await shot("p3_%d_%02d_%s" % [g.cfg.patterns.find(item),k,g.id])
				k += 1
	g.buildup(a.f,9999)
	for i in 60: a.advance_frame({})
	await shot("stun")
	a.pending = {"light":true}
	for i in 14:
		a.advance_frame({})
		if i in [5,8,11]: await shot("core%d" % i)
	g.hp = 0
	a.advance_frame()
	for k in 3:
		for i in 24: a._physics_process(0)
		await shot("fall%d" % k)
	quit()
