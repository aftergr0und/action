extends SceneTree
const A = preload("res://arena.gd")
const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const R = preload("res://run.gd")
const Mob = preload("res://mob.gd")
const Pilot = preload("res://pilot.gd")

func trial(slot,stage,diff,element,sample):
	seed(8000+sample)
	L.slot = slot
	L.boss = stage
	L.level = diff
	var gear = P.recommended(L.level_id(),P.G.weapons.keys()[slot])
	var r = R.new()
	r.slot = slot
	var a = A.new()
	var rooms = r.route.filter(func(i): return r.rooms[i] not in ["shop","rest"])
	var total = 0
	var elite = 0
	var normal = 0
	var rooms_count = 0
	var boss_time = 0
	var win = true
	var n = 0
	for i in rooms:
		if r.rooms[i] in ["start","fight","gold"]: rooms_count += 1
		r.here = i
		r.prepare(diff==2)
		while r.waves:
			var type = r.waves.front()
			var old = a.f
			a.f = a.Fight.new(L.equipped(),L.enemy() if type<0 else Mob.new(stage,type,L.level_id()))
			var f = a.f
			f.outfit(gear)
			r.apply(f)
			if n:
				f.hp = old.hp
				f.potions = old.potions
			n += 1
			if type<0: seed(9000+sample)
			var pilot = Pilot.new(sample)
			a.elapsed = 0
			a.result = ""
			a.freeze = 0
			a.slow = 0
			a.log_hits.clear()
			while not a.result and a.elapsed<14400:
				var held = pilot.drive(a,slot)
				held.element1 = true
				a.advance_frame(held)
			total += a.elapsed
			if type<0: boss_time = a.elapsed
			elif type>=3: elite += a.elapsed
			else: normal += a.elapsed
			win = f.boss.hp<=0 and f.hp>0
			if not win: print("failed ",f.boss.cfg.name," ",f.hp," enemy ",f.boss.hp," ",f.p," ",f.b)
			if not win or type<0: break
			r.gain(f)
			r.kill(L.boss_id())
		if not win: break
		if r.rooms[i]=="chest":
			r.offer = [element,2]
			r.accept(0)
			r.invest(element,0,0)
			r.invest(element,1,0)
		for node in [0,4,5,6,7]:
			if r.ranks[node]<2: r.learn(node)
		if r.rooms[i]=="key":
			r.buy(0,a.f)
			r.buy(3,a.f)
		if i==rooms[-2]: a.f.hp = minf(a.f.max_hp,a.f.hp+a.f.max_hp*R.C.rest)
	a.free()
	print("%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d" % [stage,diff,slot,element,sample,int(win),(total+(n-1)*(R.C.death+R.C.transition))/60+R.C.visit_seconds*3+R.C.plan_seconds*(rooms.size()-1),boss_time/60,r.level,n,normal/60/rooms_count,elite/60])

func _init():
	var args = OS.get_cmdline_user_args()
	for sample in int(args[1]):
		for level in 3:
			for slot in 4:
				for e in (5 if level==1 and int(args[0])==0 and args.size()==2 else 1):
					trial(slot,int(args[0]),level,e,sample)
	quit()
