extends "res://capture_combo.gd"
# All weapon and elemental skills: gathering, climax, and what is left a moment later.

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/%s/" % (OS.get_environment("OUT") if OS.get_environment("OUT") else "B5"))
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	P.data.elements = {"fire":1,"water":1,"poison":1,"wind":1,"bolt":1,"ice":1,"holy":1}
	for type in P.data.mastery: P.data.mastery[type].ranks = [1,1,1,1,0,0,0,0]
	var only = OS.get_environment("ONLY")
	for id in range(0,P.G.weapons.size()*4):
		if only and str(id) not in only.split(","): continue
		P.data.mastery[P.G.weapons.keys()[id/4]].active = id%4
		var a = await start(id/4,[120,170,50,60,90,90,80,170,70,60,90,110,170,190,190,170,120,60,130,70,60,130,110,100,60,45,50,60,55,65,110,50,70,65,64,58][id])
		a.f.aim = a.f.b
		a.f.weapon.energy = 100 if id/4 in [2,4,6] else 3
		if id/4==7: a.f.weapon.set_stance(maxi(0,int(a.f.weapon.config.skill_stance[id%4])))
		if id==2:
			press(a,{"jump":true})
			run(a,16)
		press(a,{"skill":true})
		await stages(a,"s%02d" % id)
	for id in P.E.kinds:
		if only and id not in only.split(","): continue
		P.data.worn = [id,""]
		var a = await start(0,120)
		press(a,{"element1":true})
		await stages(a,"e_"+id)
	quit()

func stages(a,name_):
	for i in 5: a.advance_frame({})
	await shot(name_+"_0")
	for i in 400:
		if a.art.blows.any(func(s): return s.last): break
		if name_=="s13" and i==56: a.pending = {"skill":true}
		a.advance_frame({})
	if not a.art.blows.any(func(s): return s.last): push_error("no climax "+name_)
	for i in 3: a.advance_frame({})
	await shot(name_+"_1")
	for i in 14: a.advance_frame({})
	await shot(name_+"_2")
	for i in 15: a.advance_frame({})
	await shot(name_+"_3")
