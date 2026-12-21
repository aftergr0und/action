extends "res://capture_combo.gd"
# Each column is one stance. Time runs down the page, with the rig facing both ways.
const CELL = Vector2i(156,128)
const NAMES = ["heaven","earth","human"]
var strip: Image

func sheet(cols,rows):
	strip = Image.create(CELL.x*cols*2,CELL.y*rows,false,Image.FORMAT_RGBA8)
	strip.fill(Color("1a1824"))

func frame(a,col,row):
	a.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var at = Vector2i((a.f.p*a.scale+a.position).round())-Vector2i(78,110)
	var pic = root.get_texture().get_image().get_region(Rect2i(at,CELL))
	pic.convert(Image.FORMAT_RGBA8)
	for side in 2:
		strip.blit_rect(pic,Rect2i(Vector2i.ONE,CELL-Vector2i(2,2)),CELL*Vector2i(col*2+side,row)+Vector2i.ONE)
		pic.flip_x()

func save_strip(id):
	strip.resize(strip.get_width()*4,strip.get_height()*4,Image.INTERPOLATE_NEAREST)
	var err = strip.save_png(path+id+".png")
	assert(err==OK)

func sample(a,col,times,keys={},row=0):
	var began = a.f.time
	for i in times.size():
		while a.f.time<began+times[i]:
			a.advance_frame(keys.duplicate())
			await process_frame
		await frame(a,col,row+i)

func scene(i):
	var a = await start(7,200)
	a.f.weapon.set_stance(i)
	run(a,10)
	return a

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/W1/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "res://.godot/capture_w1.json"
	S.path = "res://.godot/settings_w1.json"
	P.data = P.fresh()
	sheet(3,8)
	for i in 3:
		var a = await scene(i)
		await sample(a,i,[0,4,8,12])
		await sample(a,i,[3,9,16,22],{"right":true},4)
		if i==2: await shot("hud")
	save_strip("stances")
	for i in 3:
		var a = await scene(i)
		var series = a.f.weapon.LIGHTS[i]
		sheet(1,series.size()*3)
		for j in series.size():
			press(a,{"light":true})
			var wind = a.f.weapon.stats.wind
			await sample(a,0,[wind-2,wind,wind+2],{},j*3)
			idle(a)
		save_strip(NAMES[i]+"_J")
		a = await scene(i)
		sheet(1,9)
		if i==0:
			press(a,{"heavy":true})
			await sample(a,0,[0,4,8,12,16,19,22,25,28])
		elif i==1:
			for j in 3:
				press(a,{"heavy":true})
				while a.f.weapon.move!="v"+str(j+1): run(a,1)
				await sample(a,0,[2,7,10],{},j*3)
		else:
			press(a,{"heavy":true,"held":true})
			await sample(a,0,[2,5,7,9,12],{"held":true})
			await sample(a,0,[2,5,8,13],{},5)
		save_strip(NAMES[i]+"_K")
		sheet(2,6)
		for reverse in 2:
			a = await scene(i)
			await frame(a,reverse,0)
			press(a,{"down":true,"heavy" if reverse else "light":true})
			await sample(a,reverse,[0,2,4,6,7],{},1)
		save_strip(NAMES[i]+"_switch")
	var final = await scene(0)
	final.paused = true
	await shot("controls")
	final.paused = false
	final.f.weapon.energy = 100
	await shot("flow")
	press(final,{"skill":true})
	sheet(1,9)
	await sample(final,0,[6,10,17,46,50,57,86,90,97])
	save_strip("dance")
	quit()
