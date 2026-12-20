extends "res://capture_combo.gd"
# The staff: swings, planted kicks, vault, perch, deflection, flow and skills.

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
	a.f.build.slot = 7
	a.f.build.active = i
	press(a,{"skill":true})

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/Q4/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	var a = await start(7,58)
	for i in 4:
		press(a,{"light":true})
		await film(a,"t"+str(i+1),[2,6,10] if i<3 else [4,12,18])
		idle(a)
	a = await start(7,58)
	press(a,{"heavy":true})
	await film(a,"v1",[5,8,12])
	press(a,{"heavy":true})
	await film(a,"v2",[4,7,11])
	press(a,{"heavy":true})
	await film(a,"v3",[6,9,14])
	a = await start(7,80)
	press(a,{"heavy":true,"right":true})
	await film(a,"vault",[4,14,28])
	await film(a,"alight",[1,4,10])
	a = await start(7,58)
	press(a,{"heavy":true})
	run(a,9)
	press(a,{"jump":true})
	await film(a,"perch",[4,12])
	press(a,{"light":true})
	await film(a,"heel",[2,6,12])
	press(a,{"light":true})
	await film(a,"spring",[4,8])
	a = await start(7,58)
	parried(a)
	press(a,{"light":true})
	await film(a,"trip",[3,6,12])
	press(a,{"light":true})
	await film(a,"fell",[6,10,16])
	a = await start(7,50)
	press(a,{"jump":true})
	run(a,10)
	press(a,{"light":true})
	await film(a,"halo",[5,12])
	a = await start(7,110)
	for i in 5: a.f.boss.shoot(a.f.p+Vector2(70+i*14,-46+i*9),Vector2(-2.4,0),a.f.boss.cfg.beats.fan)
	press(a,{"light":true},{"repeat_light":true})
	for n in 3:
		await roll(a,[22,8,10][n],{"repeat_light":true})
		await shot("ward_%d" % n)
	for i in 4:
		a = await start(7,62)
		if i==0: a.f.weapon.energy = 100
		skill(a,i)
		for n in 4:
			await roll(a,[[10,12,14,14],[10,16,14,10],[10,8,16,18],[10,12,16,16]][i][n])
			await shot("skill%d_%d" % [i,n])
	a = await start(7,200)
	for n in 8:
		await roll(a,3,{"right":true})
		await shot("walk_%d" % n)
	a = await start(7,150)
	a.paused = true
	await shot("pause")
	await go("hub")
	current_scene.menu = current_scene.Menus.new(current_scene,"dojo")
	current_scene.menu.tab = 7
	await shot("dojo")
	quit()
