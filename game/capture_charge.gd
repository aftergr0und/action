extends "res://capture_combo.gd"

func frame(a,strip,col,row):
	a.queue_redraw()
	a.overlay.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.resize(480,270,Image.INTERPOLATE_NEAREST)
	var dest = Vector2i(col*128,row*136)
	var origin = Vector2i(a.f.p)-Vector2i(64,80)
	strip.blit_rect(image,Rect2i(origin,Vector2i(128,96)),dest+Vector2i(0,40))
	strip.blit_rect(image,Rect2i(0,0,81,36),dest+Vector2i(23,0))

func save_strip(strip,name_):
	strip.resize(strip.get_width()*4,strip.get_height()*4,Image.INTERPOLATE_NEAREST)
	var error = strip.save_png(path+name_+".png")
	assert(error==OK)

func capture():
	path = ProjectSettings.globalize_path("res://../docs/reports/media/W2/")
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	for direction in [1,-1]:
		await strips(direction)
	quit()

func stage(distance,direction):
	var a = await start(8,distance)
	a.f.p.x = 240-direction*distance/2
	a.f.face = direction
	a.f.b.x = a.f.p.x+direction*distance
	a.f.boss.face = -direction
	return a

func strips(direction):
	var suffix = "" if direction==1 else "_left"
	var strip = Image.create(128*4,136*3,false,Image.FORMAT_RGB8)
	for col in 4:
		var a = await stage(85,direction)
		press(a,{"heavy":true},{"held":true})
		run(a,int(a.f.weapon.config.charge[col])-1,{"held":true})
		await frame(a,strip,col,0)
		run(a,1)
		run(a,int(a.f.weapon.stats.wind)-2)
		await frame(a,strip,col,1)
		run(a,4)
		await frame(a,strip,col,2)
	save_strip(strip,"charge"+suffix)
	for group in 2:
		strip = Image.create(128*(4+2*group),136*3,false,Image.FORMAT_RGB8)
		for col in 4+2*group:
			var a = await stage(115,direction)
			if col==5:
				press(a,{"heavy":true},{"held":true})
				run(a,53,{"held":true})
				await frame(a,strip,col,0)
				press(a,{"light":true})
				run(a,3)
				await frame(a,strip,col,1)
				idle(a)
				press(a,{"heavy":true},{"held":true})
				run(a,9,{"held":true})
				await frame(a,strip,col,2)
				continue
			if group==0:
				for i in col:
					press(a,{"light":true})
					idle(a)
				press(a,{"light":true})
			else:
				if col in [1,2]:
					press(a,{"jump":true})
					run(a,10)
				if col==3:
					press(a,{"dodge":true,"right" if direction>0 else "left":true})
					run(a,a.f.cfg.roll-1)
				press(a,[{"light":true,"right" if direction>0 else "left":true},{"light":true},{"heavy":true},{"light":true},{"heavy":true}][col])
			print(a.f.weapon.move)
			await frame(a,strip,col,0)
			run(a,int(a.f.weapon.stats.wind))
			await frame(a,strip,col,1)
			run(a,4)
			await frame(a,strip,col,2)
		save_strip(strip,("moves" if group else "string")+suffix)
