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

func factor(f):
	if id==10: stacks += 1
	var gain = f.run.ranks[4]*K.attack
	if f.run.active>=0 and (f.weapon.hit_kind in f.SKILLS or f.weapon.hit_kind=="art"):
		gain += (f.run.ranks[f.run.active]-1)*K.power
	return minf(K.cap,1+gain)

func start(f):
	if f.time<f.weapon.ready_at or (f.run.slot==0 and f.run.active==2 and f.grounded): return
	id = f.run.slot*4+f.run.active
	f.weapon.ready_at = f.time+int(K.delay)
	f.announce(K.names[f.run.slot][f.run.active])
	f.locked = f.time+int(K.travel)
	since = f.time
	at = f.p-Vector2(0,20)
	dir = f.face
	stacks = 0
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

func tick(f,_keys):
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
	if id in [1,7,13,14,15]:
		at = at.move_toward(f.b-Vector2(0,20),K.step)
		if at.distance_to(f.b-Vector2(0,20))>K.step:
			since = f.time
			return
	else:
		at = f.p-Vector2(0,20)
	if age<wait or int(age-wait)%int(K.interval): return
	if id in [1,7,10,13,14,15] or f.p.distance_to(f.b)<=K.range:
		hit(f,K.damage[id]+stacks*K.stack,K.breaks[id])
		if id==7: f.boss.reel = int(K.stun)
		if id==14: slow = f.time+int(K.slow)
	if age>=wait+(K.hits[id]-1)*K.interval: id = -1
