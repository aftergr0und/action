extends "res://capture_combo.gd"
# Contact sheets of the links: one row each, five moments. SLOT picks the weapon, OUT the folder.

const School = preload("res://schools.gd")
const Links = preload("res://links.gd")

func capture():
	path = OS.get_environment("OUT")+"/"
	DirAccess.make_dir_recursive_absolute(path)
	P.path = "user://capture.json"
	S.path = "user://capture_settings.json"
	P.data = P.fresh()
	var slot = int(OS.get_environment("SLOT"))
	var type = P.G.weapons.keys()[slot]
	var list = Links.basics(type).map(func(x): return [-1,x])
	for index in 3: for one in Links.D[type].schools[index]: list.append([index,one])
	var sheet = Image.create(260*5,150*list.size(),false,Image.FORMAT_RGB8)
	for n in list.size():
		var one = list[n][1]
		var a = await start(slot,52)
		if list[n][0]>=0: School.new(type,list[n][0],40).apply(a.f)
		var w = a.f.weapon
		if slot==7: w.set_stance(2 if one.id in ["t_reach","t_hurl"] else 1 if one.id in ["t_wheel","t_axe"] else 0)
		if one.get("air",false):
			a.f.grounded = false
			a.f.p.y -= 60
		if one.id=="b_stomp": a.f.p.x = a.f.b.x-90
		w.links.begin(a.f,one.id)
		var s = w.stats
		var total = int(s.wind+s.active+s.end)
		var marks = [int(s.wind)-1,int(s.wind)+2,int(s.wind+s.active*0.6)+1,int(s.wind+s.active)+3,int(s.wind+s.active+s.end*0.6)]
		var at = 0
		for i in 300:
			a.advance_frame({})
			if a.freeze: continue
			var fits = w.age>=marks[at] and (at==0 or w.age>=s.wind+1 or not one["do"].has("fall"))
			if fits or w.move!=one.id:
				current_scene.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				var img = root.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				if img.get_width()!=480: img.resize(480,270,Image.INTERPOLATE_NEAREST)
				var left = clampi(int(a.f.b.x)-160,0,220)
				sheet.blit_rect(img,Rect2i(left,98,260,150),Vector2i(260*at,150*n))
				at += 1
				if at>=5: break
	sheet.save_png(path+type+".png")
	quit()
