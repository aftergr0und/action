extends "res://capture_combo.gd"
# The wind archer in motion: six frames a move, framed on the archer, one strip each.

var frames := []

func snap(a,dy=0):
	a.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	var k = image.get_width()/480.0
	var size = Vector2i(roundi(200*k),roundi(150*k))
	var mid = (a.f.p.x+clampf(a.f.b.x-a.f.p.x,-50,50))*k
	frames.append(image.get_region(Rect2i(Vector2i(clampi(roundi(mid)-size.x/2,0,image.get_width()-size.x),image.get_height()-size.y-roundi(dy*k)),size)))

func strip(id):
	var size = frames[0].get_size()
	var sheet = Image.create(size.x*3,size.y*2,false,frames[0].get_format())
	for i in frames.size(): sheet.blit_rect(frames[i],Rect2i(Vector2i.ZERO,size),Vector2i(size.x*(i%3),size.y*(i/3)))
	sheet.save_png(path+id+".png")
	frames.clear()

func roll_(a,n,keys={},every=3):
	for i in n:
		var goal = a.f.time+every
		while a.f.time<goal:
			a.advance_frame(keys.duplicate())
			a.queue_redraw()
			await process_frame
		await snap(a,20)

func quiet(a,n,keys={}):
	var goal = a.f.time+n
	while a.f.time<goal:
		a.advance_frame(keys.duplicate())
		a.queue_redraw()
		await process_frame

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/Q1/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	var a
	a = await start(3,130)
	await roll_(a,6,{"repeat_light":true,"left":true},5)
	strip("run_shot")
	a = await start(3,110)
	press(a,{"dodge":true},{"left":true})
	press(a,{"light":true})
	await roll_(a,4,{"left":true},3)
	press(a,{"heavy":true})
	await roll_(a,2,{},4)
	strip("backflip")
	a = await start(3,44)
	press(a,{"heavy":true})
	await roll_(a,6,{},4)
	strip("kick_pointblank")
	a = await start(3,130)
	press(a,{"heavy":true})
	await roll_(a,3,{"held":true,"left":true},12)
	await roll_(a,3,{"left":true},2)
	strip("walk_draw")
	a = await start(3,130)
	press(a,{"jump":true})
	await quiet(a,9)
	press(a,{"heavy":true})
	await roll_(a,2,{"held":true,"right":true},12)
	await roll_(a,4,{},3)
	strip("air_draw")
	a = await start(3,90)
	press(a,{"jump":true})
	await quiet(a,10)
	press(a,{"light":true})
	await roll_(a,6,{"repeat_light":true},4)
	strip("air_shots")
	a = await start(3,70)
	press(a,{"dodge":true},{"left":true})
	await quiet(a,int(a.f.cfg.roll))
	press(a,{"heavy":true})
	await roll_(a,6,{},7)
	strip("somersault")
	a = await start(3,100)
	a.f.weapon.evaded(a.f)
	a.f.events.append("evade")
	await roll_(a,6,{"repeat_light":true,"left":true},4)
	strip("slow_time")
	a = await start(3,150)
	a.f.weapon.energy = 100
	await roll_(a,3,{"repeat_light":true,"right":true},5)
	press(a,{"heavy":true})
	await roll_(a,3,{"left":true},3)
	strip("gale")
	for i in 4:
		a = await start(3,90)
		a.f.weapon.skill(a.f,i)
		await roll_(a,6,{"repeat_light":true} if i==1 else {},[10,9,7,6][i])
		if i==1:
			frames.resize(3)
			await quiet(a,40,{"repeat_light":true})
			a.f.weapon.branded_until = a.f.time+1
			await roll_(a,3,{},4)
		strip("skill_%d_%s" % [i,a.f.weapon.config.skills[i]])
	quit()
