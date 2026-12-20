extends SceneTree

const Run = preload("res://run.gd")

func _init():
	seed(42)
	var visitor = preload("res://fight.gd").new()
	for sample in 500:
		var r = Run.new()
		assert(r.rooms.size() in [9,10] and r.visible_rooms().is_empty())
		var start = r.here
		var gate = r.rooms.find_key("boss")
		var key = r.rooms.find_key("key")
		assert(r.distance(start,key)>=2 and not r.adjacent(key,gate))
		r.cleared.append(start)
		for i in r.rooms:
			assert((i in r.visible_rooms())==(i==start or r.adjacent(i,start)))
		for i in r.route.slice(1,-1):
			assert(r.enter(i,visitor))
			if i not in r.cleared: r.cleared.append(i)
		assert(r.enter(start,null))
		r.cleared.erase(key)
		assert(not r.enter(gate,null))
		r.cleared.append(key)
		assert(r.enter(gate,null))
		r.loot = {"steel":10}
		assert(r.earned(false).steel==6 and r.earned(true).steel==10)
	for kind in [0,8,10]:
		var wave = Run.new()
		var f = preload("res://fight.gd").new(preload("res://katana.gd").new(),preload("res://mob.gd").new(kind/5,kind%5,"normal"))
		wave.apply(f)
		assert(f.group.size()>=2)
		var a = f.group[0]
		var b = f.group[1]
		for g in f.group:
			g.gap = 100
			g.pos.x = f.p.x+24+g.lane*8
		a.hp = 1
		f.step({"light":true})
		for frame in 20: f.step()
		assert(a.hp==0 and a.died>0 and b.hp>0 and b.hp<b.cfg.hp and f.boss==b)
		f.strike_box(Rect2(0,0,480,270),10000,99)
		f.step()
		assert(b.died>a.died and f.group.all(func(g): return g.hp==0))
	var menu = preload("res://entry.gd").new()
	var grid = [5,1,4,6,9]
	for i in 4:
		menu.cursor = 0
		menu.map_step(grid,[Vector2.UP,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN][i])
		assert(menu.cursor==i+1)
	menu.run.points = 10
	menu.cursor = 2
	menu.unlock()
	assert(menu.run.active==-1 and menu.run.points==10)
	for i in 3:
		menu.cursor = i
		menu.unlock()
	assert(menu.run.ranks[0]==3 and menu.run.points==3)
	menu.free()
	for slot in [0,3]:
		var r = Run.new()
		r.slot = slot
		r.points = 20
		r.offer = [1,2]
		r.accept(0)
		r.invest(1,1,0)
		r.learn(1)
		var f = preload("res://fight.gd").new(preload("res://loadout.gd").TYPES[slot].new(),preload("res://mob.gd").new(2,0,"normal"))
		r.apply(f)
		var far = f.group[0]
		var near = f.group[1]
		for g in f.group:
			g.gap = 200
			g.pos.x = f.p.x+80
		far.pos.x = f.p.x+230
		near.pos.x = f.p.x+50
		f.step({"element1":true})
		assert(f.boss==near and near.slow_until>0 and far.slow_until==0 and far.hp==far.cfg.hp)
		far.pos.x = near.pos.x+60
		f.cast.pulse(f,2,10)
		assert(far.hp==far.cfg.hp-10)
		far.pos.x = f.p.x+230
		var before = near.hp
		f.step({"skill":true})
		for tick in 24: f.step()
		assert(near.hp<before and far.hp==far.cfg.hp-10)
	var tree = Run.new()
	tree.points = 30
	tree.learn(6)
	assert(tree.ranks[6]==0)
	for node in [4,5,6]: tree.learn(node)
	assert(tree.ranks[6]==1)
	for i in 15:
		var mob = preload("res://mob.gd").new(i/5,i%5,"normal")
		var f = preload("res://fight.gd").new(preload("res://katana.gd").new(),mob)
		for frame in 600:
			f.hp = f.max_hp
			f.step()
		assert(mob.finish>0,str(i))
	for slot in 4:
		for active in 4:
			var r = Run.new()
			r.slot = slot
			var f = preload("res://fight.gd").new(preload("res://loadout.gd").TYPES[slot].new())
			r.apply(f)
			f.boss.intro = 0
			f.weapon.energy = 1
			f.step({"skill":true})
			assert(not f.weapon.move and f.cast.id<0)
			r.points = 20
			r.learn(active)
			f.weapon.energy = 1
			f.grounded = false
			f.p.y -= 10
			f.step({"skill":true})
			assert(f.weapon.move or f.cast.id>=0 or f.weapon.ready_at>0,str([slot,active]))
			var returned = false
			for tick in 200:
				f.step()
				if f.cast.id==7 and f.cast.returning: returned = true
			if slot==1 and active==3: assert(returned and f.cast.id==-1)
			r.learn((active+1)%4)
			assert(r.active==(active+1)%4)
	var shop = Run.new()
	var hero = preload("res://fight.gd").new()
	hero.hp = 20
	shop.waves = [0]
	for i in 40: shop.gain(hero)
	assert(shop.level==30 and shop.points==64 and hero.max_hp==158)
	hero.hp = 20
	shop.cleared = shop.route.duplicate()
	shop.cleared.erase(shop.rooms.find_key("rest"))
	if not shop.here in shop.cleared: shop.here = shop.route.front()
	assert(shop.enter(shop.rooms.find_key("rest"),hero))
	var healed = hero.hp
	assert(healed>20 and shop.enter(shop.route.front(),hero) and shop.enter(shop.rooms.find_key("rest"),hero) and hero.hp==healed)
	assert(not shop.buy(0,hero))
	shop.gold = 1000
	for i in 7: assert(shop.buy(i,hero))
	assert(shop.boost and hero.potions==4 and shop.upgrades==1 and shop.chests==1)
	assert(not shop.buy(6,hero))
	var run = Run.new()
	for hard in [false,true]:
		var counts = [0,0,0,0]
		for n in 100000:
			run.roll(hard)
			counts[run.offer[1]-1] += 1
		print(counts)
		for i in 4:
			assert(abs(counts[i]-([45000,30000,15000,10000] if hard else [50000,30000,15000,5000])[i])<700)
	for e in 5:
		run.offer = [e,3]
		run.accept(0)
		run.offer = [e,1]
		run.accept(0)
		assert(run.elements.size()<=2 and run.elements[e].grade==4)
		run.points = 50
		for i in 8: assert(run.invest(e,i,int(i==2)))
		assert(run.equipped==[[e,1],[e,2]])
		var f = preload("res://fight.gd").new()
		f.boss.intro = 0
		run.apply(f)
		f.step({"element1":true,"element2":true})
		assert(f.cast.ready.min()>0)
		for frame in 200: f.step()
	run.offer = [0,1]
	var before = run.points
	run.accept(0)
	assert(run.points>before and run.elements.size()==2)
	print("Run checks passed")
	quit()
