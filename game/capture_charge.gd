extends "res://capture_combo.gd"
# The charge gauntlets: jabs, every release, overheat and skills.

# Every tick is drawn, so trails fade as they do in play.
func film(a,id,frames=[4,8,14]):
	for i in 40:
		if a.f.weapon.move==id: break
		a.advance_frame({})
		await process_frame
	if a.f.weapon.move!=id: push_error("no "+id+" but "+a.f.weapon.move)
	var began = a.f.time
	for n in frames.size():
		while a.f.time<began+frames[n]:
			a.advance_frame({})
			await process_frame
		await shot("%s_%d" % [id,n])

func roll(a,n,keys={}):
	var goal = a.f.time+n
	while a.f.time<goal:
		a.advance_frame(keys.duplicate())
		await process_frame

func skill(a,i):
	a.f.build = preload("res://build.gd").new()
	a.f.build.slot = 8
	a.f.build.active = i
	press(a,{"skill":true})

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/Q5/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	var a = await start(8,50)
	for i in 4:
		press(a,{"light":true})
		await film(a,"e"+str(i+1),[2,5])
		idle(a)
	a = await start(8,50)
	press(a,{"heavy":true})
	await film(a,"cuff",[5,9])
	for row in [["piston",100,[5,9,14]],["cannon",200,[8,12,18]],["nova",300,[10,17,21,28]]]:
		a = await start(8,62)
		a.f.weapon.energy = row[1]
		await roll(a,6)
		press(a,{"heavy":true})
		await film(a,row[0],row[2])
	a = await start(8,50)
	a.f.weapon.energy = 100
	a.f.weapon.chain = 3
	a.f.weapon.chain_until = a.f.time+40
	press(a,{"heavy":true})
	await film(a,"jolt",[2,5])
	a = await start(8,60)
	a.f.weapon.energy = 300
	press(a,{"jump":true})
	await roll(a,14)
	press(a,{"heavy":true})
	await film(a,"crater",[3,12,18])
	a = await start(8,50)
	press(a,{"jump":true})
	await roll(a,10)
	press(a,{"light":true})
	await film(a,"flick",[5,10])
	a = await start(8,90)
	a.f.weapon.energy = 300
	for n in 3:
		await roll(a,[60,150,60][n])
		await shot("heat_%d" % n)
	for i in 4:
		a = await start(8,62)
		a.f.weapon.energy = 300 if i in [1,3] else 100
		if i==2: a.f.boss.shoot(a.f.p+Vector2(90,-30),Vector2(-2.4,0),a.f.boss.cfg.beats.fan)
		skill(a,i)
		for n in 4:
			await roll(a,[[6,8,10,60],[8,10,10,12],[8,10,12,14],[10,8,8,12]][i][n])
			await shot("skill%d_%d" % [i,n])
	a = await start(8,200)
	for n in 8:
		await roll(a,3,{"right":true})
		await shot("walk_%d" % n)
	a = await start(8,150)
	await shot("stand")
	a.paused = true
	await shot("pause")
	await go("hub")
	current_scene.menu = current_scene.Menus.new(current_scene,"dojo")
	current_scene.menu.tab = 8
	await shot("dojo")
	quit()
