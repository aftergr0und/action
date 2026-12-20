extends RefCounted

const K = preload("res://data/skills.json").data
var id = -1
var since = 0
var stacks = 0
var armor = 0
var slow = 0
var parry = 0.0
var parry_until = 0
var at = Vector2.ZERO
var dir = 1
var returning = false
var arrows = []

func factor(f):
	if id==10: stacks += 1
	var r = f.run
	var gain = f.run.ranks[4]*K.attack
	if f.run.active>=0 and (f.weapon.hit_kind in f.SKILLS or f.weapon.hit_kind=="art"):
		gain += (f.run.ranks[f.run.active]-1)*K.power
	if r.has(0,0): burn = f.time+int(E.duration)
	if r.has(1,0): slow = maxi(slow,f.time+int(E.slow*r.scale_of(1,true)))
	if r.slot==3 and f.time<slow: gain += K.focus_slow*r.ranks[7]
	if r.has(1,3) and f.boss.stun: gain += E.freeze
	if r.has(2,0):
		count += 1
		if count%int(E.period)==0: pulse(f,2,E.chain*r.scale_of(2,true))
	if r.has(3,0):
		poison = mini(int(E.max),poison+1)
		gain += poison*E.stack*r.scale_of(3,true)
		if r.has(3,3) and poison==E.max:
			poison = 0
			pulse(f,3,E.explode)
	return minf(K.cap,1+gain)

func start(f):
	if id>=0 or f.time<f.weapon.ready_at or (f.run.slot==0 and f.run.active==2 and f.grounded): return
	id = f.run.slot*4+f.run.active
	f.weapon.ready_at = f.time+int(K.delay)
	f.announce(K.names[f.run.slot][f.run.active])
	f.locked = f.time+int(K.travel)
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
		11: f.immune_until = f.locked
	if f.gear.skill_lanterns: f.lanterns(f.gear.skill_lanterns,10)

func hit(f,damage,power):
	f.weapon.hit_kind = "art"
	f.weapon.box = f.body(f.b,f.boss.cfg)
	f.strike(damage,power)

func tick(f,keys):
	elements(f,keys)
	if parry_until and f.time>=parry_until: parry = 0
	if id<0: return
	var age = f.time-since
	if id in [3,5,11] and age<K.travel:
		f.p.x = f.bound(f.p.x+dir*K.step*(-1 if id==3 else 1),f.cfg.width)
	if id in [1,9]:
		f.boss.shots = f.boss.shots.filter(func(s): return s.get("mine",false) or s.rect.get_center().distance_to(at)>K.range/2)
	var wait = K.interval
	if id==10: wait = K.mark
	if id in [2,6]:
		if not f.grounded: return
		wait = age
	if id==15:
		if age%int(K.interval)==0 and age<K.interval*K.hits[id]:
			arrows.append({"at":f.p-Vector2(0,20),"hit":false})
		for arrow in arrows.duplicate():
			arrow.at.x += dir*K.step
			if not arrow.hit and f.body(f.b,f.boss.cfg).grow(K.step/2).has_point(arrow.at):
				hit(f,K.damage[id],K.breaks[id])
				arrow.hit = true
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
	if id in [1,7,10,13,14] or f.p.distance_to(f.b)<=K.range:
		hit(f,K.damage[id]+stacks*K.stack,K.breaks[id])
		if id==7:
			f.boss.reel = int(K.stun)
			if age>=wait+K.interval: returning = true
		if id==14: slow = f.time+int(K.slow)
	if not returning and age>=wait+(K.hits[id]-1)*K.interval: id = -1

const E = preload("res://data/elements.json").data
var burn = 0
var count = 0
var poison = 0
var shield = 0
var ready = [0,0]
var flash = -1
var until = 0
var field = -1
var field_end = 0

func pulse(f,e,amount):
	flash = e
	until = f.time+15
	if not f.boss.roar:
		f.boss.hp = maxf(0,f.boss.hp-amount*f.gear.attack)

func elements(f,keys):
	var r = f.run
	if r.chain:
		pulse(f,0,r.chain)
		r.chain = 0
	if burn>f.time and f.time%60==0: pulse(f,0,E.burn*r.scale_of(0,true))
	if field_end>f.time and f.time%60==0:
		pulse(f,field,E.burn*r.scale_of(field,false))
	if "perfect" in f.events and r.has(4,0):
		f.hp = minf(f.max_hp,f.hp+E.heal*r.scale_of(4,true))
	if "evade" in f.events and r.has(2,3): pulse(f,2,E.explode)
	for key in 2:
		var pair = r.equipped[key]
		if not pair or not keys.has("element"+str(key+1)) or f.time<ready[key] or f.time<f.locked or f.drink_until or f.boss.roar: continue
		var e = pair[0]
		var second = pair[1]==2
		ready[key] = f.time+int(E.delay)
		f.announce(E.skills[e][pair[1]])
		if second and e in [0,2]:
			f.p.x = f.bound(f.p.x+E.step*f.face,f.cfg.width)
			if e==2: f.immune_until = f.time+int(E.immune)
		if e==1:
			slow = f.time+int(E.duration)
			f.boss.buildup(f,K.breaks[2])
		if not second and e==4: shield = f.time+int(E.duration)
		if (not second and e in [0,3]) or (second and e==1):
			field = e
			field_end = f.time+int(E.duration)
		var damage = (E.second if second else E.damage)[e]*r.scale_of(e,false)
		if e==3 and second:
			for i in int(E.period):
				f.boss.shoot(f.p-Vector2(0,20),Vector2.ZERO,{"damage":damage/E.period,"color":"blue"},{"mine":true,"own":true,"wait":i*int(K.interval)})
		else: pulse(f,e,damage)
	if shield>f.time:
		f.boss.shots = f.boss.shots.filter(func(s): return s.get("mine",false) or s.rect.get_center().distance_to(f.p)>K.range/2)
