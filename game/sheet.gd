extends SceneTree
# Enlarged body sheets for review: godot --headless --path game --script sheet.gd -- <output folder>

const Pose = preload("res://poses.gd")
const Motion = preload("res://weapon_motion.gd")
const Fight = preload("res://fight.gd")
const ZOOM = 4

func cell(rig,size):
	var crop = rig.page.get_region(Rect2i(Vector2i(rig.ORIGIN)-Vector2i(size.x/2,size.y-6),size))
	var back = Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
	back.fill(Color("a9bccd"))
	back.fill_rect(Rect2i(0,size.y-6,size.x,6),Color("625565"))
	back.blend_rect(crop,Rect2i(Vector2i.ZERO,size),Vector2i.ZERO)
	return back

func save(path,cells,columns):
	var size = cells[0].get_size()
	var rows = ceili(cells.size()/float(columns))
	var out = Image.create(size.x*columns,size.y*rows,false,Image.FORMAT_RGBA8)
	for i in cells.size():
		out.blit_rect(cells[i],Rect2i(Vector2i.ZERO,size),Vector2i(i%columns*size.x,i/columns*size.y))
	for left in 2:
		if left:
			for i in cells.size():
				cells[i].flip_x()
				out.blit_rect(cells[i],Rect2i(Vector2i.ZERO,size),Vector2i(i%columns*size.x,i/columns*size.y))
		var big = out.duplicate()
		big.resize(out.get_width()*ZOOM,out.get_height()*ZOOM,Image.INTERPOLATE_NEAREST)
		big.save_png(path.replace(".png","_left.png") if left else path)

func _init():
	var folder = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	var f = Fight.new()
	f.boss.intro = 0
	var use = {"rig":f.weapon.create_rig()}
	var cells = []
	var add = func(p,spin=0.0,sheathed=false):
		var rig = use.rig
		rig.bake(p,cells.size()*5,spin,false,false,sheathed)
		cells.append(cell(rig,Vector2i(96,78)))
	add.call(Pose.hero(f,false,0,0,false))
	for i in 8:
		f.time = i*4
		add.call(Pose.hero(f,true,0,0,false))
	f.time = 100
	for id in ["j1","j2","j3","upper","counter","charged"]:
		for k in 2:
			f.weapon.move = id
			f.weapon.stats = f.weapon.config.moves[id]
			f.weapon.age = f.weapon.stats.wind if k==0 else f.weapon.stats.wind+f.weapon.stats.active
			add.call(Pose.hero(f,false,0,0,false),0.0,f.weapon.sheathed())
	f.weapon.move = ""
	add.call(Pose.hero(f,false,0,0,true))
	f.grounded = false
	f.vy = -200
	add.call(Pose.hero(f,false,0,0,false))
	f.vy = 200
	add.call(Pose.hero(f,false,0,0,false))
	f.grounded = true
	f.roll_at = 94
	add.call(Pose.hero(f,false,0,0,false))
	f.roll_at = -1000
	add.call(Pose.hero(f,false,0,12,false))
	add.call(Pose.hero(f,false,4,0,false))
	add.call(Pose.hero(f,false,8,0,false))
	save(folder+"/katana.png",cells,7)
	cells.clear()
	use.rig = f.boss.create_rig()
	var knight = func(p):
		var rig = use.rig
		rig.bake(p,cells.size()*5,0,false,false)
		cells.append(cell(rig,Vector2i(150,112)))
	knight.call(Pose.KNIGHT)
	for i in 4:
		knight.call(Pose.walk(i*8,true,Pose.KNIGHT))
	for id in Pose.BEATS:
		for p in Pose.BEATS[id]:
			knight.call(p)
	knight.call([13,9,13,7,11,7,13,12,0,-14,0])
	knight.call(Pose.fall(Pose.KNIGHT,8))
	save(folder+"/garon.png",cells,5)
	cells.clear()
	for kind in preload("res://profile.gd").G.bosses:
		for slot in preload("res://loadout.gd").TYPES.size():
			var id = preload("res://profile.gd").G.weapons.keys()[slot]
			var w = preload("res://loadout.gd").TYPES[slot].new()
			use.rig = w.create_rig()
			use.rig.wear = {"weapon":id+"_"+kind,"helm":kind+"_helm","armor":kind+"_armor","charm":kind+"_charm"}
			use.rig.bake(Motion.READY.get(id,preload("res://poses.gd").REST),0,0,false,false)
			cells.append(cell(use.rig,Vector2i(100,100)))
	save(folder+"/gear.png",cells,preload("res://loadout.gd").TYPES.size())
	for type in preload("res://loadout.gd").TYPES.slice(4):
		cells.clear()
		use.rig = type.new().create_rig()
		var all = type.get_script_constant_map()
		for i in 5: add.call(Pose.walk(i*8,i>0,all.READY))
		for p in all.get("LIFT",[])+["RAM","HANG","FLY","WEAVE"].filter(func(x): return all.has(x)).map(func(x): return all[x]): add.call(p)
		for pair in all.PAIRS.values():
			for p in pair: add.call(p)
		save(folder+"/"+type.resource_path.get_file().get_basename()+".png",cells,7)
	for kind in 3:
		cells.clear()
		var g = [preload("res://iella.gd"),preload("res://volkar.gd"),preload("res://serin.gd")][kind].new("hard")
		g.intro = 0
		use.rig = g.create_rig()
		var snap = func(moving,death):
			use.rig.bake(g.pose(f,moving,death),0,0,false,false)
			cells.append(cell(use.rig,Vector2i(170,120) if kind==1 else Vector2i(110,110)))
		for t in [0,30]:
			f.time = t
			snap.call(false,0)
		for t in 4:
			f.time = t*5
			snap.call(true,0)
		for id in g.cfg.beats:
			if id in ["spark","oath"]:
				continue
			g.id = id
			g.beat = g.cfg.beats[id]
			g.duration = 30
			for w in [12,0]:
				g.warn = w
				snap.call(false,0)
		g.id = ""
		g.stun = 9
		snap.call(false,0)
		g.stun = 0
		g.roar = 9
		snap.call(false,0)
		g.roar = 0
		if kind==1:
			g.panting = true
			snap.call(false,0)
		for d in [4,8]:
			snap.call(false,d)
		save(folder+["/iella.png","/volkar.png","/serin.png"][kind],cells,6 if kind else 7)
	for id in Motion.READY:
		cells.clear()
		use.rig = preload("res://equipment.gd").new(id)
		add.call(Motion.READY[id])
		for i in 4:
			add.call(Pose.walk(i*8,true,Motion.READY[id]))
		if id=="hammer":
			for p in Motion.LIFT:
				add.call(p)
		if id=="bow":
			for k in Motion.SHOTS:
				add.call(Motion.SHOTS[k])
		for k in Motion.PAIRS:
			var mine = k in ["h1","h2","drop","quake"] if id=="hammer" else k not in ["h1","h2","drop","quake"]
			if mine and id!="bow":
				for p in Motion.PAIRS[k]:
					add.call(p)
		save(folder+"/"+id+".png",cells,7)
	quit()
