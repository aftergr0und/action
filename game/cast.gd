extends RefCounted

const K = preload("res://data/skills.json").data
var id = -1
var since = 0
var stacks = 0
var armor = 0
var parry = 0.0
var parry_until = 0
var at = Vector2.ZERO
var dir = 1
var returning = false
var arrows = []
var marked
var visual = -1
var started = -100
var landed = -100
var source = Vector2.ZERO
var impact = Vector2.ZERO

func show(f,index):
	visual = index
	started = f.time
	source = f.p-Vector2(0,20)
	impact = f.b-Vector2(0,f.boss.cfg.height/2)

func factor(f):
	if id==10 and f.boss==marked: stacks += 1
	var r = f.run
	var gain = f.run.ranks[4]*K.attack
	if f.run.active>=0 and (f.weapon.hit_kind in f.SKILLS or f.weapon.hit_kind=="art"):
		gain += (f.run.ranks[f.run.active]-1)*K.power
	if r.has(0,0): f.boss.burn = f.time+int(E.duration)
	if r.has(1,0): f.boss.slow_until = maxi(f.boss.slow_until,f.time+int(E.slow*r.scale_of(1,true)))
	if r.slot==3 and f.time<f.boss.slow_until: gain += K.focus_slow*r.ranks[7]
	if r.has(1,3) and f.boss.stun: gain += E.freeze
	if r.has(2,0):
		count += 1
		if count%int(E.period)==0: pulse(f,2,E.chain*r.scale_of(2,true))
	if r.has(3,0):
		f.boss.venom = mini(int(E.max),f.boss.venom+1)
		gain += f.boss.venom*E.stack*r.scale_of(3,true)
		if r.has(3,3) and f.boss.venom==E.max:
			f.boss.venom = 0
			pulse(f,3,E.explode)
	return minf(K.cap,1+gain)

func start(f):
	if id>=0 or f.time<f.weapon.ready_at or (f.run.slot==0 and f.run.active==2 and f.grounded): return
	id = f.run.slot*4+f.run.active
	f.weapon.ready_at = f.time+int(K.delay)
	f.announce(K.names[f.run.slot][f.run.active])
	f.locked = f.time+int(K.travel)
	show(f,id)
	since = f.time
	at = f.p-Vector2(0,20)
	dir = f.face
	stacks = 0
	returning = false
	arrows.clear()
	match id:
		2: f.vy = K.fall
		3:
			parry = K.parry
			parry_until = 0
		5: armor = f.time+int(K.interval*K.hits[id])
		6:
			f.vy = -K.jump
			f.grounded = false
		10: marked = f.boss
		11: f.immune_until = f.locked
	if f.gear.skill_lanterns: f.lanterns(f.gear.skill_lanterns,10)

func hit(f,damage,power):
	f.weapon.hit_kind = "art"
	f.weapon.box = f.body(f.b,f.boss.cfg)
	f.strike(damage,power)

func tick(f,keys):
	elements(f,keys)
	if parry_until and f.time>=parry_until: parry = 0
	if id==10 and marked.hp<=0: id = -1
	if id<0: return
	var age = f.time-since
	if id in [3,5,11] and age<K.travel:
		f.p.x = f.bound(f.p.x+dir*K.step*(-1 if id==3 else 1),f.cfg.width)
	if id in [1,9]:
		for g in f.targets(): g.shots = g.shots.filter(func(s): return s.get("mine",false) or s.rect.get_center().distance_to(at)>K.range/2)
	var wait = K.interval
	if id==10: wait = K.mark
	if id in [2,6]:
		if not f.grounded: return
		wait = age
		landed = f.time
	if id==15:
		if age%int(K.interval)==0 and age<K.interval*K.hits[id]:
			arrows.append({"at":f.p-Vector2(0,20),"hit":[]})
		for arrow in arrows.duplicate():
			arrow.at.x += dir*K.step
			f.weapon.hit_kind = "art"
			f.weapon.box = Rect2(arrow.at,Vector2.ZERO).grow(K.step/2)
			f.strike_box(f.weapon.box,K.damage[id],K.breaks[id],arrow.hit)
			if arrow.at.x<0 or arrow.at.x>f.cfg.arena: arrows.erase(arrow)
		if not arrows and age>=K.interval*K.hits[id]: id = -1
		return
	if id==7 and returning:
		at = at.move_toward(f.p-Vector2(0,20),K.step)
		if at.distance_to(f.p-Vector2(0,20))<K.step: id = -1
		return
	if id in [1,7,13,14]:
		at = at.move_toward(f.b-Vector2(0,20),K.step)
		if at.distance_to(f.b-Vector2(0,20))>K.step:
			since = f.time
			return
	else:
		at = f.p-Vector2(0,20)
	if age<wait or int(age-wait)%int(K.interval): return
	var main = f.boss
	if id in [1,7,10,13,14]: landed = f.time
	var center = main.pos if id in [1,7,13,14] else f.p
	if id==10: center = marked.pos
	for g in f.targets():
		if g.hp<=0 or g.pos.distance_to(center)>K.range: continue
		f.boss = g
		hit(f,K.damage[id]+stacks*K.stack,K.breaks[id])
		if id==7:
			g.reel = int(K.stun)
			if age>=wait+K.interval: returning = true
		if id==14: g.slow_until = f.time+int(K.slow)
	f.boss = main
	if not returning and age>=wait+(K.hits[id]-1)*K.interval: id = -1

