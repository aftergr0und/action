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
var visual = -1
var started = -100
var landed = -100
var source = Vector2.ZERO
var impact = Vector2.ZERO
# What happened this tick: ["begin",id,at] and ["blow",id,at,last].
var log = []
var casting = []
var edge = 1.0

func show(f,index):
	visual = index
	started = f.time
	source = f.p-Vector2(0,20)
	impact = f.b-Vector2(0,f.boss.cfg.height/2)
	log.append(["begin",index,source])

func color():
	for kind in E.kinds.values():
		if int(kind.art)==visual: return Color(kind.color)
	return Color.WHITE

func factor(f):
	if id==10: stacks += 1
	var r = f.build
	var gain = f.build.ranks[4]*K.attack
	if f.build.active>=0 and (f.is_skill(f.weapon.hit_kind) or f.weapon.hit_kind=="art"):
		gain += (f.build.ranks[f.build.active]-1)*K.power
	var g = f.boss
	if r.slot==3 and f.time<g.slow_until: gain += K.focus_slow*r.ranks[7]
	if r.has("fire"): g.burn = f.time+int(E.duration)
	if r.has("water"):
		g.wet = f.time+int(E.wet)
		gain += E.wet_gain*r.power("water")
	if r.has("poison"):
		g.venom = mini(int(E.stacks),g.venom+1)
		gain += g.venom*E.stack*r.power("poison")
	if r.has("ice"):
		g.slow_until = maxi(g.slow_until,f.time+int(E.slow*r.power("ice")))
		if g.stun: gain += E.freeze
	if r.has("bolt"):
		count += 1
		if count%int(E.period)==0: harm(f,"bolt",E.chain)
	return minf(K.cap,1+gain)

func start(f):
	if id>=0 or f.time<f.weapon.ready_at or (f.build.slot==0 and f.build.active==2 and f.grounded): return
	id = f.build.slot*4+f.build.active
	f.weapon.ready_at = f.time+int(K.delay)
	f.announce(K.names[f.build.slot][f.build.active])
	f.locked = f.time+int(K.travel)
	show(f,id)
	edge = f.sharpen()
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
	f.strike(damage*edge,power)

func tick(f,keys):
	elements(f,keys)
	if parry_until and f.time>=parry_until: parry = 0
	if id<0: return
	var age = f.time-since
	if id in [3,5,11] and age<K.travel:
		f.p.x = f.bound(f.p.x+dir*K.step*(-1 if id==3 else 1),f.cfg.width)
	if id in [1,9]:
		sweep(f,at,K.range/2)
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
			if f.strike_box(f.weapon.box,K.damage[id]*edge,K.breaks[id],arrow.hit):
				log.append(["blow",id,arrow.at,arrow==arrows[-1] and age>=K.interval*(K.hits[id]-1)])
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
	if id in [1,7,10,13,14]: landed = f.time
	var center = f.b if id in [1,7,10,13,14] else f.p
	var g = f.boss
	if g.hp>0 and f.b.distance_to(center)<=K.range:
		hit(f,K.damage[id]+stacks*K.stack,K.breaks[id])
		if id==7:
			g.reel = int(K.stun)
			if age>=wait+K.interval: returning = true
		if id==14: g.slow_until = f.time+int(K.slow)
	var last = age>=wait+(K.hits[id]-1)*K.interval
	log.append(["blow",id,g.pos-Vector2(0,g.cfg.height*0.5) if center==f.b else center-Vector2(0,21),last or (id==7 and returning)])
	if not returning and last: id = -1

const E = preload("res://data/elements.json").data
var count = 0
var shield = 0
var ready = [0,0]
var fields = []
var push = 0
var push_dir = 1
var lift = 0

func sweep(f,point,radius):
	f.boss.shots = f.boss.shots.filter(func(s): return s.get("mine",false) or s.rect.get_center().distance_to(point)>radius)

# Element damage does not count as a weapon hit.
func harm(f,e,amount):
	var g = f.boss
	if g.hp<=0 or g.roar or g.intro: return
	if e in ["bolt","ice"] and g.wet>f.time: amount *= E.conduct
	g.hp = maxf(0,g.hp-amount*f.build.power(e)*f.gear.attack)

func elements(f,keys):
	var r = f.build
	var g = f.boss
	for item in casting.duplicate():
		if f.time>=item[1]:
			casting.erase(item)
			release(f,item[0])
	if f.time%60==0:
		if g.burn>f.time: harm(f,"fire",E.burn)
		for field in fields:
			if absf(f.b.x-field.at.x)<=K.range/2: harm(f,field.id,E.field)
	fields = fields.filter(func(x): return x.until>f.time)
	if "perfect" in f.events and r.has("holy"):
		f.hp = minf(f.max_hp,f.hp+E.heal*r.power("holy"))
	if push:
		push -= 1
		if g.id=="" and not g.roar: f.b.x = f.bound(f.b.x+push_dir*E.push,g.cfg.width)
	if lift:
		lift -= 1
		if g.id=="" and not g.roar and not g.stun:
			f.b.y = f.cfg.floor-E.lift_height*sin(PI*lift/E.lift)
		else: lift = 0
	if shield>f.time: sweep(f,f.p,K.range/2)
	for key in 2:
		var e = r.elements[key]
		if e and keys.has("element"+str(key+1)) and f.time>=ready[key] and f.time>=f.locked and not f.drink_until and not g.roar and g.hp>0:
			var kind = E.kinds[e]
			show(f,int(kind.art))
			ready[key] = f.time+roundi(kind.delay*f.gear.cooldown)
			f.announce(kind.active)
			casting.append([e,f.time+int(E.wind)])

func release(f,e):
	var g = f.boss
	if g.hp<=0: return
	var kind = E.kinds[e]
	impact = f.b-Vector2(0,g.cfg.height/2)
	landed = f.time
	log.append(["blow",int(kind.art),impact,true])
	harm(f,e,kind.damage)
	match e:
		"fire": fields.append({"id":e,"at":f.b,"until":f.time+int(E.duration)})
		"water":
			g.wet = f.time+int(E.wet)
			push = int(E.push_time)
			push_dir = 1 if f.b.x>=f.p.x else -1
			sweep(f,f.p,K.range)
		"poison":
			g.venom = int(E.stacks)
			fields.append({"id":e,"at":f.b,"until":f.time+int(E.duration)})
		"wind":
			if not g.stun and not g.roar:
				g.reset_attack(f)
				g.reel = int(E.lift)
				lift = int(E.lift)
		"ice":
			g.slow_until = f.time+int(E.duration)
			g.buildup(f,K.breaks[2])
		"holy": shield = f.time+int(E.duration)
