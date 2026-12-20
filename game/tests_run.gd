extends SceneTree

const Run = preload("res://run.gd")

func _init():
	seed(42)
	for sample in 500:
		var r = Run.new()
		assert(r.rooms.size() in [9,10] and r.visible_rooms().is_empty())
		r.cleared.append(4)
		assert(r.visible_rooms().all(func(i): return i in [4,0,5,8]))
		assert(r.enter(5,null))
		r.cleared.append(5)
		assert(r.enter(4,null))
		r.cleared.append(6)
		assert(not r.enter(7,null))
		r.cleared.append(r.rooms.find_key("key"))
		assert(r.enter(7,null))
		r.loot = {"steel":10}
		assert(r.earned(false).steel==6 and r.earned(true).steel==10)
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
	shop.cleared = [4,5,6,shop.rooms.find_key("key")]
	assert(shop.enter(shop.rooms.find_key("rest"),hero))
	var healed = hero.hp
	assert(healed>20 and shop.enter(4,hero) and shop.enter(shop.rooms.find_key("rest"),hero) and hero.hp==healed)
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