const E = preload("res://data/elements.json").data
var count = 0
var shield = 0
var ready = [0,0]
var field = -1
var field_pos = Vector2.ZERO
var field_end = 0

func pulse(f,e,amount):
	for g in f.targets():
		if g.hp<=0 or g.roar: continue
		if g!=f.boss and (e not in [2,3] or g.pos.distance_to(f.b)>K.range): continue
		g.hp = maxf(0,g.hp-amount*f.gear.attack)

func elements(f,keys):
	var r = f.run
	if r.chain:
		pulse(f,0,r.chain)
		r.chain = 0
	for g in f.targets():
		if g.hp<=0 or f.time%60: continue
		if g.burn>f.time: g.hp = maxf(0,g.hp-E.burn*r.scale_of(0,true)*f.gear.attack)
		if field_end>f.time and g.pos.distance_to(field_pos)<=K.range:
			g.hp = maxf(0,g.hp-E.burn*r.scale_of(field,false)*f.gear.attack)
	if "perfect" in f.events and r.has(4,0):
		f.hp = minf(f.max_hp,f.hp+E.heal*r.scale_of(4,true))
	if "evade" in f.events and r.has(2,3): pulse(f,2,E.explode)
	for key in 2:
		var pair = r.equipped[key]
		if not pair or not keys.has("element"+str(key+1)) or f.time<ready[key] or f.time<f.locked or f.drink_until or f.boss.roar: continue
		var e = pair[0]
		var second = pair[1]==2
		show(f,16+e*2+int(second))
		ready[key] = f.time+int(E.delay)
		f.announce(E.skills[e][pair[1]])
		if second and e in [0,2]:
			f.p.x = f.bound(f.p.x+E.step*f.face,f.cfg.width)
			if e==2: f.immune_until = f.time+int(E.immune)
		if not second and e==4: shield = f.time+int(E.duration)
		if (not second and e in [0,3]) or (second and e==1):
			field_pos = f.b
			field = e
			field_end = f.time+int(E.duration)
		var damage = (E.second if second else E.damage)[e]*r.scale_of(e,false)
		var main = f.boss
		for g in f.targets():
			if g.hp<=0 or g.pos.distance_to(main.pos)>K.range: continue
			f.boss = g
			if e==1:
				g.slow_until = f.time+int(E.duration)
				g.buildup(f,K.breaks[2])
			if e==3 and second:
				for i in int(E.period):
					g.shoot(f.p-Vector2(0,20),Vector2.ZERO,{"damage":damage/E.period,"color":"blue","look":"dart","tint":E.colors[3]},{"mine":true,"own":true,"wait":i*int(K.interval)})
			elif not g.roar: g.hp = maxf(0,g.hp-damage*f.gear.attack)
		f.boss = main
	if shield>f.time:
		for g in f.targets(): g.shots = g.shots.filter(func(s): return s.get("mine",false) or s.rect.get_center().distance_to(f.p)>K.range/2)
